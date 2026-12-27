# frozen_string_literal: true

require 'time'
require 'uri'

module Prawnwire
  # Stands for "the caller passed nothing", where +nil+ is itself a value to send (a contact's +name+).
  UNSET = Object.new.tap do |unset|
    def unset.inspect = 'Prawnwire::UNSET'
  end.freeze

  # Conversions between Ruby values and the API's JSON. Internal.
  module Wire
    # Response properties holding the caller's own keys: they are never renamed.
    USER_DATA = %w[Metadata fields properties TemplateModel TestRenderModel SuggestedTemplateModel blocks trigger config
                   scope criteria rule style list_blocks all_blocks goal lanes steps lists event email].freeze

    UNRESERVED = /[^A-Za-z0-9\-_.~]/

    module_function

    # "MessageID" => :message_id, "next_cursor" => :next_cursor
    def snake(name)
      name.gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2').gsub(/([a-z\d])([A-Z])/, '\1_\2').downcase.to_sym
    end

    # A parsed response with its property names as snake case symbols. Unknown properties come along.
    def from_wire(value)
      case value
      when Hash then value.to_h { |key, item| [snake(key), USER_DATA.include?(key) ? item : from_wire(item)] }
      when Array then value.map { |item| from_wire(item) }
      else value
      end
    end

    def compact(hash)
      hash.compact
    end

    # The entries the caller gave: +UNSET+ is left out, +nil+ is sent as +null+.
    def only(entries)
      entries.reject { |_name, value| value.equal?(UNSET) }.transform_keys(&:to_s)
    end

    # Like +only+, but +nil+ when the caller gave nothing, so no body is sent.
    def maybe(entries)
      only(entries).then { |body| body.empty? ? nil : body }
    end

    # Percent-encodes one path segment: every UTF-8 byte but A-Z a-z 0-9 - _ . ~ becomes %XX.
    def segment(value)
      value.to_s.b.gsub(UNRESERVED) { |byte| format('%%%02X', byte.ord) }
    end

    def query_string(params)
      pairs = compact(params).map { |key, value| [key.to_s, timestamp(value).to_s] }
      pairs.empty? ? '' : "?#{URI.encode_www_form(pairs)}"
    end

    # A Time or DateTime as ISO 8601 in UTC with a trailing Z. Anything else is sent unchanged.
    def timestamp(value)
      value.respond_to?(:to_time) && !value.is_a?(String) ? value.to_time.utc.iso8601(3) : value
    end

    # A list of addresses as the comma separated string the send endpoint takes.
    def addresses(value)
      value.is_a?(Array) ? value.join(', ') : value
    end
  end
end
