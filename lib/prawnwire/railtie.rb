# frozen_string_literal: true

require_relative 'delivery_method'

module Prawnwire
  # Registers the +:prawnwire+ Action Mailer delivery method in a Rails app.
  class Railtie < ::Rails::Railtie
    initializer 'prawnwire.add_delivery_method', before: 'action_mailer.set_configs' do
      ActiveSupport.on_load(:action_mailer) do
        add_delivery_method :prawnwire, Prawnwire::DeliveryMethod
      end
    end
  end
end
