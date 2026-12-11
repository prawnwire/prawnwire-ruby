# frozen_string_literal: true

require_relative 'lib/prawnwire/version'

Gem::Specification.new do |spec|
  spec.name = 'prawnwire'
  spec.version = Prawnwire::VERSION
  spec.authors = ['Prawnwire']
  spec.summary = 'The official Ruby client for the Prawnwire email send API.'
  spec.description = 'No runtime dependencies. Send email, read activity, manage contacts, agent mailboxes and ' \
                     'webhooks, verify webhook signatures, and deliver Action Mailer mail through Prawnwire.'
  spec.homepage = 'https://github.com/prawnwire/prawnwire-ruby'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.1'

  spec.metadata = {
    'source_code_uri' => spec.homepage,
    'changelog_uri' => "#{spec.homepage}/blob/main/CHANGELOG.md",
    'bug_tracker_uri' => "#{spec.homepage}/issues",
    'rubygems_mfa_required' => 'true'
  }

  spec.files = Dir['lib/**/*.rb', 'sig/**/*.rbs', 'README.md', 'CHANGELOG.md', 'LICENSE']
  spec.require_paths = ['lib']
end
