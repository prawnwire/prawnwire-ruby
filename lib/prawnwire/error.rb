# frozen_string_literal: true

module Prawnwire
  # The only error this gem raises for a failed call.
  #
  # * +status+ is the HTTP status, or +0+ when no response arrived (network failure, timeout) or the request
  #   never left the client (missing API key).
  # * +code+ is the API's string code (+"unauthorized"+, +"daily_cap"+), the email style +ErrorCode+ number
  #   (+10+, +300+, +400+, ...), or one of the client's own strings: +"missing_api_key"+, +"network_error"+,
  #   +"timeout"+, +"invalid_response"+, +"http_error"+.
  # * +retry_after+ is the number of seconds from the +Retry-After+ header of a 429, or +nil+.
  #
  # For +network_error+ and +timeout+ the underlying exception is available as +cause+.
  class Error < StandardError
    attr_reader :status, :code, :retry_after

    def initialize(message, status:, code:, retry_after: nil)
      super(message)
      @status = status
      @code = code
      @retry_after = retry_after
    end
  end
end
