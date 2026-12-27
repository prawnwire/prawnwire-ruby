# frozen_string_literal: true

require 'json'
require 'net/http'
require 'openssl'
require 'timeout'
require 'uri'

module Prawnwire
  # One HTTP exchange at a time, no shared state: safe to call from many threads. Internal.
  class Transport
    USER_AGENT = "prawnwire-ruby/#{VERSION}".freeze

    REQUEST_CLASSES = {
      get: Net::HTTP::Get, post: Net::HTTP::Post, put: Net::HTTP::Put,
      patch: Net::HTTP::Patch, delete: Net::HTTP::Delete
    }.freeze

    # Net::HTTP gives a POST without a body a form Content-Type; the API wants none.
    class BodylessPost < Net::HTTPRequest
      METHOD = 'POST'
      REQUEST_HAS_BODY = false
      RESPONSE_HAS_BODY = true
    end
    private_constant :BodylessPost

    NETWORK_ERRORS = [
      SocketError, SystemCallError, IOError, OpenSSL::SSL::SSLError, Net::ProtocolError,
      Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Zlib::Error
    ].freeze

    # Raised by Timeout inside the exchange, so a caller's own timeouts are never mistaken for ours.
    class Deadline < StandardError; end
    private_constant :Deadline

    def initialize(api_key:, base_url:, timeout:)
      @api_key = api_key
      @base_url = base_url.sub(%r{/+\z}, '')
      @timeout = timeout
      freeze
    end

    # The parsed JSON of a 2xx answer. +body+ is sent as JSON when it is not +nil+.
    def request(method, path, query: {}, body: nil, headers: {})
      response = exchange(method, path, query, body, { 'Accept' => 'application/json' }.merge(headers))
      status = response.code.to_i
      text = utf8(response.body)
      raise error_for(status, text, response['retry-after']) unless (200..299).cover?(status)

      begin
        JSON.parse(text)
      rescue JSON::ParserError
        raise Error.new('The API answered with a body that is not valid JSON.',
                        status: status, code: 'invalid_response')
      end
    end

    # The raw bytes of a 2xx answer with its Content-Type and the file name of its Content-Disposition.
    def download(path)
      response = exchange(:get, path, {}, nil, { 'Accept' => '*/*' })
      status = response.code.to_i
      raise error_for(status, utf8(response.body), response['retry-after']) unless (200..299).cover?(status)

      { content: response.body.to_s.b, content_type: response['content-type'],
        filename: filename(response['content-disposition']) }
    end

    def inspect
      "#<#{self.class.name} base_url=#{@base_url.inspect} timeout=#{@timeout.inspect} api_key=[REDACTED]>"
    end
    alias to_s inspect

    private

    def exchange(method, path, query, body, headers)
      uri = URI.parse("#{@base_url}#{path}#{Wire.query_string(query)}")
      http_request = build_request(method, uri, body, headers)
      Timeout.timeout(@timeout, Deadline) { perform(uri, http_request) }
    rescue Deadline => e
      message = "The request timed out after #{(@timeout * 1000).round} ms."
      raise Error.new(message, status: 0, code: 'timeout'), cause: e
    rescue *NETWORK_ERRORS => e
      raise Error.new("Could not reach the Prawnwire API: #{e.message}", status: 0, code: 'network_error'), cause: e
    end

    def build_request(method, uri, body, headers)
      request = (body.nil? && method == :post ? BodylessPost : REQUEST_CLASSES.fetch(method)).new(uri)
      request['Content-Length'] = '0' if body.nil? && method == :post
      request['Authorization'] = "Bearer #{@api_key}"
      request['User-Agent'] = USER_AGENT
      headers.each { |name, value| request[name] = value }
      unless body.nil?
        request['Content-Type'] = 'application/json'
        request.body = JSON.generate(body)
      end
      request
    end

    # Net::HTTP would retry an idempotent request once and stop after 60 seconds of silence on its own.
    def perform(uri, request)
      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = uri.scheme == 'https'
      http.max_retries = 0
      http.open_timeout = http.read_timeout = http.write_timeout = nil
      http.start { |connection| connection.request(request) }
    end

    def utf8(body)
      body.to_s.dup.force_encoding(Encoding::UTF_8)
    end

    # The error for a non-2xx answer: { "ErrorCode", "Message" }, { "error": { "code", "message" } } or neither.
    def error_for(status, text, retry_after_header)
      code = 'http_error'
      message = "Request failed with status #{status}."
      body = parse_json(text)
      if body.is_a?(Hash) && body['ErrorCode'].is_a?(Integer)
        code = body['ErrorCode']
        message = body['Message'] if body['Message'].is_a?(String)
      elsif body.is_a?(Hash) && body['error'].is_a?(Hash)
        code = body['error']['code'] if body['error']['code'].is_a?(String)
        message = body['error']['message'] if body['error']['message'].is_a?(String)
      end
      retry_after = status == 429 ? parse_retry_after(retry_after_header) : nil
      Error.new(message, status: status, code: code, retry_after: retry_after)
    end

    def parse_json(text)
      JSON.parse(text)
    rescue JSON::ParserError
      nil
    end

    # Whole seconds from a number of seconds or an HTTP date; +nil+ for anything else.
    def parse_retry_after(header)
      value = header&.strip
      return value.to_i if value&.match?(/\A\d+\z/)
      return nil if value.nil? || value.empty?

      [(Time.httpdate(value) - Time.now).ceil, 0].max
    rescue ArgumentError
      nil
    end

    # The file name of a Content-Disposition header, preferring the percent-encoded UTF-8 one.
    def filename(header)
      return nil if header.nil?

      exact = header[/filename\*=UTF-8''([^;]+)/i, 1]
      decoded = exact&.gsub(/%\h\h/) { |escape| escape[1..].hex.chr }&.force_encoding(Encoding::UTF_8)
      return decoded if decoded&.valid_encoding?

      header[/filename="([^"]*)"/i, 1]
    end
  end
end
