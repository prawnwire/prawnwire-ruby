# frozen_string_literal: true

require 'test_helper'
require 'prawnwire/delivery_method'

class ClientTest < Minitest::Test
  KEY = 'pw_live_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ'

  def test_inspect_and_to_s_never_show_the_api_key
    client = Prawnwire::Client.new(api_key: KEY)

    [client.inspect, client.to_s, client.emails.inspect, client.agent_mailboxes.messages.inspect,
     Prawnwire::DeliveryMethod.new(api_key: KEY).inspect, client.to_s].each do |text|
      refute_includes text, KEY
    end
    refute_includes client.inspect, 'abcdefghijkl'
  end

  def test_an_error_never_carries_the_api_key
    server = MockServer.new
    server.arm({ 'method' => 'GET', 'path' => '/me', 'headers' => { 'authorization' => "Bearer #{KEY}" } },
               { 'status' => 401, 'body' => { 'error' => { 'code' => 'unauthorized', 'message' => 'Bad key.' } } })
    error = assert_raises(Prawnwire::Error) { Prawnwire::Client.new(api_key: KEY, base_url: server.base_url).me }

    refute_includes "#{error.inspect} #{error.message} #{error.full_message}", KEY
    assert_equal [401, 'unauthorized', nil], [error.status, error.code, error.retry_after]
  ensure
    server&.close
  end

  def test_a_client_is_safe_to_share_between_threads
    server = MockServer.new
    server.arm({ 'method' => 'GET', 'path' => '/domains', 'headers' => {} },
               { 'status' => 200, 'body' => { 'data' => [] } })
    client = Prawnwire::Client.new(api_key: KEY, base_url: server.base_url)
    answers = Array.new(8) { Thread.new { client.domains.list } }.map(&:value)

    assert_equal [[]] * 8, answers
    assert_equal 8, server.count
  ensure
    server&.close
  end

  def test_the_user_agent_names_ruby_and_the_gem_version
    assert_equal "prawnwire-ruby/#{Prawnwire::VERSION}", Prawnwire::Transport::USER_AGENT
  end
end
