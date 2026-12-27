# frozen_string_literal: true

module Prawnwire
  module Resources
    # What the Templates and Newsletters API adds to Contacts.
    class Contacts < Resource
      # Create or update up to 1,000 contacts.
      def batch(contacts)
        exchange(:post, '/contacts/batch', body: { 'contacts' => contacts })
      end

      # Delete a contact.
      def delete(email: UNSET, user_id: UNSET)
        exchange(:post, '/contacts/delete', body: Wire.only('email' => email, 'user_id' => user_id))
      end

      # Whether a contact is kept from newsletter mail, and why.
      def suppression(email: nil, user_id: nil)
        exchange(:get, '/contacts/suppression', query: { 'email' => email, 'user_id' => user_id })
      end

      # Subscribe a bounced contact again.
      def suppression_remove(email: UNSET, user_id: UNSET)
        exchange(:post, '/contacts/suppression/remove', body: Wire.only('email' => email, 'user_id' => user_id))
      end
    end

    # What the Templates and Newsletters API adds to Lists.
    class Lists < Resource
      # Create a list.
      def create(name:, double_opt_in: UNSET, newsletter_domain_id: UNSET, from_label: UNSET, from_name: UNSET,
                 reply_to: UNSET, auto_bcc: UNSET)
        exchange(:post,
                 '/lists',
                 body: Wire.only('name' => name,
                                 'double_opt_in' => double_opt_in,
                                 'newsletter_domain_id' => newsletter_domain_id,
                                 'from_label' => from_label,
                                 'from_name' => from_name,
                                 'reply_to' => reply_to,
                                 'auto_bcc' => auto_bcc))
      end

      # A list with its settings.
      def get(list_id)
        exchange(:get, "/lists/#{Wire.segment(list_id)}")
      end

      # Change a list.
      def update(list_id, name: UNSET, double_opt_in: UNSET, newsletter_domain_id: UNSET, from_label: UNSET,
                 from_name: UNSET, reply_to: UNSET, auto_bcc: UNSET)
        exchange(:patch,
                 "/lists/#{Wire.segment(list_id)}",
                 body: Wire.only('name' => name,
                                 'double_opt_in' => double_opt_in,
                                 'newsletter_domain_id' => newsletter_domain_id,
                                 'from_label' => from_label,
                                 'from_name' => from_name,
                                 'reply_to' => reply_to,
                                 'auto_bcc' => auto_bcc))
      end

      # Delete a list; its contacts stay.
      def delete(list_id)
        exchange(:delete, "/lists/#{Wire.segment(list_id)}")
      end

      # Give a list its own footer, or null for the default.
      def set_footer(list_id, footer_id:)
        exchange(:put, "/lists/#{Wire.segment(list_id)}/footer", body: Wire.only('footer_id' => footer_id))
      end
    end

    # What the Templates and Newsletters API adds to Fields.
    class Fields < Resource
      # Create a contact field.
      def create(key:, label:, type:)
        exchange(:post, '/fields', body: Wire.only('key' => key, 'label' => label, 'type' => type))
      end

      # Delete a contact field.
      def delete(key)
        exchange(:delete, "/fields/#{Wire.segment(key)}")
      end
    end

    # What the Templates and Newsletters API adds to Suppressions.
    class Suppressions < Resource
      # How long hard bounces stay suppressed.
      def settings(stream)
        exchange(:get, "/message-streams/#{Wire.segment(stream)}/suppressions/settings")
      end

      # Lift hard bounces after a number of days, or keep them.
      def update_settings(stream, hard_bounce_expiry_days:)
        exchange(:put,
                 "/message-streams/#{Wire.segment(stream)}/suppressions/settings",
                 body: Wire.only('HardBounceExpiryDays' => hard_bounce_expiry_days))
      end
    end

    # Your own templates, for sending with Emails#send_with_template. Needs the +templates+ scope.
    class Templates < Resource
      # List templates.
      def list(count: nil, offset: nil, template_type: nil)
        exchange(:get, '/templates', query: { 'Count' => count, 'Offset' => offset, 'TemplateType' => template_type })
      end

      # Create a template.
      def create(name: UNSET, alias_: UNSET, subject: UNSET, html_body: UNSET, text_body: UNSET)
        exchange(:post,
                 '/templates',
                 body: Wire.only('Name' => name,
                                 'Alias' => alias_,
                                 'Subject' => subject,
                                 'HtmlBody' => html_body,
                                 'TextBody' => text_body))
      end

      # Validate template content.
      def validate(subject: UNSET, html_body: UNSET, text_body: UNSET, test_render_model: UNSET)
        exchange(:post,
                 '/templates/validate',
                 body: Wire.only('Subject' => subject,
                                 'HtmlBody' => html_body,
                                 'TextBody' => text_body,
                                 'TestRenderModel' => test_render_model))
      end

      # Counts for a template.
      def stats(template_id_or_alias)
        exchange(:get, "/templates/#{Wire.segment(template_id_or_alias)}/stats")
      end

      # Get a template.
      def get(template_id_or_alias)
        exchange(:get, "/templates/#{Wire.segment(template_id_or_alias)}")
      end

      # Edit a template.
      def edit(template_id_or_alias, name: UNSET, alias_: UNSET, subject: UNSET, html_body: UNSET,
               text_body: UNSET)
        exchange(:put,
                 "/templates/#{Wire.segment(template_id_or_alias)}",
                 body: Wire.only('Name' => name,
                                 'Alias' => alias_,
                                 'Subject' => subject,
                                 'HtmlBody' => html_body,
                                 'TextBody' => text_body))
      end

      # Delete a template.
      def delete(template_id_or_alias)
        exchange(:delete, "/templates/#{Wire.segment(template_id_or_alias)}")
      end
    end

    # Events about your contacts. They start flows and show in a contact's history.
    class Events < Resource
      # Send an event about a contact.
      def send(name:, idempotency_key: nil, email: UNSET, user_id: UNSET, properties: UNSET, fields: UNSET,
               lists: UNSET, consent_statement: UNSET, occurred_at: UNSET)
        exchange(:post,
                 '/events',
                 headers: Wire.compact({ 'Idempotency-Key' => idempotency_key }),
                 body: Wire.only('name' => name,
                                 'email' => email,
                                 'user_id' => user_id,
                                 'properties' => properties,
                                 'fields' => fields,
                                 'lists' => lists,
                                 'consent_statement' => consent_statement,
                                 'occurred_at' => occurred_at))
      end

      # Record up to 1,000 events.
      def batch(events)
        exchange(:post, '/events/batch', body: { 'events' => events })
      end

      # List event names.
      def names
        exchange(:get, '/events/names')
      end

      # Declare an event name and its property types.
      def declare(name:, properties: UNSET)
        exchange(:post, '/events/names', body: Wire.only('name' => name, 'properties' => properties))
      end
    end

    # Saved segments of a list.
    class Segments < Resource
      # A list's segments.
      def list(list_id: nil)
        exchange(:get, '/segments', query: { 'list_id' => list_id })
      end

      # Save a segment.
      def create(list_id:, name:, criteria:)
        exchange(:post, '/segments', body: Wire.only('list_id' => list_id, 'name' => name, 'criteria' => criteria))
      end

      # Count who criteria match, before saving.
      def count(list_id:, criteria:)
        exchange(:post, '/segments/count', body: Wire.only('list_id' => list_id, 'criteria' => criteria))
      end

      # Change a segment.
      def update(segment_id, name: UNSET, criteria: UNSET)
        exchange(:patch,
                 "/segments/#{Wire.segment(segment_id)}",
                 body: Wire.only('name' => name,
                                 'criteria' => criteria))
      end

      # Delete a segment no campaign, flow or goal uses.
      def delete(segment_id)
        exchange(:delete, "/segments/#{Wire.segment(segment_id)}")
      end
    end

    # Signup forms.
    class Forms < Resource
      # Signup forms, each with its address.
      def list
        exchange(:get, '/forms')
      end

      # Create a signup form.
      def create(list_id:, form_slug:, confirmation_subject:, fields: UNSET, allowed_origins: UNSET,
                 title: UNSET, extra_list_ids: UNSET)
        exchange(:post,
                 '/forms',
                 body: Wire.only('list_id' => list_id,
                                 'form_slug' => form_slug,
                                 'confirmation_subject' => confirmation_subject,
                                 'fields' => fields,
                                 'allowed_origins' => allowed_origins,
                                 'title' => title,
                                 'extra_list_ids' => extra_list_ids))
      end

      # Change a signup form.
      def update(form_id, fields: UNSET, allowed_origins: UNSET, confirmation_subject: UNSET, title: UNSET,
                 extra_list_ids: UNSET)
        exchange(:patch,
                 "/forms/#{Wire.segment(form_id)}",
                 body: Wire.only('fields' => fields,
                                 'allowed_origins' => allowed_origins,
                                 'confirmation_subject' => confirmation_subject,
                                 'title' => title,
                                 'extra_list_ids' => extra_list_ids))
      end

      # Delete a signup form.
      def delete(form_id)
        exchange(:delete, "/forms/#{Wire.segment(form_id)}")
      end
    end

    # Goals a campaign is measured against.
    class Goals < Resource
      # Goals.
      def list
        exchange(:get, '/goals')
      end

      # Create a goal.
      def create(name:, rule:, window_days:, segment_id: UNSET)
        exchange(:post,
                 '/goals',
                 body: Wire.only('name' => name,
                                 'rule' => rule,
                                 'window_days' => window_days,
                                 'segment_id' => segment_id))
      end

      # Change a goal.
      def update(goal_id, name: UNSET, segment_id: UNSET, rule: UNSET, window_days: UNSET)
        exchange(:patch,
                 "/goals/#{Wire.segment(goal_id)}",
                 body: Wire.only('name' => name,
                                 'segment_id' => segment_id,
                                 'rule' => rule,
                                 'window_days' => window_days))
      end

      # Delete a goal.
      def delete(goal_id)
        exchange(:delete, "/goals/#{Wire.segment(goal_id)}")
      end
    end

    # Folders for campaigns, flows and components.
    class Folders < Resource
      # Folders of a kind.
      def list(kind: nil)
        exchange(:get, '/folders', query: { 'kind' => kind })
      end

      # Create a folder.
      def create(kind:, name:)
        exchange(:post, '/folders', body: Wire.only('kind' => kind, 'name' => name))
      end

      # Rename a folder.
      def rename(folder_id, name:)
        exchange(:patch, "/folders/#{Wire.segment(folder_id)}", body: Wire.only('name' => name))
      end

      # Delete a folder; its items stay.
      def delete(folder_id)
        exchange(:delete, "/folders/#{Wire.segment(folder_id)}")
      end

      # Move an item into a folder, or out.
      def move(kind:, item_id:, folder_id:)
        exchange(:post,
                 '/folders/move',
                 body: Wire.only('kind' => kind,
                                 'item_id' => item_id,
                                 'folder_id' => folder_id))
      end
    end

    # Newsletter campaigns.
    class Campaigns < Resource
      # List campaigns, newest first.
      def list(limit: nil, offset: nil)
        exchange(:get, '/campaigns', query: { 'limit' => limit, 'offset' => offset })
      end

      # Create a draft.
      def create(list_id:, subject:, from_label:, from_name:, segment_id: UNSET, template_id: UNSET,
                 reply_to: UNSET, link_tracking: UNSET, open_tracking: UNSET, send_timing: UNSET,
                 send_local_minute: UNSET, blocks: UNSET, markup: UNSET, html: UNSET, text: UNSET)
        exchange(:post,
                 '/campaigns',
                 body: Wire.only('list_id' => list_id,
                                 'subject' => subject,
                                 'from_label' => from_label,
                                 'from_name' => from_name,
                                 'segment_id' => segment_id,
                                 'template_id' => template_id,
                                 'reply_to' => reply_to,
                                 'link_tracking' => link_tracking,
                                 'open_tracking' => open_tracking,
                                 'send_timing' => send_timing,
                                 'send_local_minute' => send_local_minute,
                                 'blocks' => blocks,
                                 'markup' => markup,
                                 'html' => html,
                                 'text' => text))
      end

      # A campaign with its body.
      def get(campaign_id)
        exchange(:get, "/campaigns/#{Wire.segment(campaign_id)}")
      end

      # Edit a draft, naming the revision it edits.
      def update(campaign_id, revision:, list_id: UNSET, segment_id: UNSET, template_id: UNSET, subject: UNSET,
                 from_label: UNSET, from_name: UNSET, reply_to: UNSET, link_tracking: UNSET,
                 open_tracking: UNSET, send_timing: UNSET, send_local_minute: UNSET, blocks: UNSET,
                 markup: UNSET, html: UNSET, text: UNSET)
        exchange(:patch,
                 "/campaigns/#{Wire.segment(campaign_id)}",
                 body: Wire.only('revision' => revision,
                                 'list_id' => list_id,
                                 'segment_id' => segment_id,
                                 'template_id' => template_id,
                                 'subject' => subject,
                                 'from_label' => from_label,
                                 'from_name' => from_name,
                                 'reply_to' => reply_to,
                                 'link_tracking' => link_tracking,
                                 'open_tracking' => open_tracking,
                                 'send_timing' => send_timing,
                                 'send_local_minute' => send_local_minute,
                                 'blocks' => blocks,
                                 'markup' => markup,
                                 'html' => html,
                                 'text' => text))
      end

      # Copy a campaign into a new draft.
      def duplicate(campaign_id)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/duplicate")
      end

      # Send a draft to its checks.
      def submit(campaign_id, send_at: UNSET)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/submit", body: Wire.maybe('send_at' => send_at))
      end

      # Send a draft to its checks, to start at a set time.
      def schedule(campaign_id, send_at:)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/schedule", body: Wire.only('send_at' => send_at))
      end

      # Pause a scheduled or sending campaign.
      def pause(campaign_id)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/pause")
      end

      # Continue a campaign you paused.
      def resume(campaign_id)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/resume")
      end

      # Stop a campaign for good.
      def cancel(campaign_id)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/cancel")
      end

      # Where a campaign stands and how it did.
      def report(campaign_id)
        exchange(:get, "/campaigns/#{Wire.segment(campaign_id)}/report")
      end

      # Attach a goal to a campaign before it sends, or detach it.
      def attach_goal(campaign_id, goal_id:)
        exchange(:post, "/campaigns/#{Wire.segment(campaign_id)}/goal", body: Wire.only('goal_id' => goal_id))
      end
    end

    # Automated flows.
    class Flows < Resource
      # List flows.
      def list(list_id: nil)
        exchange(:get, '/flows', query: { 'list_id' => list_id })
      end

      # Create a flow, off.
      def create(list_id:, name:, trigger:, steps:, reentry: UNSET, reentry_days: UNSET, segment_id: UNSET,
                 audience: UNSET)
        exchange(:post,
                 '/flows',
                 body: Wire.only('list_id' => list_id,
                                 'name' => name,
                                 'trigger' => trigger,
                                 'steps' => steps,
                                 'reentry' => reentry,
                                 'reentry_days' => reentry_days,
                                 'segment_id' => segment_id,
                                 'audience' => audience))
      end

      # A flow with its steps and each email's sends.
      def get(flow_id)
        exchange(:get, "/flows/#{Wire.segment(flow_id)}")
      end

      # Edit a flow, naming the revision it edits.
      def update(flow_id, revision:, name: UNSET, trigger: UNSET, reentry: UNSET, reentry_days: UNSET,
                 segment_id: UNSET, audience: UNSET, steps: UNSET)
        exchange(:patch,
                 "/flows/#{Wire.segment(flow_id)}",
                 body: Wire.only('revision' => revision,
                                 'name' => name,
                                 'trigger' => trigger,
                                 'reentry' => reentry,
                                 'reentry_days' => reentry_days,
                                 'segment_id' => segment_id,
                                 'audience' => audience,
                                 'steps' => steps))
      end

      # Copy a flow, off.
      def duplicate(flow_id)
        exchange(:post, "/flows/#{Wire.segment(flow_id)}/duplicate")
      end

      # Turn a flow on.
      def turn_on(flow_id)
        exchange(:post, "/flows/#{Wire.segment(flow_id)}/turn-on")
      end

      # Turn a flow off.
      def turn_off(flow_id)
        exchange(:post, "/flows/#{Wire.segment(flow_id)}/turn-off")
      end

      # Pause a flow, keeping every run where it is.
      def pause(flow_id)
        exchange(:post, "/flows/#{Wire.segment(flow_id)}/pause")
      end

      # Resume a paused flow.
      def resume(flow_id)
        exchange(:post, "/flows/#{Wire.segment(flow_id)}/resume")
      end

      # End every run of a flow.
      def stop(flow_id)
        exchange(:post, "/flows/#{Wire.segment(flow_id)}/stop")
      end

      # Add contacts who already match.
      def backfill(flow_id, scope:, dry_run: UNSET)
        exchange(:post,
                 "/flows/#{Wire.segment(flow_id)}/backfill",
                 body: Wire.only('scope' => scope,
                                 'dry_run' => dry_run))
      end

      # Runs, each step's results and each split test's lanes.
      def report(flow_id)
        exchange(:get, "/flows/#{Wire.segment(flow_id)}/report")
      end
    end

    # Render, check and test an email before it goes out.
    class Newsletters < Resource
      # Render an email as one reader gets it.
      def render(campaign_id: UNSET, template_id: UNSET, blocks: UNSET, markup: UNSET, html: UNSET,
                 subject: UNSET, list_id: UNSET, contact: UNSET, sample: UNSET)
        exchange(:post,
                 '/newsletters/render',
                 body: Wire.only('campaign_id' => campaign_id,
                                 'template_id' => template_id,
                                 'blocks' => blocks,
                                 'markup' => markup,
                                 'html' => html,
                                 'subject' => subject,
                                 'list_id' => list_id,
                                 'contact' => contact,
                                 'sample' => sample))
      end

      # Run the pre-send checks.
      def check(campaign_id: UNSET, template_id: UNSET, blocks: UNSET, markup: UNSET, html: UNSET,
                subject: UNSET, list_id: UNSET, kind: UNSET)
        exchange(:post,
                 '/newsletters/check',
                 body: Wire.only('campaign_id' => campaign_id,
                                 'template_id' => template_id,
                                 'blocks' => blocks,
                                 'markup' => markup,
                                 'html' => html,
                                 'subject' => subject,
                                 'list_id' => list_id,
                                 'kind' => kind))
      end

      # Send a test copy of a campaign to the team.
      def test(campaign_id:, recipients:)
        exchange(:post,
                 '/newsletters/test',
                 body: Wire.only('campaign_id' => campaign_id,
                                 'recipients' => recipients))
      end
    end

    # Email themes.
    class Themes < Resource
      # List themes.
      def list
        exchange(:get, '/themes')
      end

      # Create a theme.
      def create(name:, style:)
        exchange(:post, '/themes', body: Wire.only('name' => name, 'style' => style))
      end

      # Change a theme and restyle the emails built with it.
      def update(theme_id, name: UNSET, style: UNSET)
        exchange(:patch, "/themes/#{Wire.segment(theme_id)}", body: Wire.only('name' => name, 'style' => style))
      end

      # Delete a theme.
      def delete(theme_id)
        exchange(:delete, "/themes/#{Wire.segment(theme_id)}")
      end

      # Make a theme the one new emails start with.
      def set_default(theme_id) # rubocop:disable Naming/AccessorMethodName
        exchange(:post, "/themes/#{Wire.segment(theme_id)}/default")
      end
    end

    # Reusable blocks for emails.
    class Components < Resource
      # List components.
      def list(folder_id: nil)
        exchange(:get, '/components', query: { 'folder_id' => folder_id })
      end

      # Create a component.
      def create(name:, blocks:)
        exchange(:post, '/components', body: Wire.only('name' => name, 'blocks' => blocks))
      end

      # A component and where it is used.
      def get(component_id)
        exchange(:get, "/components/#{Wire.segment(component_id)}")
      end

      # Change a component and its unedited copies.
      def update(component_id, revision:, name: UNSET, blocks: UNSET, confirm: UNSET)
        exchange(:patch,
                 "/components/#{Wire.segment(component_id)}",
                 body: Wire.only('revision' => revision,
                                 'name' => name,
                                 'blocks' => blocks,
                                 'confirm' => confirm))
      end

      # Delete a component.
      def delete(component_id)
        exchange(:delete, "/components/#{Wire.segment(component_id)}")
      end
    end

    # Email footers.
    class Footers < Resource
      # List footers.
      def list
        exchange(:get, '/footers')
      end

      # Create a footer.
      def create(name:, list_blocks:, all_blocks:, placement: UNSET)
        exchange(:post,
                 '/footers',
                 body: Wire.only('name' => name,
                                 'list_blocks' => list_blocks,
                                 'all_blocks' => all_blocks,
                                 'placement' => placement))
      end

      # Change a footer and the emails that use it.
      def update(footer_id, revision:, name: UNSET, placement: UNSET, list_blocks: UNSET, all_blocks: UNSET)
        exchange(:patch,
                 "/footers/#{Wire.segment(footer_id)}",
                 body: Wire.only('revision' => revision,
                                 'name' => name,
                                 'placement' => placement,
                                 'list_blocks' => list_blocks,
                                 'all_blocks' => all_blocks))
      end

      # Delete a footer.
      def delete(footer_id)
        exchange(:delete, "/footers/#{Wire.segment(footer_id)}")
      end

      # Make a footer the organization's default.
      def set_default(footer_id) # rubocop:disable Naming/AccessorMethodName
        exchange(:post, "/footers/#{Wire.segment(footer_id)}/default")
      end
    end

    # Images for emails.
    class Assets < Resource
      # Page the image library, newest first.
      def list(limit: nil, offset: nil)
        exchange(:get, '/assets', query: { 'limit' => limit, 'offset' => offset })
      end

      # Upload an image, prepared for email.
      def upload(name:, alt:, data:)
        exchange(:post, '/assets', body: Wire.only('name' => name, 'alt' => alt, 'data' => data))
      end

      # Change an image's name or alt text.
      def update(asset_id, name: UNSET, alt: UNSET)
        exchange(:patch, "/assets/#{Wire.segment(asset_id)}", body: Wire.only('name' => name, 'alt' => alt))
      end

      # Remove an image from the library.
      def delete(asset_id)
        exchange(:delete, "/assets/#{Wire.segment(asset_id)}")
      end
    end

    # The addresses a list can send from.
    class SendingAddresses < Resource
      # The addresses Prawnwire sends from.
      def list
        exchange(:get, '/sending-addresses')
      end
    end
  end
end
