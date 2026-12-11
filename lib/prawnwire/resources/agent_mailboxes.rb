# frozen_string_literal: true

module Prawnwire
  module Resources
    # Mailboxes your software creates for AI agents and test runners. Every call needs a key with the
    # +agent_mailboxes+ scope, or +agent_mailboxes:all+ to use mailboxes other keys created.
    class AgentMailboxes < Resource
      attr_reader :messages, :threads

      def initialize(transport)
        super
        @messages = AgentMessages.new(transport)
        @threads = AgentThreads.new(transport)
      end

      # Create a kept (+'kept'+) or throwaway mailbox. The mailbox is +status: 'ready'+, or +'creating'+ when that
      # takes long: use #get until it is ready. With +mailbox_key: { access:, days:, name: }+ (any may be left
      # out) the answer carries +mailbox_key+: a key, or +nil+ when the key could not be made. Without it, no
      # +mailbox_key+ member is present.
      def create(local_part:, domain:, name:, kind:, expires_in: nil, mailbox_key: nil)
        body = Wire.compact('local_part' => local_part, 'domain' => domain, 'name' => name, 'kind' => kind,
                            'expires_in' => expires_in, 'mailbox_key' => mailbox_key && Wire.compact(mailbox_key))
        submit(:post, '/agent-mailboxes', body)
      end

      # The mailboxes the key may use, newest first: +{ mailboxes:, next_cursor: }+.
      def list(limit: nil, cursor: nil)
        answer = fetch('/agent-mailboxes', limit: limit, cursor: cursor)
        { mailboxes: answer.fetch(:data), next_cursor: answer[:next_cursor] }
      end

      def get(address)
        fetch(AgentMailboxes.path(address))
      end

      # Rename a mailbox, or give a throwaway mailbox a new expiry counted from now (+expires_in+, seconds).
      def update(address, name: nil, expires_in: nil)
        submit(:patch, AgentMailboxes.path(address), Wire.compact('name' => name, 'expires_in' => expires_in))
      end

      # Queue the deletion of a mailbox and its mail. Returns the mailbox with +status: 'deleting'+.
      def delete(address)
        submit(:delete, AgentMailboxes.path(address))
      end

      # A +pwmk_+ key that opens only this mailbox: +{ id:, key:, access:, expires_at: }+. The key is shown once.
      def create_key(address, access: nil, days: nil, name: nil)
        body = Wire.compact('access' => access, 'days' => days, 'name' => name)
        submit(:post, "#{AgentMailboxes.path(address)}/keys", body)
      end

      def get_policy(address)
        fetch("#{AgentMailboxes.path(address)}/policy")
      end

      # Change the caps, the loop guard setting or the pause switch. What you leave out stays as it is.
      def update_policy(address, send_daily_cap: nil, thread_reply_cap: nil, reply_to_automated: nil, paused: nil)
        body = Wire.compact('send_daily_cap' => send_daily_cap, 'thread_reply_cap' => thread_reply_cap,
                            'reply_to_automated' => reply_to_automated, 'paused' => paused)
        submit(:patch, "#{AgentMailboxes.path(address)}/policy", body)
      end

      # Replace the allow and block lists you pass, each +{ allow: [...], block: [...] }+. A list you leave out is
      # kept; an empty list clears it.
      def replace_rules(address, inbound: nil, outbound: nil)
        body = Wire.compact('inbound' => inbound, 'outbound' => outbound)
        submit(:put, "#{AgentMailboxes.path(address)}/rules", body)
      end

      def self.path(address)
        "/agent-mailboxes/#{Wire.segment(address)}"
      end
    end

    # Messages in an agent mailbox: read them, and send from it.
    class AgentMessages < Resource
      FOLDERS = %w[inbox archive trash junk].freeze

      # What arrived in the Inbox and Junk folders, newest arrival first: +{ messages:, next_cursor: }+. +since+ is a
      # Time or an ISO 8601 string.
      def list(address, since: nil, to: nil, from: nil, subject: nil, limit: nil, cursor: nil)
        query = { since: since, to: to, from: from, subject: subject, limit: limit, cursor: cursor }
        answer = fetch("#{AgentMailboxes.path(address)}/messages", query)
        { messages: answer.fetch(:data), next_cursor: answer[:next_cursor] }
      end

      # One message with its +text+, +html+, +links+ and +attachments+.
      def get(address, id)
        fetch("#{AgentMailboxes.path(address)}/messages/#{Wire.segment(id)}")
      end

      # Send from a kept mailbox, or answer a message with +reply_to_message_id+ (the API's +reply_to+, which is not a
      # Reply-To header). Recipients are strings or +{ name:, address: }+ Hashes, one or an array. Returns
      # +{ message_id:, thread_key:, to: }+ once the mailbox has accepted the message, which is not delivered.
      #
      # Raises Prawnwire::Error with code +daily_cap+, +thread_cap+, +allowance+, +paused+, +receive_only+,
      # +recipient_blocked+, +recipient_not_allowed+ or +loop_guard+ when a rule or a limit refuses the send.
      def send(address, to: nil, cc: nil, bcc: nil, subject: nil, text: nil, html: nil, reply_to_message_id: nil)
        body = Wire.compact('to' => recipients(to), 'cc' => recipients(cc), 'bcc' => recipients(bcc),
                            'subject' => subject, 'text' => text, 'html' => html, 'reply_to' => reply_to_message_id)
        submit(:post, "#{AgentMailboxes.path(address)}/messages", body)
      end

      # An attachment's bytes: +{ content:, content_type:, filename: }+. +content+ is a binary String; the type and
      # the name are +nil+ when the mailbox sent none. Sizes over 25 MB are refused.
      def download_attachment(address, id, attachment_id)
        @transport.download("#{AgentMailboxes.path(address)}/messages/#{Wire.segment(id)}/attachments/" \
                            "#{Wire.segment(attachment_id)}")
      end

      # Move a message to +inbox+, +archive+, +trash+ or +junk+. Returns +{ id:, folder: }+ with the new id.
      def move(address, id, folder)
        submit(:post, "#{AgentMailboxes.path(address)}/messages/#{Wire.segment(id)}/move", { 'folder' => folder })
      end

      # Add and remove labels in one call. Returns +{ id:, labels: }+ with all of the message's labels.
      def set_labels(address, id, add: nil, remove: nil)
        submit(:post, "#{AgentMailboxes.path(address)}/messages/#{Wire.segment(id)}/labels",
               Wire.compact('add' => add, 'remove' => remove))
      end

      private

      def recipients(value)
        return nil if value.nil?

        (value.is_a?(Array) ? value : [value]).map do |recipient|
          recipient.is_a?(Hash) ? { 'name' => recipient[:name], 'address' => recipient[:address] } : recipient
        end
      end
    end

    # Conversations in an agent mailbox, sent mail included.
    class AgentThreads < Resource
      # Threads, newest activity first: +{ threads:, next_cursor: }+.
      def list(address, limit: nil, cursor: nil)
        answer = fetch("#{AgentMailboxes.path(address)}/threads", limit: limit, cursor: cursor)
        { threads: answer.fetch(:data), next_cursor: answer[:next_cursor] }
      end

      # One thread with its +messages+, oldest first.
      def get(address, thread_id)
        fetch("#{AgentMailboxes.path(address)}/threads/#{Wire.segment(thread_id)}")
      end
    end
  end
end
