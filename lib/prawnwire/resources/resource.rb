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

      # The +data+ member of an answer, the shape of every list and every single contact.
      def data(path, query = {})
        fetch(path, query).fetch(:data)
      end
    end
  end
end
