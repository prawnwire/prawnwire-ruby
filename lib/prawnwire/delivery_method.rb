# frozen_string_literal: true

require 'base64'

module Prawnwire
  # An Action Mailer delivery method.
  #
  #   # config/environments/production.rb
  #   config.action_mailer.delivery_method = :prawnwire
  #   config.action_mailer.prawnwire_settings = { api_key: Rails.application.credentials.prawnwire_api_key }
  #
  # The settings are +api_key+ (default: the PRAWNWIRE_API_KEY environment variable), +base_url+ and +timeout+, as
  # for Prawnwire::Client. A mail's +X-Prawnwire-Tag+ and +X-Prawnwire-Message-Stream+ headers become the message's
  # +tag+ and +message_stream+ and are not sent as headers. +In-Reply-To+, +References+ and other +X-+ headers are
  # passed on. A failure raises Prawnwire::Error.
  class DeliveryMethod
    PASSED_HEADERS = /\A(in-reply-to|references|x-.*)\z/i
    TAG_HEADER = 'x-prawnwire-tag'
    STREAM_HEADER = 'x-prawnwire-message-stream'

    attr_accessor :settings

    def initialize(settings = {})
      @settings = settings
    end

    # Sends +mail+ and returns the API's answer: +{ to:, submitted_at:, message_id:, ... }+.
    def deliver!(mail)
      client = Client.new(**settings.slice(:api_key, :base_url, :timeout))
      client.emails.send(**message_for(mail))
    end

    def inspect
      "#<#{self.class.name} settings=[REDACTED]>"
    end
    alias to_s inspect

    private

    def message_for(mail)
      text, html = bodies(mail)
      headers = passed_headers(mail)
      {
        from: addresses(mail[:from])&.join(', '), to: addresses(mail[:to]), cc: addresses(mail[:cc]),
        bcc: addresses(mail[:bcc]), reply_to: addresses(mail[:reply_to]), subject: mail.subject, text: text,
        html: html, attachments: attachments(mail), tag: header_value(mail, TAG_HEADER),
        message_stream: header_value(mail, STREAM_HEADER), headers: headers.empty? ? nil : headers
      }.compact
    end

    def addresses(field)
      list = field&.addrs&.map(&:to_s)
      list unless list.nil? || list.empty?
    end

    def bodies(mail)
      if mail.multipart?
        [mail.text_part&.decoded, mail.html_part&.decoded]
      elsif mail.mime_type == 'text/html'
        [nil, mail.body.decoded]
      else
        [mail.body.decoded, nil]
      end
    end

    def attachments(mail)
      list = mail.attachments.map do |attachment|
        { filename: attachment.filename, content: Base64.strict_encode64(attachment.body.decoded),
          content_type: attachment.mime_type, content_id: attachment.inline? ? attachment.cid : nil }
      end
      list unless list.empty?
    end

    def header_value(mail, name)
      mail.header.fields.find { |field| field.name.casecmp?(name) }&.value
    end

    def passed_headers(mail)
      mail.header.fields.filter_map do |field|
        next unless field.name.match?(PASSED_HEADERS)
        next if [TAG_HEADER, STREAM_HEADER].include?(field.name.downcase)

        { name: field.name, value: field.value }
      end
    end
  end
end
