# Changelog

All notable changes to this gem are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the gem follows
[Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.2.0] - 2026-12-27

Every change is additive, except that a contact now carries `user_id`. The conformance suite is now 267 cases.

### Added

- Sending with templates: `emails.send_with_template` and `emails.send_batch_with_templates`.
- `templates.list`, `create`, `get`, `edit`, `delete`, `stats` and `validate`.
- `events`, `segments`, `forms`, `goals`, `folders`, `campaigns`, `flows`, `newsletters`, `themes`, `footers`, `components`, `assets` and
  `sending_addresses` resources, `lists.get`, `create`, `update`, `delete` and `set_footer`, `fields.create` and `delete`,
  `contacts.batch`, `delete`, `suppression` and `suppression_remove`, and `suppressions.settings` and `update_settings`.
- Contacts are found by `user_id` as well as `email`; `contacts.upsert` takes `user_id`, `language` and `subscribed`.

## [0.1.0] - 2026-12-11

### Added

- `Prawnwire::Client` with every operation of the API: `me`, `emails` (`send`, `send_batch`, `list`, `get`),
  `suppressions`, `domains`, `members`, `plans`, `contacts`, `lists`, `fields`, `tags`, `hooks`,
  `agent_mailboxes` (with `messages` and `threads`) and `agent_webhooks`.
- `Prawnwire::Error` with `status`, `code`, `message` and `retry_after`, for the email style error body, the
  agent style error body, any other answer, network failures (`network_error`) and timeouts (`timeout`).
- `Prawnwire::Webhooks.verify_signature` for the `Prawnwire-Signature` header.
- `Prawnwire::DeliveryMethod`, the `:prawnwire` Action Mailer delivery method, registered when Rails is present.
- RBS signatures in `sig/`.
- No runtime dependencies: the client uses `net/http`. Ruby 3.1 and newer.
