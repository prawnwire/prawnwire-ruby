# frozen_string_literal: true

module Prawnwire
  module Resources
    # Sending, and reading message activity.
    class Emails < Resource
      # Send one message. Returns when the API has accepted it for delivery.
      #
      #   client.emails.send(from: 'Ada <ada@example.com>', to: 'grace@example.org', subject: 'Hello',
      #                      text: 'Hi Grace.')
      #   # => { to: 'grace@example.org', submitted_at: '...', message_id: '...', error_code: 0, message: 'OK' }
      #
      # +to+, +cc+, +bcc+ and +reply_to+ take a string or an array of strings. +headers+ is a Hash or an array of
      # +{ name:, value: }+ Hashes. An attachment is +{ filename:, content:, content_type:, content_id: }+ where
      # +content+ is a base64 String or raw bytes in a binary (ASCII-8BIT) String, as File.binread returns.
      # Set +message_stream: 'broadcast'+ to send to a newsletter audience.
      #
      # Raises Prawnwire::Error when the API refuses the message (status 422, +code+ the email style error code).
      def send(**message)
        Wire.from_wire(@transport.request(:post, '/email', body: message_body(**message)))
      end

      # Send up to 500 messages (Hashes with the keywords of #send) in one request. Returns one result per
      # message, in order: +{ ok: true, to:, submitted_at:, message_id:, error_code: 0, message: }+ or, for a message
      # the API refused, +{ ok: false, error_code:, message: }+. Raises only when the whole request fails.
      def send_batch(messages)
        batch_results(@transport.request(:post, '/email/batch', body: messages.map do |message|
          message_body(**message)
        end))
      end

      # Send one message with a template. Give +template_id+ or +template_alias+, and the values the template writes in
      # +template_model+ (its keys are yours and are never renamed). Takes the keywords of #send except +subject+,
      # +html+ and +text+. A value the template writes outside any section is required: a model without it is refused
      # with code 1120. Needs +email:send+.
      #
      #   client.emails.send_with_template(from: 'Northwind <billing@example.com>', to: 'ada@example.com',
      #                                    template_alias: 'receipt', template_model: { name: 'Ada' })
      def send_with_template(**message)
        Wire.from_wire(@transport.request(:post, '/email/withTemplate', body: template_body(**message)))
      end

      # Send up to 500 template messages (Hashes with the keywords of #send_with_template) in one request. One result
      # per message, in order, like #send_batch.
      def send_batch_with_templates(messages)
        body = { 'Messages' => messages.map { |message| template_body(**message) } }
        batch_results(@transport.request(:post, '/email/batchWithTemplates', body: body))
      end

      # A page of sent and queued messages, newest first: +{ total_count:, messages: [...] }+. Needs +email:read+.
      def list(count: nil, offset: nil, status: nil, recipient: nil, from_email: nil, tag: nil, subject: nil,
               from_date: nil, to_date: nil, message_stream: nil)
        fetch('/messages/outbound', count: count, offset: offset, status: status, recipient: recipient,
                                    fromemail: from_email, tag: tag, subject: subject, fromdate: from_date,
                                    todate: to_date, messagestream: message_stream)
      end

      # One message with its bodies and delivery +events+. Needs +email:read+. A message that does not exist is
      # status 422 with code 701.
      def get(id)
        answer = @transport.request(:get, "/messages/outbound/#{Wire.segment(id)}/details")
        events = Array(answer['MessageEvents']).map do |event|
          { recipient: event['Recipient'], type: event['Type'], received_at: event['ReceivedAt'],
            details: event.dig('Details', 'Summary') }
        end
        Wire.from_wire(answer.except('MessageEvents')).merge(events: events)
      end

      private

      def batch_results(answers)
        answers.map do |answer|
          result = Wire.from_wire(answer)
          if result[:error_code].zero?
            { ok: true, **result }
          else
            { ok: false, error_code: result[:error_code], message: result[:message] }
          end
        end
      end

      def template_body(from:, to:, template_model:, template_id: nil, template_alias: nil, cc: nil, bcc: nil,
                        reply_to: nil, headers: nil, tag: nil, metadata: nil, attachments: nil, message_stream: nil,
                        inline_css: nil, add_to_contacts: nil)
        Wire.compact(
          'From' => from, 'To' => Wire.addresses(to), 'Cc' => Wire.addresses(cc), 'Bcc' => Wire.addresses(bcc),
          'ReplyTo' => Wire.addresses(reply_to), 'TemplateId' => template_id, 'TemplateAlias' => template_alias,
          'TemplateModel' => template_model, 'Headers' => headers&.map { |header| header_body(header) }, 'Tag' => tag,
          'Metadata' => metadata, 'Attachments' => attachments&.map { |attachment| attachment_body(attachment) },
          'MessageStream' => message_stream, 'InlineCss' => inline_css, 'AddToContacts' => add_to_contacts
        )
      end

      def message_body(from:, to:, cc: nil, bcc: nil, reply_to: nil, subject: nil, html: nil, text: nil, headers: nil,
                       tag: nil, metadata: nil, attachments: nil, track_opens: nil, message_stream: nil)
        Wire.compact(
          'From' => from, 'To' => Wire.addresses(to), 'Cc' => Wire.addresses(cc), 'Bcc' => Wire.addresses(bcc),
          'ReplyTo' => Wire.addresses(reply_to), 'Subject' => subject, 'HtmlBody' => html, 'TextBody' => text,
          'Headers' => headers&.map { |header| header_body(header) }, 'Tag' => tag, 'Metadata' => metadata,
          'Attachments' => attachments&.map { |attachment| attachment_body(attachment) },
          'TrackOpens' => track_opens, 'MessageStream' => message_stream
        )
      end

      # A Hash of name => value becomes one header per pair, in order; a list of { name:, value: } keeps its order.
      def header_body(header)
        name, value = header.is_a?(Hash) ? header.values_at(:name, :value) : header
        { 'Name' => name.to_s, 'Value' => value }
      end

      def attachment_body(attachment)
        content = attachment[:content]
        content = [content].pack('m0') if content.encoding == Encoding::BINARY
        Wire.compact('Name' => attachment[:filename], 'Content' => content,
                     'ContentType' => attachment[:content_type], 'ContentID' => attachment[:content_id])
      end
    end
  end
end
