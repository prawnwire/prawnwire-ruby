# frozen_string_literal: true

module Prawnwire
  module Resources
    # Newsletter contacts.
    class Contacts < Resource
      # Add a contact or update the one with this +email+: +{ created:, contact: }+. A new contact needs a
      # +consent_statement+. Pass +name: nil+ to clear the name; leave +name+ out to keep it. The keys of +fields+
      # are yours and are sent as they are.
      def upsert(email:, name: UNSET, fields: nil, tags: nil, lists: nil, consent_statement: nil)
        body = Wire.compact('email' => email, 'fields' => fields, 'tags' => tags, 'lists' => lists,
                            'consent_statement' => consent_statement)
        body['name'] = name unless name.equal?(UNSET)
        answer = submit(:post, '/contacts', body)
        { created: answer.fetch(:created), contact: answer.fetch(:data) }
      end

      # A page of contacts: +{ contacts:, total: }+. A lookup by +email+ has a +total+ of +nil+.
      def list(email: nil, limit: nil, offset: nil, status: nil, tag: nil)
        answer = fetch('/contacts', email: email, limit: limit, offset: offset, status: status, tag: tag)
        { contacts: answer.fetch(:data), total: answer[:total] }
      end

      # Recent contacts for one +event+ ('subscribed', 'unsubscribed', ...).
      def recent(event:, limit: nil)
        data('/contacts/recent', event: event, limit: limit)
      end

      def get(contact_id)
        data("/contacts/#{Wire.segment(contact_id)}")
      end

      # Add a tag to the contact with this email. Returns the contact.
      def add_tag(email:, tag:)
        submit(:post, '/contacts/tags', { 'email' => email, 'tag' => tag }).fetch(:data)
      end

      # Remove a tag from the contact with this email. Returns the contact.
      def remove_tag(email:, tag:)
        submit(:post, '/contacts/tags/remove', { 'email' => email, 'tag' => tag }).fetch(:data)
      end
    end

    # Webhook hooks for newsletter events (not the agent mailbox webhooks).
    class Hooks < Resource
      # Returns +{ id:, event:, target_url:, created_at:, secret: }+. The secret is in this answer only.
      def create(event:, target_url:)
        submit(:post, '/hooks', { 'event' => event, 'target_url' => target_url }).fetch(:data)
      end

      # Returns +nil+.
      def delete(hook_id)
        @transport.request(:delete, "/hooks/#{Wire.segment(hook_id)}")
        nil
      end
    end
  end
end
