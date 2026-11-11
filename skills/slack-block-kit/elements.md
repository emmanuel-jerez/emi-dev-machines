# Elements, Composition Objects, and Interactivity

Checked on 2026-10-14 against the element and composition-object pages linked
from <https://docs.slack.dev/reference/block-kit.md>. Page names often differ
from type names, so follow the index links rather than building URLs. Each
element page's front matter lists the blocks (`works_with_blocks`) and surfaces
(`available_in_surfaces`) it supports.

## Shared rules

- `action_id`: up to 255 characters, unique within its block. Required on
  `rich_text_input` and `workflow_button`; otherwise Slack generates one, but
  handlers need a stable, descriptive one.
- `placeholder`: plain_text, up to 150 characters.
- `focus_on_load`: only one element per view may set it.
- `initial_option` and `initial_options` must exactly match an entry in
  `options`, or nothing is preselected.

## Buttons and menus

**`button`** (section accessory, actions, card, data_table action cell; all
surfaces)

- `text`: plain_text, up to 75 characters; text past about 30 characters may
  be cut off, for screen readers too.
- `value` up to 2,000; `url` up to 3,000. A link button still sends a payload
  that must be acknowledged.
- `style`: `primary` or `danger`, or omit it. One `primary` per message or
  view; `danger` only for destructive actions, always with `confirm`.
- `confirm`, `accessibility_label` (up to 75).
- `agent_prompt`: for people with Slack's AI assistant, a click opens the
  assistant with that prompt and sends no payload; others get a normal payload.

**`overflow`** (section, actions; all surfaces). Up to 5 options. An option
may carry a `url`. Use it for rare or secondary actions.

**Select menus** (section, actions, input; all surfaces): `static_select`,
`external_select`, `users_select`, `conversations_select`, and
`channels_select`, plus `multi_` versions with `max_selected_items`.

- Static menus take up to 100 `options` or 100 `option_groups`, not both.
- `external_select` loads options from the app's Options Load URL and starts
  searching after `min_query_length` characters (default 3).
- `conversations_select` takes a `filter` of `include` (`im`, `mpim`,
  `private`, `public`), `exclude_external_shared_channels`, and
  `exclude_bot_users`. `default_to_current_conversation` preselects the current
  conversation; in the single select, `initial_conversation` wins, and in the
  multi-select the default wins.
- `response_url_enabled` works only for menus in input blocks in modals.

**`checkboxes` and `radio_buttons`** (section, actions, input; all surfaces).
Up to 10 options. These are the only menus whose option `text` and
`description` accept mrkdwn.

**`workflow_button`** (section, actions; messages only). Starts a workflow
through a link trigger. `text` (up to 75), `workflow.trigger.url`, and
`action_id` are required. Customizable input values are visible to the client,
so they must not carry secrets.

**`feedback_buttons`** (context_actions; messages only). `positive_button` and
`negative_button`, each with plain_text `text` (up to 75) and `value`.

**`icon_button`** (context_actions; messages only). `icon` is currently only
`trash`. Takes `text`, `value`, `confirm`, and `accessibility_label`.

## Inputs

| Element | Blocks | Surfaces | Key fields |
|---|---|---|---|
| `plain_text_input` | input | All | `multiline`, `min_length` and `max_length` up to 3,000, `initial_value`, `dispatch_action_config` |
| `email_text_input`, `url_text_input` | input | Modals | `initial_value` |
| `number_input` | input | Modals | `is_decimal_allowed` is required; `min_value`, `max_value`, and `initial_value` are strings |
| `rich_text_input` | input | Modals, Home | `action_id` is required; `initial_value` is a `rich_text` block |
| `file_input` | input | Modals | `filetypes`, `max_files` 1 to 10; needs `files:read`; 100 MB per file |
| `datepicker` | section, actions, input | All | `initial_date` as `YYYY-MM-DD` |
| `timepicker` | section, actions, input | All | `initial_time` as `HH:mm`, optional IANA `timezone` |
| `datetimepicker` | actions, input | Messages, modals | `initial_date_time` as a Unix timestamp in seconds |

`dispatch_action_config.trigger_actions_on` takes `on_enter_pressed` or
`on_character_entered`.

Input blocks render in messages, but the full form experience lives in modals.
To collect input from a message, add a button that opens a modal.

## Non-interactive elements

**`image`** element (section accessory, context, card). `alt_text` is
required, plus `image_url` or `slack_file`, never both.

## Composition objects

**Text object.** `type` is `plain_text` or `mrkdwn`; `text` holds 1 to 3,000
characters, often less inside a block. `emoji` works only on plain_text;
`verbatim` works only on mrkdwn and, when true, stops automatic linking of URLs
and names.

**Confirmation dialog** (`confirm`). `title` (up to 100), `text` (up to 300),
`confirm` (up to 30), and `deny` (up to 30), all plain_text and all required.
`style` is `primary` (the default) or `danger`. Elements that accept it:
button, overflow, selects, multi-selects, checkboxes, radio buttons, date and
time pickers, and icon button.

**Option.** `text` (up to 75) and `value` (up to 150) are required.
`description` is up to 75. `url` works only in overflow menus.

**Option group.** `label` (plain_text, up to 75) and up to 100 `options`, for
select menus only.

**Slack file.** `{"url": ...}` or `{"id": ...}`, never both. PNG, JPG, JPEG, or
GIF the posting user can access.

**Slack icon.** `{"type": "icon", "name": ...}` from a fixed list, for the card
block only.

## Interactivity rules

- Interactive elements need Interactivity turned on with a Request URL, or
  Socket Mode. External selects also need an Options Load URL.
- Acknowledge every payload with HTTP 200 within 3 seconds, including link
  buttons and overflow links, or the user sees an error.
- A `trigger_id` works once and expires after 3 seconds; open the modal
  first, then do slow work.
- `response_url` accepts up to 5 responses within 30 minutes.
- Elements inside an input block send `block_actions` only when the block sets
  `dispatch_action: true`; otherwise their values arrive with
  `view_submission`.
- Modal validation errors are keyed by `block_id`, so give input blocks stable
  IDs.
- Without interactivity, elements still render, but clicking them shows an
  error. Display-only layouts need no interactivity.
