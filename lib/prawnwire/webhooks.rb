# frozen_string_literal: true

require 'openssl'

module Prawnwire
  # Checks the signature of an event Prawnwire sends to your webhook endpoint.
  module Webhooks
    DEFAULT_TOLERANCE_SECONDS = 300

    module_function

    # True when +header+ (the Prawnwire-Signature header, +t=<unix seconds>,v1=<hex>+) is the signature of +payload+
    # made with +secret+ no more than +tolerance_seconds+ before +now+ or after it. Never raises on bad input.
    #
    # +payload+ is the request body exactly as received, before any JSON parsing. +secret+ is the endpoint secret
    # including its +whsec_+ prefix. +now+ is the current Unix time in seconds, for tests.
    def verify_signature(payload:, header:, secret:, tolerance_seconds: DEFAULT_TOLERANCE_SECONDS, now: nil)
      return false unless [payload, header, secret].all?(String)

      timestamp, signature = parse(header)
      return false if timestamp.nil? || signature.nil?
      return false if ((now || Time.now.to_i) - timestamp.to_i).abs > tolerance_seconds

      expected = OpenSSL::HMAC.digest('SHA256', secret, "#{timestamp}.".b + payload.b)
      given = [signature].pack('H*')
      given.bytesize == expected.bytesize && OpenSSL.fixed_length_secure_compare(expected, given)
    end

    # [t, v1] from the header, each +nil+ when missing or malformed.
    def parse(header)
      parts = {}
      header.split(',').each do |part|
        name, value = part.split('=', 2)
        parts[name] ||= value if value
      end
      timestamp = parts['t']
      signature = parts['v1']
      [timestamp&.match?(/\A-?\d+\z/) ? timestamp : nil, signature&.match?(/\A(\h\h)+\z/) ? signature : nil]
    end
    private_class_method :parse
  end
end
