# frozen_string_literal: true

require 'base64'
require 'time'

# Maps the neutral names, inputs and results of the conformance suite to the Ruby SDK and back.
module Neutral
  RAW_KEYS = %w[metadata fields properties templateModel testRenderModel suggestedTemplateModel blocks trigger config
                scope criteria rule style listBlocks allBlocks goal lanes steps lists event email].freeze
  BATCH_KEYS = %w[contacts events messages].freeze
  # An argument named like a reserved word gets a trailing underscore: +alias_+.
  RESERVED = %w[alias class end in next self].freeze

  OPERATIONS = {
    'me' => ->(c, _) { c.me },
    'domains.list' => ->(c, _) { c.domains.list },
    'members.list' => ->(c, _) { c.members.list },
    'plans.list' => ->(c, _) { c.plans.list },
    'emails.send' => ->(c, i) { c.emails.send(**i) },
    'emails.sendBatch' => ->(c, i) { c.emails.send_batch(i[:messages]) },
    'emails.list' => ->(c, i) { c.emails.list(**i) },
    'emails.get' => ->(c, i) { c.emails.get(i[:id]) },
    'suppressions.list' => ->(c, i) { c.suppressions.list(**i) },
    'suppressions.create' => ->(c, i) { c.suppressions.create(i[:addresses]) },
    'suppressions.delete' => ->(c, i) { c.suppressions.delete(i[:addresses]) },
    'contacts.upsert' => ->(c, i) { c.contacts.upsert(**i) },
    'contacts.list' => ->(c, i) { c.contacts.list(**i) },
    'contacts.recent' => ->(c, i) { c.contacts.recent(**i) },
    'contacts.get' => ->(c, i) { c.contacts.get(i[:contact_id]) },
    'contacts.addTag' => ->(c, i) { c.contacts.add_tag(**i) },
    'contacts.removeTag' => ->(c, i) { c.contacts.remove_tag(**i) },
    'lists.list' => ->(c, _) { c.lists.list },
    'fields.list' => ->(c, _) { c.fields.list },
    'tags.list' => ->(c, _) { c.tags.list },
    'hooks.create' => ->(c, i) { c.hooks.create(**i) },
    'hooks.delete' => ->(c, i) { c.hooks.delete(i[:hook_id]) },
    'agentMailboxes.create' => ->(c, i) { c.agent_mailboxes.create(**i) },
    'agentMailboxes.list' => ->(c, i) { c.agent_mailboxes.list(**i) },
    'agentMailboxes.get' => ->(c, i) { c.agent_mailboxes.get(i[:address]) },
    'agentMailboxes.delete' => ->(c, i) { c.agent_mailboxes.delete(i[:address]) },
    'agentMailboxes.update' => ->(c, i) { c.agent_mailboxes.update(i[:address], **i[:changes]) },
    'agentMailboxes.createKey' => ->(c, i) { c.agent_mailboxes.create_key(i[:address], **(i[:options] || {})) },
    'agentMailboxes.getPolicy' => ->(c, i) { c.agent_mailboxes.get_policy(i[:address]) },
    'agentMailboxes.updatePolicy' => ->(c, i) { c.agent_mailboxes.update_policy(i[:address], **i[:changes]) },
    'agentMailboxes.replaceRules' => ->(c, i) { c.agent_mailboxes.replace_rules(i[:address], **i[:rules]) },
    'agentMailboxes.messages.list' => ->(c, i) { c.agent_mailboxes.messages.list(i[:address], **i.except(:address)) },
    'agentMailboxes.messages.get' => ->(c, i) { c.agent_mailboxes.messages.get(i[:address], i[:id]) },
    'agentMailboxes.messages.send' => ->(c, i) { c.agent_mailboxes.messages.send(i[:address], **i.except(:address)) },
    'agentMailboxes.messages.downloadAttachment' => lambda { |c, i|
      c.agent_mailboxes.messages.download_attachment(i[:address], i[:id], i[:attachment_id])
    },
    'agentMailboxes.messages.move' => ->(c, i) { c.agent_mailboxes.messages.move(i[:address], i[:id], i[:folder]) },
    'agentMailboxes.messages.setLabels' => lambda { |c, i|
      c.agent_mailboxes.messages.set_labels(i[:address], i[:id], **i[:changes])
    },
    'agentMailboxes.threads.list' => ->(c, i) { c.agent_mailboxes.threads.list(i[:address], **i.except(:address)) },
    'agentMailboxes.threads.get' => ->(c, i) { c.agent_mailboxes.threads.get(i[:address], i[:thread_id]) },
    'agentWebhooks.create' => ->(c, i) { c.agent_webhooks.create(**i) },
    'agentWebhooks.list' => ->(c, _) { c.agent_webhooks.list },
    'agentWebhooks.get' => ->(c, i) { c.agent_webhooks.get(i[:id]) },
    'agentWebhooks.delete' => ->(c, i) { c.agent_webhooks.delete(i[:id]) },
    'agentWebhooks.deliveries' => ->(c, i) { c.agent_webhooks.deliveries(i[:id], **i.except(:id)) },
    'agentWebhooks.test' => ->(c, i) { c.agent_webhooks.test(i[:id]) },
    'agentWebhooks.resend' => ->(c, i) { c.agent_webhooks.resend(i[:id], i[:delivery_id]) }
  }.freeze

  module_function

  # The call for a case. A case with +pathParams+ is one of the Templates and Newsletters operations, which share one
  # shape (conformance README 2.1): path parameters first, then the rest as keywords, or as one array for a batch.
  def operation(kase)
    return OPERATIONS.fetch(kase['operation']) unless kase.key?('pathParams')

    *namespaces, method = kase['operation'].split('.').map { |part| snake(part) }
    path_keys = kase['pathParams'].map { |name| snake(name).to_sym }
    lambda do |client, input|
      target = namespaces.reduce(client) { |object, name| object.public_send(name) }
      rest = input.except(*path_keys)
      arguments = path_keys.map { |key| input[key] }
      unless rest.size == 1 && BATCH_KEYS.include?(camel(rest.keys.first))
        return target.public_send(method, *arguments,
                                  **rest)
      end

      target.public_send(method, *arguments, rest.values.first)
    end
  end

  def argument(name)
    snake = snake(name)
    (RESERVED.include?(snake) ? "#{snake}_" : snake).to_sym
  end

  def snake(name)
    name.gsub(/[A-Z]/) { |letter| "_#{letter.downcase}" }
  end

  # The neutral lowerCamelCase input as Ruby keyword arguments: snake case symbols, except in user data.
  def input(value, key = nil)
    case value
    when Hash
      return Base64.decode64(value['$bytesBase64']) if value.key?('$bytesBase64')
      return Time.iso8601(value['$datetime']) if value.key?('$datetime')
      return value if RAW_KEYS.include?(key) || (key == 'headers' && !value.key?('name'))

      value.to_h { |name, item| [argument(name), input(item, name)] }
    when Array then value.map { |item| input(item, key) }
    else value
    end
  end

  # A Ruby result as the neutral lowerCamelCase JSON value.
  def result(value)
    case value
    when Hash then value.to_h { |name, item| [name.is_a?(Symbol) ? camel(name) : name, result(item)] }
    when Array then value.map { |item| result(item) }
    else value
    end
  end

  def camel(name)
    name.to_s.gsub(/_([a-z\d])/) { Regexp.last_match(1).upcase }
  end

  # The neutral result of a download: the bytes as base64.
  def download(value)
    { 'contentBase64' => Base64.strict_encode64(value[:content]), 'contentType' => value[:content_type],
      'filename' => value[:filename] }
  end
end
