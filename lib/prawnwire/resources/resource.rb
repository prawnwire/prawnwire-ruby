# frozen_string_literal: true

module Prawnwire
  module Resources
    # Base of every resource. Internal.
    class Resource
      def initialize(transport)
        @transport = transport
      end

      private

      def fetch(path, query = {})
        Wire.from_wire(@transport.request(:get, path, query: query))
      end

      def submit(method, path, body = nil)
        Wire.from_wire(@transport.request(method, path, body: body))
      end

      # One call under the shared naming rules: snake case symbols in the answer, and a lone +data+ unwrapped.
      def exchange(method, path, query: {}, body: nil, headers: {})
        answer = Wire.from_wire(@transport.request(method, path, query: query, body: body, headers: headers))
        answer.is_a?(Hash) && answer.keys == [:data] ? answer[:data] : answer
      end

      # The +data+ member of an answer, the shape of every list and every single contact.
      def data(path, query = {})
        fetch(path, query).fetch(:data)
      end
    end
  end
end
