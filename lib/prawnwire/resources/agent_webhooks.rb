# frozen_string_literal: true

module Prawnwire
  module Resources
    # Webhook endpoints that hear about agent mailbox events. Needs the +agent_mailboxes+ scope.
    class AgentWebhooks < Resource
      # Add an endpoint. The +secret+ that signs its deliveries is in this answer only; check a delivery with
      # Prawnwire::Webhooks.verify_signature.
      def create(url:, events:, description: nil)
        submit(:post, '/agent-webhooks', Wire.compact('url' => url, 'events' => events, 'description' => description))
      end

      def list
        data('/agent-webhooks')
      end

      def get(id)
        fetch("/agent-webhooks/#{Wire.segment(id)}")
      end

      # Delete an endpoint with its delivery log. Returns +nil+.
      def delete(id)
        @transport.request(:delete, "/agent-webhooks/#{Wire.segment(id)}")
        nil
      end

      # An endpoint's deliveries, newest first: +{ deliveries:, total: }+.
      def deliveries(id, limit: nil, offset: nil)
        answer = fetch("/agent-webhooks/#{Wire.segment(id)}/deliveries", limit: limit, offset: offset)
        { deliveries: answer.fetch(:data), total: answer.fetch(:total) }
      end

      # Queue a +webhook.test+ delivery.
      def test(id)
        submit(:post, "/agent-webhooks/#{Wire.segment(id)}/test")
      end

      # Queue a delivery of the same event again.
      def resend(id, delivery_id)
        submit(:post, "/agent-webhooks/#{Wire.segment(id)}/deliveries/#{Wire.segment(delivery_id)}/resend")
      end
    end
  end
end
