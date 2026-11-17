# Block Reference

Fields, limits, and quirks for each block, checked against
`https://docs.slack.dev/reference/block-kit/blocks/<name>-block.md` on
2026-10-14. Every block takes `type` and an optional `block_id` of up to 255
characters. Surfaces are listed as M (messages), Mo (modals), and H (Home tabs).

## Layout and text

**`section`** (M, Mo, H). The workhorse.

- `text`: plain_text or mrkdwn, 1 to 3,000 characters.
- `fields`: up to 10 text objects of up to 2,000 characters each, shown in two
  narrow columns. Use either `text` or `fields`, or both.
- `accessory`: one button, overflow, image, select, multi-select, checkboxes,
  radio buttons, date or time picker, or workflow button.
- `expand: true` shows the full text instead of a "see more" collapse.

**`header`** (M, Mo, H). `text` is plain_text only, up to 150 characters.
`level` 1 to 4 sets H1 to H4. Use it for titles and section breaks; it conveys
structure to screen readers. No end punctuation, and no emoji.

**`context`** (M, Mo, H). `elements`: up to 10 image elements and text objects,
shown small and gray. Use it for metadata: author, time, source, help link, LLM
disclaimer.

**`divider`** (M, Mo, H). A horizontal rule. Use it only between distinct
groups.

**`rich_text`** (M, Mo, H). Slack's preferred formatted-text block, and the
format the message composer produces. `elements` holds:

- `rich_text_section`: inline elements.
- `rich_text_list`: `style` `bullet` or `ordered`, `elements` of sections,
  optional `indent`, `offset`, and `border`. Nest by adding another list with
  a higher `indent`.
- `rich_text_preformatted`: a code block, with optional `language` for
  highlighting and `border`. Holds only text and link elements.
- `rich_text_quote`: a quote, with optional `border`.

Inline elements include `text` (with `style` booleans `bold`, `italic`,
`strike`, `code`, `underline`, `highlight`), `link` (`url`, `text`), `emoji`
(`name`), `user` (`user_id`), `channel` (`channel_id`), `usergroup`
(`usergroup_id`), `broadcast` (`range` `here`, `channel`, or `everyone`),
`date` (`timestamp`, `format`, `fallback`), `color` (a hex `value` shown as a
swatch), and `citation` for AI answers. No escaping is needed, which makes it
the safe choice for user-supplied text.

**`markdown`** (M only). `text` is standard Markdown. All `markdown` blocks in
one payload share 12,000 characters. The `block_id` is dropped, and Slack may
split one block into several. Headings all render at the same size, and images
become links. Best for LLM output that is already Markdown.

**`container`** (M, H). Groups up to 10 `child_blocks` (actions, context,
divider, file, header, image, input, rich_text, section, table, video) under a
`title` (plain_text, 150) or `rich_text_title`, with an optional `subtitle`.
`width` is `narrow`, `standard` (default), `wide`, or `full`.
`is_collapsible` with `default_collapsed` hides secondary detail. The docs do
not say whether child blocks count toward the surface's block limit.

## Media

**`image`** (M, Mo, H). `alt_text` (required, up to 2,000, no markup), plus
either `image_url` (public, up to 3,000) or `slack_file`. Optional `title`
(plain_text). PNG, JPG, JPEG, or GIF.

**`video`** (M, Mo, H). Requires `alt_text`, `title` (under 200), `thumbnail_url`,
and `video_url`. The video URL must be HTTPS, embeddable in an iframe, and in
the app's unfurl domains; posting needs the `links.embed:write` scope. Only
apps can post it.

**`file`** (M). Appears only on retrieved messages with remote files. You
cannot post it.

## Entities and collections

**`card`** (M, Mo, H). One bounded entity. Needs at least one of `hero_image`,
`title`, `actions`, or `body`.

- `title` and `subtitle`: up to 150 characters; `body` and `subtext`: up to
  200. Each is plain_text or mrkdwn.
- `hero_image` and `icon`: image elements. `slack_icon` is an alternative to
  `icon`, not an addition.
- `actions`: up to 3 buttons. `danger` buttons sit left; `primary` sits
  furthest right.

**`carousel`** (M, H). `elements`: 1 to 10 `card` blocks the reader scrolls
through sideways.

## Data

**`table`** (M, H). `rows`: up to 100 rows of up to 20 cells. Cells are
`raw_text` (`{"type": "raw_text", "text": "..."}`), `raw_number`, or
`rich_text` (for links, mentions, and styled text). `column_settings` (up to
20) sets `align` (`left`, `center`, `right`) and `is_wrapped`; `null` skips a
column. Cells hold at most 10,000 characters per table and per message. Earlier
docs allowed only one table per message and attached it to the bottom of the
message; the current page no longer says so, so test before relying on two.

**`data_table`** (M, H). An interactive table that pages and sorts.

- `caption` is required. `rows`: a header row plus 1 to 200 rows, 1 to 20
  columns, every row the same length. The header row cannot use `rich_text`.
- Cells: `raw_text`, `raw_number` (`value` plus optional display `text`),
  `rich_text`, or `action_cell` (a `button` in `element` plus a `fallback`
  cell for clients without action cells).
- `page_size` 1 to 100, default 5. `row_header_column_index` names the column
  that identifies each row for screen readers.
- A column sorts numerically only if every cell is `raw_number`.
- 20,000 characters per table and per message, counting button text. Buttons
  are disabled in shared or copied messages.

**`data_visualization`** (M, H). At most 2 per message. `title` up to 50
characters. `chart.type` is `pie` (1 to 12 `segments`, values above 0), or
`bar`, `area`, or `line` (1 to 12 `series` of 1 to 20 points, with
`axis_config.categories` matching the point labels). Labels are limited to 20
characters and axis labels to 50. Always state the takeaway in text too.

## Input and actions

**`actions`** (M, Mo, H). `elements`: up to 25 buttons, selects, overflow
menus, date and time pickers, checkboxes, radio buttons, or workflow buttons.

**`input`** (M, Mo, H). Wraps one input element with a `label` (plain_text, up
to 2,000) and optional `hint`, `optional`, and `dispatch_action`. A modal with
any input block needs `submit`. Values arrive on `view_submission`, unless
`dispatch_action` is true. `dispatch_action` with `file_input` is an error.
Most input elements work only in modals; see [elements.md](elements.md).

**`context_actions`** (M). Up to 5 `feedback_buttons` or `icon_button`
elements. Put it at the end of an AI reply to collect feedback.

**`alert`** (Mo only). `text` up to 200 characters, plain_text or mrkdwn.
`level`: `default`, `info`, `warning`, `error`, or `success`. Use it for a
notice about the whole modal, such as a validation problem or a warning before
submitting.

## Agent progress

**`plan`** (M). `title` (plain text) and up to 50 `tasks`, each a task card
object without `type` and with a unique `task_id`.

**`task_card`** (M). `task_id`, `title`, and `status` are required. `status` is
`in_progress`, `complete`, or `error`. The docs' own code samples also use
`pending`, so check current docs (`find-docs`, then the live page). Optional `details` and `output` (each one
`rich_text` block), `sources` (`{"type": "url", "url": ..., "text": ...}`
elements), `icon`, and `hide_title`.

When streaming, send steps as `task_update` or `plan_update` chunks (up to 256
characters) and put the final blocks in `chat.stopStream`.
