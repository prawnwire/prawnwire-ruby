# frozen_string_literal: true

module Prawnwire
  module Resources
    # Newsletter contacts.
    class Contacts < Resource
      # Add a contact or update the one with this +email+ or +user_id+: +{ created:, contact: }+. A new contact needs
      # an +email+ and a +consent_statement+. Pass +name: nil+ (or +language: nil+) to clear it; leave it out to keep
      # it. +subscribed: false+ keeps a new contact out of the audience, or unsubscribes an existing one. The keys of
      # +fields+ are yours and are sent as they are.
      def upsert(email: nil, user_id: nil, name: UNSET, language: UNSET, subscribed: nil, fields: nil, tags: nil,
                 lists: nil, consent_statement: nil)
        body = Wire.compact('email' => email, 'user_id' => user_id, 'subscribed' => subscribed, 'fields' => fields,
                            'tags' => tags, 'lists' => lists, 'consent_statement' => consent_statement)
        body['name'] = name unless name.equal?(UNSET)
        body['language'] = language unless language.equal?(UNSET)
        answer = submit(:post, '/contacts', body)
        { created: answer.fetch(:created), contact: answer.fetch(:data) }
      end

      # A page of contacts: +{ contacts:, total: }+. A lookup by +email+ or +user_id+ has a +total+ of +nil+.
      def list(email: nil, user_id: nil, limit: nil, offset: nil, status: nil, tag: nil)
        answer = fetch('/contacts', email: email, user_id: user_id, limit: limit, offset: offset, status: status,
                                    tag: tag)
        { contacts: answer.fetch(:data), total: answer[:total] }
      end

      # Recent contacts for one +event+ ('subscribed', 'unsubscribed', ...).
      def recent(event:, limit: nil)
        data('/contacts/recent', event: event, limit: limit)
      end

      def get(contact_id)
        data("/contacts/#{Wire.segment(contact_id)}")
      end

      # Add a tag to the contact with this +email+ or +user_id+. Returns the contact.
      def add_tag(tag:, email: nil, user_id: nil)
        submit(:post, '/contacts/tags', Wire.compact('email' => email, 'user_id' => user_id, 'tag' => tag)).fetch(:data)
      end

      # Remove a tag from the contact with this +email+ or +user_id+. Returns the contact.
      def remove_tag(tag:, email: nil, user_id: nil)
        body = Wire.compact('email' => email, 'user_id' => user_id, 'tag' => tag)
        submit(:post, '/contacts/tags/remove', body).fetch(:data)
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
