# frozen_string_literal: true

require_relative 'prawnwire/version'
require_relative 'prawnwire/error'
require_relative 'prawnwire/wire'
require_relative 'prawnwire/transport'
require_relative 'prawnwire/webhooks'
require_relative 'prawnwire/resources/resource'
require_relative 'prawnwire/resources/directory'
require_relative 'prawnwire/resources/emails'
require_relative 'prawnwire/resources/suppressions'
require_relative 'prawnwire/resources/contacts'
require_relative 'prawnwire/resources/agent_mailboxes'
require_relative 'prawnwire/resources/agent_webhooks'
require_relative 'prawnwire/resources/newsletters'
require_relative 'prawnwire/client'
require_relative 'prawnwire/railtie' if defined?(Rails::Railtie)
