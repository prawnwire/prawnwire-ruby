# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../lib', __dir__)
require 'prawnwire'
require 'minitest/autorun'
require_relative 'support/mock_server'

FIXTURES = JSON.parse(File.read(File.expand_path('fixtures/cases.json', __dir__))).freeze
