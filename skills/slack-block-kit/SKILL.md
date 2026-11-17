---
name: slack-block-kit
description: Use when building, editing, or reviewing Slack Block Kit JSON or the Slack app code that sends it, including bot and webhook messages, modals, App Home tabs, link unfurls, and agent replies with plans, task cards, or feedback buttons. Covers which blocks and elements work on which surface, size limits, plain_text versus mrkdwn fields, layouts that read clearly on desktop and mobile, and validation with blocks.validate. For plain message text sent through a Slack connector, use slack-formatting.
---

# Slack Block Kit

Block Kit is Slack's JSON layout system for app surfaces. Many blocks and
elements work only on certain surfaces or inside certain blocks, and some fields
take only plain text. A layout that ignores this fails with `invalid_blocks`,
or worse, posts but renders without the part that mattered.

Verified against docs.slack.dev on 2026-10-14. Block Kit grows quickly: alert,
card, carousel, container, data_table, and data_visualization all arrived in
2026. Before using a block or field this skill does not cover, or when a detail
matters, look it up with the `find-docs` skill first; if Context7 cannot
answer, read its live page. Append `.md` to any docs.slack.dev URL for a
Markdown copy:

- Start from the index of every block, element, and composition object,
  <https://docs.slack.dev/reference/block-kit.md>, and follow its link to the
  component's page. Page names often differ from type names: `overflow` is
  `overflow-menu-element.md`, `radio_buttons` is
  `radio-button-group-element.md`, and all multi-selects share
  `multi-select-menu-element.md`.
- Block pages follow
  `https://docs.slack.dev/reference/block-kit/blocks/<name>-block.md`, with
  hyphens for underscores, such as `context-actions-block.md`.

Each page's front matter lists `available_in_surfaces`, which is the
authoritative surface list.

## Before you build

**Decide whether Block Kit is needed.** Use it for buttons, menus, inputs,
field grids, images, data tables, charts, cards, modals, Home tabs, and agent
progress. A message that only needs readable text is better as Markdown or
mrkdwn; see the `slack-formatting` skill. Don't add blocks for their own sake.

**Check that the sender accepts blocks.** These take Block Kit:

- `chat.postMessage`, `chat.postEphemeral`, `chat.update`, and
  `chat.scheduleMessage`, with a bot or user token
- incoming webhooks, and replies to slash commands and interactions through
  `response_url`
- `views.open`, `views.push`, and `views.update` for modals, and
  `views.publish` for Home tabs
- `chat.unfurl` for link previews
- `chat.startStream`, `chat.appendStream`, and `chat.stopStream` for streamed
  agent replies

A connector message tool that takes a Markdown string cannot post Block Kit,
and canvases do not support it. Get any token through the `bws-env` skill;
never put a token in a command line, a file, or chat. Posting to a real
workspace is an external write, so confirm with the user first.

## 1. Pick the surface

| Surface | Payload | Limits |
|---|---|---|
| Message | `{"text": "<fallback>", "blocks": [...]}` | 50 blocks. Screen readers and mobile push notifications use only `text`, never the blocks, so `text` must carry everything a reader needs in plain sentences: the point first, then the key facts and the action. Under 4,000 characters. `markdown_text` cannot be combined with `blocks` or `text`. |
| Modal | `{"type": "modal", "title": ..., "submit": ..., "close": ..., "blocks": [...]}` | 100 blocks. `title`, `submit`, and `close` are plain_text of up to 24 characters. `submit` is required when the view has an input block. Up to 3 views can be stacked. A `trigger_id` expires after 3 seconds. |
| Home tab | `{"type": "home", "blocks": [...]}` via `views.publish`, per user | 100 blocks |
| Unfurl | Blocks per URL in `chat.unfurl` | Rejects `rich_text`. |
| Streamed agent reply | `blocks` chunks in `chat.appendStream` and `chat.stopStream` | At most 50 blocks per chunk; extra blocks are dropped with only a warning. Send the final layout in `chat.stopStream`. |

Legacy secondary `attachments` are deprecated in practice: they collapse, read
as secondary content, and may lose features. Use blocks. The colored side bar is
the one attachment feature with no block equivalent; state severity in words
instead.

## 2. Check that each block works on that surface

| Block | Messages | Modals | Home | Holds |
|---|:-:|:-:|:-:|---|
| `section` | yes | yes | yes | `text` up to 3,000 characters, or up to 10 `fields` of 2,000; one `accessory` |
| `header` | yes | yes | yes | plain_text up to 150; `level` 1 to 4 |
| `context` | yes | yes | yes | Up to 10 images and text objects |
| `actions` | yes | yes | yes | Up to 25 interactive elements |
| `divider`, `image`, `rich_text`, `input` | yes | yes | yes | Most input elements are modal-only; see section 3 |
| `video` | yes | yes | yes | Apps only; the URL must be in the app's unfurl domains |
| `card` | yes | yes | yes | Title, body, image, and up to 3 buttons |
| `markdown` | yes | no | no | Standard Markdown; 12,000 characters across the payload |
| `context_actions` | yes | no | no | Up to 5 `feedback_buttons` or `icon_button` |
| `plan`, `task_card` | yes | no | no | Agent progress; up to 50 tasks in a plan |
| `table` | yes | no | yes | 100 rows by 20 cells; 10,000 characters per table and per message |
| `data_table` | yes | no | yes | Up to 200 rows plus a header, 20 columns, paging, sorting, row buttons; 20,000 characters |
| `data_visualization` | yes | no | yes | Pie, bar, area, or line chart; at most 2 per message |
| `carousel` | yes | no | yes | 1 to 10 cards |
| `container` | yes | no | yes | Up to 10 child blocks, optionally collapsible |
| `alert` | no | yes | no | 200 characters; level default, info, warning, error, or success |
| `file` | read only | no | no | Appears on retrieved messages; cannot be posted |

[blocks.md](blocks.md) has each block's fields, limits, and quirks.

When a block is unavailable, fall back. In a modal, use `section` fields
instead of a table. In a message, state alert severity in a `header` or the
first `section` line. For a chart, state the key number in text beside it.
Older Slack docs allowed only one `table` per message; put each table in its
own message unless a live test shows otherwise.

## 3. Check that each element fits its block and surface

| Element | Blocks | Surfaces |
|---|---|---|
| `button` | `section` accessory, `actions`, `card`, `data_table` action cells | All |
| `overflow` (up to 5 options) | `section`, `actions` | All |
| `checkboxes`, `radio_buttons` (up to 10 options), selects, multi-selects, `datepicker`, `timepicker` | `section`, `actions`, `input` | All |
| `datetimepicker` | `actions`, `input` | Messages, modals |
| `plain_text_input` | `input` | All |
| `email_text_input`, `url_text_input`, `number_input`, `file_input` | `input` | Modals only |
| `rich_text_input` | `input` | Modals, Home tabs |
| `workflow_button` | `section`, `actions` | Messages only |
| `feedback_buttons`, `icon_button` | `context_actions` only | Messages only |
| `image` element | `section` accessory, `context` | All |

[elements.md](elements.md) has element fields, limits, composition objects,
and interactivity rules.

## 4. Use the right text type

- **plain_text only:** `header` text, button text, input `label` and `hint`,
  every `placeholder`, option text in selects and overflow menus, option group
  labels, all confirm-dialog fields, modal `title`, `submit`, and `close`, and
  image and video titles. Markup shows literally; emoji shortcodes render when
  `emoji` is true.
- **mrkdwn allowed:** `section` text and fields, `context` elements, the text
  and description of checkbox and radio options, `card` title, subtitle, body,
  and subtext, `container` subtitle, and `alert` text. Use Slack
  mrkdwn here (`*bold*`, `<url|label>`), not standard Markdown; see the
  `slack-formatting` skill's mrkdwn reference.
- **Standard Markdown:** only the `markdown` block. Use it for LLM output or
  long text that is already Markdown, not for anything you will update later,
  because its `block_id` is dropped.
- **Formatted text built in code:** the `rich_text` block, Slack's preferred
  format. It supports lists, quotes, code, mentions, dates, underline, and
  color swatches without escaping problems.

There is no `"type": "text"` text object; text objects are `plain_text` or
`mrkdwn`. `markdown` is a block type, not a text type.

## 5. Lay it out for clarity

- **Reading order:** `header` for the title, then content `section`s, then
  `actions`, then a `context` footer. The header and the start of the
  fallback `text` both state the point: "Deploy failed on prod-3", not
  "Notification".
- **Shape follows content:** `fields` for up to 10 key-value pairs, `table` for
  rows to compare, `data_table` when readers page, sort, or act on rows, a
  `data_visualization` chart for trends with the key number also in text, a
  `card` for one entity, and a `carousel` for peer items to choose among.
- **Metadata goes in `context`:** author, time, source, and help links,
  separated with " · ".
- **Dividers** separate only distinct groups, never every block.
- **Buttons:**
  - Show at most three. Move rare actions to an `overflow` menu.
  - Make at most one button `primary` in the whole message or view.
  - Use `danger` only for a destructive main action, and give it a `confirm`
    dialog.
  - Label buttons with a specific verb in Title Case ("Approve Request"). Text
    beyond about 30 characters may be cut off.
  - Inside a modal, Submit is already the primary action.
- **Long text:** section text can collapse behind "see more"; set
  `expand: true` on a section whose full text must show.
- **Close the loop:** when an interaction finishes, update the message and
  replace its `actions` with a `context` line recording the outcome, such as
  "Approved by <@U…> · 10:42". Give updated messages new `block_id`s, and keep
  `action_id`s stable. In `views.update`, keep both IDs, or the user's input is
  lost.
- **Accessibility:**
  - Give images specific `alt_text`.
  - Never rely on color alone; a button's text must say what it does.
  - Keep emoji out of buttons, labels, and headers.
  - Set `accessibility_label` on buttons whose text is vague out of context.
  - Use `header` blocks for structure, and give a `data_table` a `caption`.
  - Avoid "see above"; layouts reflow on mobile and screen readers read them
    in order.
- **Modals and Home tabs:** split a modal into steps beyond about six inputs,
  label every input, say what Submit does, and never ask for passwords. Put the
  most important Home tab content at the top.

## 6. Build, validate, and preview

1. Write a numbered block outline for the chosen surface before any JSON, and
   check each block and element against sections 2 and 3.
2. Start from a template in [patterns.md](patterns.md) when one fits. Build each
   block from current docs: `find-docs` first, then its live page if Context7
   cannot answer.
3. Use descriptive `action_id`s such as `approve_request`, and unique
   `block_id`s on blocks your handlers need.
4. Validate with Slack's public `blocks.validate` method. It needs no token or
   scopes:

   ```sh
   curl -s https://slack.com/api/blocks.validate --data-urlencode 'blocks=[...]'
   curl -s https://slack.com/api/blocks.validate --data-urlencode 'view={"type":"modal",...}'
   ```

   Send `blocks` for a message's blocks array and `view` for a modal or Home
   tab. The `message` argument rejects a top-level `text`, so validate a
   message's `blocks` instead. Each error's `pointer` locates the bad node,
   such as `/blocks/0/type`.

   In tests on 2026-10-14, validation caught the 50-block message limit,
   mrkdwn in plain_text-only fields, an over-long modal title, and `markdown`
   or `context_actions` blocks in a view. It passed a `table` in a modal, an
   `alert` in a message, a modal-only input in a Home tab, two tables in one
   message, and a modal with an input block but no `submit`. A pass is
   therefore not proof of surface fit; check sections 2 and 3 yourself.
5. Preview it in Block Kit Builder at <https://app.slack.com/block-kit-builder>,
   pasting `{"blocks": [...]}` or the full view. Check the narrow mobile layout
   and dark mode.
6. Interactive elements need the app's Interactivity Request URL or Socket
   Mode, and every click needs an HTTP 200 within 3 seconds, including link
   buttons. Without that, clicks show an error to the user.
