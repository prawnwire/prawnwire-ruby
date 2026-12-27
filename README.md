# prawnwire

The official Ruby client for the [Prawnwire](https://prawnwire.com) email send API. No runtime dependencies (it
uses `net/http`), RBS signatures, and an Action Mailer delivery method. Ruby 3.1 and newer.

```sh
bundle add prawnwire
# or: gem install prawnwire
```

## Send an email

Create an API key in the Prawnwire console with the `email:send` scope. Send from an address on one of your
verified domains.

```ruby
require 'prawnwire'

client = Prawnwire::Client.new # reads PRAWNWIRE_API_KEY, or pass the key: Prawnwire::Client.new(api_key: 'pw_live_...')

result = client.emails.send(
  from: 'Ada <ada@example.com>',
  to: 'grace@example.org', # or ['grace@example.org', 'linus@example.org']
  subject: 'Welcome',
  text: 'Hi Grace, welcome aboard.',
  html: '<p>Hi Grace, welcome aboard.</p>',
  tag: 'welcome',
  metadata: { 'plan' => 'pro' },
  attachments: [{ filename: 'guide.pdf', content: File.binread('guide.pdf'), content_type: 'application/pdf' }]
)
result[:message_id]   # => "9d1f7c3a-..."
result[:submitted_at] # => "2026-12-10T09:30:00.123Z"
```

A message needs `from`, at least one `to`, and `text`, `html` or both. The other keywords are `cc`, `bcc`,
`reply_to`, `subject`, `headers` (a Hash, or a list of `{ name:, value: }`), `tag`, `metadata`, `attachments`,
`track_opens` and `message_stream` (`'broadcast'` sends to a newsletter audience). Attachment `content` is a base64
String, or raw bytes in a binary String such as `File.binread` returns. Several addresses are sent comma-separated,
so put a display name that contains a comma in quotes: `'"Doe, Jane" <jane@example.org>'`.

Limits: 50 recipients across `to`, `cc` and `bcc`, 10 MB per message including attachments.

Results are plain Hashes with snake case Symbol keys. The keys of `metadata` and of a contact's `fields` are yours:
they are never renamed and stay Strings. Properties the API adds later come through untouched, so an older gem does
not break on a newer API.

## Send a batch

`emails.send_batch` sends up to 500 messages in one request and returns one result per message, in order. A message
the API refuses does not raise; check `:ok`.

```ruby
results = client.emails.send_batch(
  users.map do |user|
    { from: 'Ada <ada@example.com>', to: user.email, subject: 'Your weekly summary', text: summary_for(user) }
  end
)

results.zip(users).each do |result, user|
  if result[:ok]
    puts "#{user.email} #{result[:message_id]}"
  else
    warn "#{user.email} #{result[:error_code]} #{result[:message]}"
  end
end
```

## Rails

The gem registers a `:prawnwire` Action Mailer delivery method when Rails is present.

```ruby
# config/environments/production.rb
config.action_mailer.delivery_method = :prawnwire
config.action_mailer.prawnwire_settings = { api_key: Rails.application.credentials.prawnwire_api_key }
```

The settings are `api_key` (default: `PRAWNWIRE_API_KEY`), `base_url` and `timeout`. Text and HTML parts,
`cc`, `bcc`, `reply_to`, attachments (inline ones keep their content id) and `In-Reply-To`, `References` and `X-`
headers are sent. Two headers steer the API call and are not sent as headers: `X-Prawnwire-Tag` sets the `tag`
and `X-Prawnwire-Message-Stream` the `message_stream`.

```ruby
class WelcomeMailer < ApplicationMailer
  def welcome(user)
    headers['X-Prawnwire-Tag'] = 'welcome'
    mail(to: user.email, subject: 'Welcome')
  end
end
```

A refused message raises `Prawnwire::Error` from `deliver_now`. Without Rails, register the method yourself:

```ruby
require 'prawnwire/delivery_method'
ActionMailer::Base.add_delivery_method :prawnwire, Prawnwire::DeliveryMethod
```

## Send with a template

Write a template once, then send it with the values for each message.

```ruby
client.templates.create(name: 'Receipt', alias_: 'receipt', subject: 'Receipt {{receipt_id}}',
                        html_body: '<p>Hi {{name}}, thanks for your order.</p>')

result = client.emails.send_with_template(
  from: 'Northwind <billing@example.com>',
  to: 'ada@example.com',
  template_alias: 'receipt', # or template_id: 7
  template_model: { name: 'Ada', receipt_id: 'R-7' }
)
result[:message_id]
```

`send_with_template` takes the keywords of `send` except `subject`, `html` and `text`, plus `template_id` or `template_alias` and
`template_model`. The keys of `template_model` are yours and are never renamed. A value the template writes outside any section is
required: leave it out and the call raises `Prawnwire::Error` with code `1120`. `send_batch_with_templates(messages)` sends up to 500
and returns one result per message, like `send_batch`.

`templates.list`, `get`, `edit`, `delete`, `stats` and `validate` manage templates and need the `templates` scope. An argument named like a
Ruby reserved word has a trailing underscore: `alias_:`.

## Other methods

| Call | Does | Key scope |
|---|---|---|
| `emails.list(count:, offset:, status:, recipient:, from_email:, tag:, subject:, from_date:, to_date:, message_stream:)` | A page of sent and queued messages: `{ total_count:, messages: }` | `email:read` |
| `emails.get(id)` | One message with bodies and delivery `events` | `email:read` |
| `suppressions.list(reason:, origin:, from_date:, to_date:, email_address:)` | Addresses the organization will not send to | `email:read` |
| `suppressions.create(addresses)` | Suppress addresses | `email:send` |
| `suppressions.delete(addresses)` | Reactivate addresses | `email:send` |
| `domains.list` | The organization's domains | `domains:read` |
| `members.list` | The organization's members | `members:read` |
| `plans.list` | The public plans and newsletter tiers | none |
| `contacts.upsert(email:, name:, fields:, tags:, lists:, consent_statement:)` | Add or update a newsletter contact: `{ created:, contact: }` | `contacts:write` |
| `contacts.list(email:, limit:, offset:, status:, tag:)` | A page of contacts: `{ contacts:, total: }` | `contacts:read` |
| `contacts.recent(event:, limit:)` | Recent contacts for an event | `contacts:read` |
| `contacts.get(contact_id)` | One contact | `contacts:read` |
| `contacts.add_tag(email:, tag:)`, `contacts.remove_tag(email:, tag:)` | Tag a contact | `contacts:write` |
| `lists.list`, `fields.list`, `tags.list` | Lists, custom fields and tags | `contacts:read` |
| `hooks.create(event:, target_url:)`, `hooks.delete(hook_id)` | Webhooks for newsletter events | `contacts:write` |
| `me` | The organization and key you are authenticated as | none |

The contact, list, field, tag and hook calls need the organization to have Newsletters turned on (otherwise the API answers code `1235`). `contacts.upsert` needs a `consent_statement` for a new contact. Pass `name: nil` to clear a name, and leave `name`
out to keep it.

## Events, audiences and campaigns

The rest of the Newsletters API has one resource each. Arguments are keywords and results are Hashes with snake case symbol keys; documents
you write (`blocks`, `steps`, `criteria`, `fields`, `properties`) keep their own names. A call returns the object the API sent, without its
`data` wrapper. Leave out a keyword to keep the value; pass `nil` to clear it.

| Resource | Methods |
|---|---|
| `events` | `send`, `batch`, `names`, `declare` |
| `contacts` | `batch`, `delete`, `suppression`, `suppression_remove`, plus the methods above; a contact is also found by `user_id` |
| `lists`, `fields` | `get`, `create`, `update`, `delete`, `set_footer`; `fields.create`, `fields.delete` |
| `segments`, `forms`, `goals` | `list`, `create`, `update`, `delete`; `segments.count` |
| `folders` | `list`, `create`, `rename`, `delete`, `move` |
| `campaigns` | `list`, `create`, `get`, `update`, `duplicate`, `submit`, `schedule`, `pause`, `resume`, `cancel`, `report`, `attach_goal` |
| `flows` | `list`, `create`, `get`, `update`, `duplicate`, `turn_on`, `turn_off`, `pause`, `resume`, `stop`, `backfill`, `report` |
| `newsletters` | `render`, `check`, `test` |
| `themes`, `footers`, `components`, `assets` | `list`, `create`, `update`, `delete`, plus `set_default`, `get` and `upload` where they apply |
| `sending_addresses` | `list` |
| `suppressions` | `settings`, `update_settings` |

```ruby
client.events.send(name: 'plan_upgraded', user_id: 'usr_42', properties: { plan: 'pro' }, idempotency_key: 'evt-1')
campaign = client.campaigns.get(campaign_id)
```

## Agent mailboxes

Give an AI agent or a test runner a mailbox of its own on your verified domain. Create a key with the
`agent_mailboxes` scope in the Prawnwire console (it creates mailboxes and uses the ones it created;
`agent_mailboxes:all` uses every one in the organization). See the
[agent mailbox docs](https://docs.prawnwire.com/agents/overview/) for kept and throwaway mailboxes, limits and rules.

```ruby
# A throwaway mailbox for a sign-up test: it only receives, and deletes itself after an hour.
started_at = Time.now
mailbox = client.agent_mailboxes.create(
  local_part: 'walk-3', domain: 'example.com', name: 'Sign-up walk 3', kind: 'throwaway', expires_in: 3600
)

# ...trigger the email to mailbox[:address], then read what arrived:
page = client.agent_mailboxes.messages.list(mailbox[:address], since: started_at)
mail = client.agent_mailboxes.messages.get(mailbox[:address], page[:messages].first[:id])
mail[:links] # => [{ url: '...', text: '...' }]

# A kept mailbox can send and answer in a thread:
client.agent_mailboxes.messages.send(
  'support-agent@example.com',
  to: 'ada@example.com',
  text: 'Thanks, we are looking into it.',
  reply_to_message_id: mail[:id] # the API's reply_to; it is not a Reply-To header
)
```

| Call | Does | Endpoint |
|---|---|---|
| `agent_mailboxes.create(local_part:, domain:, name:, kind:, expires_in:, mailbox_key:)` | Create a kept or throwaway mailbox, with a mailbox key if asked | `POST /agent-mailboxes` |
| `agent_mailboxes.list(limit:, cursor:)` | The mailboxes the key may use: `{ mailboxes:, next_cursor: }` | `GET /agent-mailboxes` |
| `agent_mailboxes.get(address)` | One mailbox | `GET /agent-mailboxes/{address}` |
| `agent_mailboxes.update(address, name:, expires_in:)` | Rename, or move a throwaway mailbox's expiry | `PATCH /agent-mailboxes/{address}` |
| `agent_mailboxes.delete(address)` | Queue the deletion; its keys stop at once | `DELETE /agent-mailboxes/{address}` |
| `agent_mailboxes.create_key(address, access:, days:, name:)` | A `pwmk_` key for hosted MCP and the `prawnwire` command | `POST /agent-mailboxes/{address}/keys` |
| `agent_mailboxes.get_policy(address)` | Caps, pause switch, allow and block lists | `GET /agent-mailboxes/{address}/policy` |
| `agent_mailboxes.update_policy(address, send_daily_cap:, thread_reply_cap:, reply_to_automated:, paused:)` | Change the caps, loop guard setting or pause switch | `PATCH /agent-mailboxes/{address}/policy` |
| `agent_mailboxes.replace_rules(address, inbound:, outbound:)` | Replace the allow and block lists you pass | `PUT /agent-mailboxes/{address}/rules` |
| `agent_mailboxes.messages.list(address, since:, to:, from:, subject:, limit:, cursor:)` | Inbox and Junk, newest arrival first | `GET /agent-mailboxes/{address}/messages` |
| `agent_mailboxes.messages.get(address, id)` | One message with `text`, `html`, `links` and `attachments` | `GET /agent-mailboxes/{address}/messages/{id}` |
| `agent_mailboxes.messages.send(address, to:, cc:, bcc:, subject:, text:, html:, reply_to_message_id:)` | Send, or reply | `POST /agent-mailboxes/{address}/messages` |
| `agent_mailboxes.messages.download_attachment(address, id, attachment_id)` | `{ content:, content_type:, filename: }` | `GET /agent-mailboxes/{address}/messages/{id}/attachments/{attachmentId}` |
| `agent_mailboxes.messages.move(address, id, folder)` | Move to `inbox`, `archive`, `trash` or `junk`; the answer has the new id | `POST /agent-mailboxes/{address}/messages/{id}/move` |
| `agent_mailboxes.messages.set_labels(address, id, add:, remove:)` | Add and remove labels | `POST /agent-mailboxes/{address}/messages/{id}/labels` |
| `agent_mailboxes.threads.list(address, limit:, cursor:)` | Conversations, newest activity first | `GET /agent-mailboxes/{address}/threads` |
| `agent_mailboxes.threads.get(address, thread_id)` | One conversation with its messages | `GET /agent-mailboxes/{address}/threads/{threadId}` |
| `agent_webhooks.create(url:, events:, description:)` | Add an endpoint; the `secret` is in this answer only | `POST /agent-webhooks` |
| `agent_webhooks.list` | Endpoints this key may see | `GET /agent-webhooks` |
| `agent_webhooks.get(id)`, `agent_webhooks.delete(id)` | One endpoint, or delete it with its log | `/agent-webhooks/{id}` |
| `agent_webhooks.deliveries(id, limit:, offset:)` | The delivery log: `{ deliveries:, total: }` | `GET /agent-webhooks/{id}/deliveries` |
| `agent_webhooks.test(id)` | Queue a `webhook.test` delivery | `POST /agent-webhooks/{id}/test` |
| `agent_webhooks.resend(id, delivery_id)` | Deliver an event again | `POST /agent-webhooks/{id}/deliveries/{deliveryId}/resend` |

Refusals are `Prawnwire::Error`s whose `code` is the API's string code: `daily_cap`, `thread_cap`, `allowance`,
`paused`, `receive_only`, `loop_guard`, `recipient_blocked`, `recipient_not_allowed`, `quota_throwaways`,
`mailbox_not_ready`, `not_found` and the rest listed in the docs. `mailbox_key` is only in the answer of `create`
when you asked for a key, and is `nil` when the key could not be made.

## Webhooks

Prawnwire POSTs signed events to your endpoint. Check the `Prawnwire-Signature` header against the raw request body,
before any JSON parsing, with the endpoint secret (`whsec_...`, returned once by `agent_webhooks.create`):

```ruby
class PrawnwireWebhooksController < ApplicationController
  skip_forgery_protection

  def create
    payload = request.raw_post
    valid = Prawnwire::Webhooks.verify_signature(
      payload: payload,
      header: request.headers['Prawnwire-Signature'],
      secret: ENV.fetch('PRAWNWIRE_WEBHOOK_SECRET')
    )
    return head :bad_request unless valid

    event = JSON.parse(payload)
    # event['type'], event['data'] ...
    head :ok
  end
end
```

`verify_signature` returns `true` or `false` and never raises. It rejects a timestamp more than 300 seconds
from now; pass `tolerance_seconds:` to change that. It makes no network call.

## Errors

Every failure is a `Prawnwire::Error`:

```ruby
begin
  client.emails.send(message)
rescue Prawnwire::Error => e
  warn "#{e.status} #{e.code} #{e.message}"
  sleep(e.retry_after || 60) if e.status == 429 # the gem never sleeps or retries for you
end
```

| Member | Meaning |
|---|---|
| `status` | HTTP status. `0` when there was no response. |
| `code` | The API's string code (`"unauthorized"`, `"insufficient_scope"`), the email error code number (`10` invalid key, `300` invalid message, `400` From domain not verified, `405` daily limit, `406` all recipients suppressed, `701` message not found), or a client code. |
| `message` | A readable message. It never contains the API key. |
| `retry_after` | Seconds to wait, from `Retry-After` on a 429, else `nil`. |
| `cause` | The underlying exception for network failures and timeouts. |

Client codes: `missing_api_key` (no key passed and `PRAWNWIRE_API_KEY` unset), `network_error`, `timeout`
(default 30 seconds, set `timeout:`), `invalid_response` (a 2xx that is not JSON) and `http_error` (an answer that
is not the API's JSON). The client does not retry on its own: `emails.send` has no idempotency key, so a retry after a
timeout could send the mail twice.

## Test keys

A key that starts with `pw_test_` runs every check a live key does and answers like a real send, with a
`message_id`, but queues nothing and counts toward no limit. Use it in CI and local development. Test-key message ids
do not exist in activity, so `emails.get` on one answers code `701`.

## Options

```ruby
Prawnwire::Client.new(
  api_key: nil, # default: ENV['PRAWNWIRE_API_KEY']
  base_url: 'https://api.prawnwire.com/v1', # default
  timeout: 30 # seconds for the whole exchange; 0 turns the timeout off
)
```

A client holds no per-request state, so one instance can serve many threads. `inspect` and `to_s` never show the API
key. Signatures for every method are in `sig/prawnwire.rbs`.

## The API

Prawnwire's send API is Postmark-compatible: same paths under `https://api.prawnwire.com/v1`, same field names, same
error codes. See the [Postmark Email API](https://postmarkapp.com/developer/api/email-api) for the wire format. This
gem maps it to snake case, and Postmark's own libraries also work against Prawnwire by changing the base URL and
token.

## Development

```sh
bundle install
bundle exec rake # tests, rubocop and the RBS check
```

## License

MIT
