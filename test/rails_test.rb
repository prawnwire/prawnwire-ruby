# frozen_string_literal: true

require 'test_helper'
require 'open3'
require 'rbconfig'

# The railtie loads only when Rails is present. Each check boots a fresh Ruby, because it depends on what is loaded
# before the gem is.
class RailsTest < Minitest::Test
  LIB = File.expand_path('../lib', __dir__)

  def test_without_rails_there_is_no_railtie_and_no_action_mailer_is_loaded
    output = run_ruby(<<~RUBY)
      require 'prawnwire'
      puts [defined?(Prawnwire::Railtie).inspect, defined?(ActionMailer).inspect].join(' ')
    RUBY

    assert_equal 'nil nil', output
  end

  def test_in_a_rails_app_the_delivery_method_and_its_settings_are_set_up
    output = run_ruby(<<~RUBY)
      require 'rails'
      require 'action_mailer/railtie'
      require 'prawnwire'

      class DemoApp < Rails::Application
        config.eager_load = false
        config.logger = Logger.new(nil)
        config.secret_key_base = 'x' * 64
        config.action_mailer.delivery_method = :prawnwire
        config.action_mailer.prawnwire_settings = { api_key: 'pw_test_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ' }
      end
      DemoApp.initialize!

      puts ActionMailer::Base.delivery_methods[:prawnwire]
      puts ActionMailer::Base.prawnwire_settings[:api_key]
    RUBY

    key = 'pw_test_abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQ'
    assert_equal ['Prawnwire::DeliveryMethod', key], output.lines.map(&:chomp)
  end

  private

  def run_ruby(code)
    output, status = Open3.capture2e({ 'BUNDLE_GEMFILE' => File.expand_path('../Gemfile', __dir__) },
                                     RbConfig.ruby, '-I', LIB, '-rbundler/setup', '-e', code)
    assert status.success?, output
    output.strip
  end
end
