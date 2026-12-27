# frozen_string_literal: true

module Prawnwire
  DEFAULT_BASE_URL = 'https://api.prawnwire.com/v1'
  DEFAULT_TIMEOUT = 30

  # Client for the Prawnwire API. Safe to share between threads: it keeps no per-request state.
  #
  #   client = Prawnwire::Client.new(api_key: 'pw_live_...') # or set PRAWNWIRE_API_KEY and pass nothing
  #   client.emails.send(from: 'Ada <ada@example.com>', to: 'grace@example.org', subject: 'Hi', text: 'Hello')
  class Client
    attr_reader :emails, :suppressions, :domains, :members, :plans, :contacts, :lists, :fields, :tags, :hooks,
                :agent_mailboxes, :agent_webhooks,
                :templates, :events, :segments, :forms, :goals, :folders, :campaigns, :flows,
                :newsletters, :themes, :components, :footers, :assets, :sending_addresses

    # +api_key+ is a +pw_live_...+ or +pw_test_...+ key; it defaults to the +PRAWNWIRE_API_KEY+ environment variable.
    # +base_url+ defaults to the production API. +timeout+ is in seconds, covers the whole exchange, and is
    # 30 by default; +0+ turns it off.
    #
    # Raises Prawnwire::Error with code +missing_api_key+ when there is no key.
    def initialize(api_key: nil, base_url: DEFAULT_BASE_URL, timeout: DEFAULT_TIMEOUT)
      key = (api_key || ENV.fetch('PRAWNWIRE_API_KEY', nil))&.strip
      if key.nil? || key.empty?
        raise Error.new('No API key. Pass one to Prawnwire::Client.new(api_key: ...) or set the PRAWNWIRE_API_KEY ' \
                        'environment variable.', status: 0, code: 'missing_api_key')
      end

      transport = Transport.new(api_key: key, base_url: base_url, timeout: timeout)
      @transport = transport
      @emails = Resources::Emails.new(transport)
      @suppressions = Resources::Suppressions.new(transport)
      @domains = Resources::Domains.new(transport)
      @members = Resources::Members.new(transport)
      @plans = Resources::Plans.new(transport)
      @contacts = Resources::Contacts.new(transport)
      @lists = Resources::Lists.new(transport)
      @fields = Resources::Fields.new(transport)
      @tags = Resources::Tags.new(transport)
      @hooks = Resources::Hooks.new(transport)
      @agent_mailboxes = Resources::AgentMailboxes.new(transport)
      @agent_webhooks = Resources::AgentWebhooks.new(transport)
      add_newsletter_resources(transport)
    end

    # The organization and key this client is authenticated as: +{ org: {...}, key: { scopes:, test:, ... } }+.
    def me
      Wire.from_wire(@transport.request(:get, '/me'))
    end

    def inspect
      "#<#{self.class.name} api_key=[REDACTED]>"
    end
    alias to_s inspect

    private

    def add_newsletter_resources(transport)
      @templates = Resources::Templates.new(transport)
      @events = Resources::Events.new(transport)
      @segments = Resources::Segments.new(transport)
      @forms = Resources::Forms.new(transport)
      @goals = Resources::Goals.new(transport)
      @folders = Resources::Folders.new(transport)
      @campaigns = Resources::Campaigns.new(transport)
      @flows = Resources::Flows.new(transport)
      @newsletters = Resources::Newsletters.new(transport)
      @themes = Resources::Themes.new(transport)
      @components = Resources::Components.new(transport)
      @footers = Resources::Footers.new(transport)
      @assets = Resources::Assets.new(transport)
      @sending_addresses = Resources::SendingAddresses.new(transport)
    end
  end
end
