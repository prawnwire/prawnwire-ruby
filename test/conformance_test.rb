# frozen_string_literal: true

require 'test_helper'
require 'support/neutral'
require 'timeout'

# Runs every case of cases.json against a real local HTTP server and every webhook signature vector.
class ConformanceTest < Minitest::Test
  CASES = FIXTURES.fetch('cases')
  VECTORS = FIXTURES.fetch('webhookSignatureCases')
  CONSTANTS = FIXTURES.fetch('constants')
  CALL_LIMIT_SECONDS = 5

  def setup
    @server = MockServer.new
  end

  def teardown
    @server.close
    ENV.delete('PRAWNWIRE_API_KEY')
  end

  def test_every_case_in_cases_json_runs_and_passes
    failures = []
    executed = 0
    CASES.each do |kase|
      executed += 1
      run_case(kase)
    rescue Minitest::Assertion, StandardError => e
      failures << "#{kase['id']}: #{kase['description']}\n    #{e.class}: #{e.message.lines.first(6).join('    ')}"
    end

    assert_empty failures, "#{failures.size} of #{executed} cases failed:\n#{failures.join("\n")}"
    assert_equal CASES.size, executed
    assert_equal 168, CASES.size, 'the contract changed: update the expected number of cases'
  end

  def test_every_webhook_vector_runs_and_passes
    failures = []
    executed = 0
    VECTORS.each do |vector|
      executed += 1
      actual = Prawnwire::Webhooks.verify_signature(
        payload: vector['payload'], header: vector['header'], secret: vector['secret'],
        tolerance_seconds: vector['toleranceSeconds'], now: vector['now']
      )
      failures << "#{vector['id']}: expected #{vector['valid']}, got #{actual}" unless actual == vector['valid']
    end

    assert_empty failures
    assert_equal VECTORS.size, executed
    assert_equal 19, VECTORS.size, 'the contract changed: update the expected number of vectors'
  end

  private

  def run_case(kase)
    configure_environment(kase)
    @server.arm(kase['request'], kase['response'])
    outcome = call(kase)
    expect = kase['expect']
    assert_equal [], @server.mismatches

    if expect.key?('error')
      assert_error(expect['error'], outcome)
    else
      assert_instance_of Hash, outcome, 'expected a result, got an error'
      assert_same_value expect['result'], outcome[:value]
      expect.fetch('absentKeys', []).each { |key| refute outcome[:value].key?(key), "#{key} must be absent" }
    end
    expected_count = expect.fetch('requestCount') { kase['operation'] == 'client.construct' ? 0 : 1 }
    assert_equal expected_count, @server.count, 'number of requests the server saw'
  end

  def configure_environment(kase)
    ENV.delete('PRAWNWIRE_API_KEY')
    (kase.dig('client', 'env') || {}).each { |name, value| ENV[name] = value }
  end

  def build_client(settings)
    options = { base_url: settings.fetch('baseUrl', '{MOCK_BASE}').sub('{MOCK_BASE}', @server.base_url) }
    options[:api_key] = settings.key?('apiKey') ? settings['apiKey'] : CONSTANTS['apiKey']
    options[:timeout] = settings['timeoutMs'] / 1000.0 if settings.key?('timeoutMs')
    Prawnwire::Client.new(**options)
  end

  # { value: <neutral result> }, or the Prawnwire::Error the call raised.
  def call(kase)
    client = build_client(kase['client'] || {})
    return { value: nil } if kase['operation'] == 'client.construct'

    operation = Neutral::OPERATIONS.fetch(kase['operation'])
    value = Timeout.timeout(CALL_LIMIT_SECONDS) { operation.call(client, Neutral.input(kase['input'])) }
    value = kase['operation'].end_with?('downloadAttachment') ? Neutral.download(value) : Neutral.result(value)
    { value: value }
  rescue Prawnwire::Error => e
    e
  end

  def assert_same_value(expected, actual)
    expected.nil? ? assert_nil(actual) : assert_equal(expected, actual)
  end

  def assert_error(expected, outcome)
    assert_kind_of Prawnwire::Error, outcome, 'expected an error, got a result'
    assert_equal expected['status'], outcome.status
    assert_equal expected['code'], outcome.code
    assert_same_value expected['retryAfter'], outcome.retry_after
    message = expected['message'].sub('new Prawnwire(apiKey)', 'Prawnwire::Client.new(api_key: ...)')
    if expected['messageExact'] == false
      assert outcome.message.start_with?(message), "message #{outcome.message.inspect}"
    else
      assert_equal message, outcome.message
    end
    refute_includes outcome.message, CONSTANTS['apiKey']
  end
end
