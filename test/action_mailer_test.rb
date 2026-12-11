# frozen_string_literal: true

require 'test_helper'
require 'prawnwire/delivery_method'
require 'action_mailer'

class WelcomeMailer < ActionMailer::Base
  default from: 'Ada Example <ada@example.com>'

  def plain
    mail(to: 'grace@example.org', subject: 'Plain') do |format|
      format.text { render plain: 'Hi Grace.' }
    end
  end

  def rich
    attachments['hello.txt'] = { mime_type: 'text/plain', content: 'Hello, Ada.' }
    attachments.inline['logo.png'] = 'PNGDATA'
    headers['X-Prawnwire-Tag'] = 'welcome'
    headers['X-Prawnwire-Message-Stream'] = 'broadcast'
    headers['X-Campaign'] = 'onboarding'
    mail(to: ['grace@example.org', '"Doe, Alan" <alan@example.net>'], cc: 'team@example.com',
         bcc: 'audit@example.com', reply_to: 'support@example.com', subject: 'Rich') do |format|
      format.text { render plain: 'Hi Grace.' }
      format.html { render html: '<p>Hi Grace.</p>'.html_safe }
    end
  end

  def html_only
    mail(to: 'grace@example.org', subject: 'Only HTML', content_type: 'text/html', body: '<p>Hi</p>')
  end
end

class ActionMailerTest < Minitest::Test
  ANSWER = { 'To' => 'grace@example.org', 'SubmittedAt' => '2026-12-10T09:30:00.123Z',
             'MessageID' => 'abc', 'ErrorCode' => 0, 'Message' => 'OK' }.freeze
  KEY = 'pw_live_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ'

  def setup
    @server = MockServer.new
    ActionMailer::Base.add_delivery_method :prawnwire, Prawnwire::DeliveryMethod
    ActionMailer::Base.delivery_method = :prawnwire
    ActionMailer::Base.prawnwire_settings = { api_key: KEY, base_url: @server.base_url }
  end

  def teardown
    mismatches = @server.mismatches
    @server.close
    assert_equal [], mismatches
  end

  def test_the_delivery_method_is_registered_under_prawnwire
    assert_equal Prawnwire::DeliveryMethod, ActionMailer::Base.delivery_methods[:prawnwire]
  end

  def test_a_plain_text_mail_is_sent_through_the_api
    arm('From' => 'Ada Example <ada@example.com>', 'To' => 'grace@example.org', 'Subject' => 'Plain',
        'TextBody' => 'Hi Grace.')
    WelcomeMailer.plain.deliver_now

    assert_equal [], @server.mismatches
    assert_equal 1, @server.count
  end

  def test_an_html_only_mail_sends_html_and_no_text
    arm('From' => 'Ada Example <ada@example.com>', 'To' => 'grace@example.org', 'Subject' => 'Only HTML',
        'HtmlBody' => '<p>Hi</p>')
    WelcomeMailer.html_only.deliver_now

    assert_equal [], @server.mismatches
    assert_equal 1, @server.count
  end

  def test_a_rich_mail_carries_every_part
    mail = WelcomeMailer.rich
    cid = mail.attachments.find(&:inline?).cid
    arm('From' => 'Ada Example <ada@example.com>', 'To' => 'grace@example.org, "Doe, Alan" <alan@example.net>',
        'Cc' => 'team@example.com', 'Bcc' => 'audit@example.com', 'ReplyTo' => 'support@example.com',
        'Subject' => 'Rich', 'TextBody' => 'Hi Grace.', 'HtmlBody' => '<p>Hi Grace.</p>',
        'Tag' => 'welcome', 'MessageStream' => 'broadcast',
        'Headers' => [{ 'Name' => 'X-Campaign', 'Value' => 'onboarding' }],
        'Attachments' => [
          { 'Name' => 'logo.png', 'Content' => 'UE5HREFUQQ==', 'ContentType' => 'image/png', 'ContentID' => cid },
          { 'Name' => 'hello.txt', 'Content' => 'SGVsbG8sIEFkYS4=', 'ContentType' => 'text/plain' }
        ])
    mail.deliver_now

    assert_equal [], @server.mismatches
    assert_equal 1, @server.count
  end

  def test_a_refused_message_raises_the_sdk_error
    arm({ 'From' => 'Ada Example <ada@example.com>', 'To' => 'grace@example.org', 'Subject' => 'Plain',
          'TextBody' => 'Hi Grace.' },
        { 'status' => 422, 'body' => { 'ErrorCode' => 400, 'Message' => 'Not verified.' } })
    error = assert_raises(Prawnwire::Error) { WelcomeMailer.plain.deliver_now }

    assert_equal [422, 400, 'Not verified.'], [error.status, error.code, error.message]
  end

  private

  def arm(body, answer = { 'status' => 200, 'body' => ANSWER })
    @server.arm({ 'method' => 'POST', 'path' => '/email', 'body' => body, 'query' => {},
                  'headers' => { 'authorization' => "Bearer #{KEY}", 'content-type' => 'application/json' } },
                answer)
  end
end
