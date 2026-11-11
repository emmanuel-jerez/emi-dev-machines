# Canvas Markdown

Canvases are Slack's document surface. They take their own Markdown dialect,
not mrkdwn and not Block Kit ("Block Kit is not supported in canvases"). Use a
canvas for content people will keep, scan, or edit later: runbooks, plans,
meeting notes, reports, and anything too long or structured for a message.
Sources: <https://docs.slack.dev/surfaces/canvases>,
<https://docs.slack.dev/reference/methods/canvases.edit>, and the canvas
rules a Slack connector publishes in its canvas tool descriptions.

## What canvases support

Headings `#` to `###`, paragraphs, bold, italic, strikethrough, inline code,
fenced code blocks, quotes, bulleted and numbered lists, checklists
(`- [ ]` and `- [x]`), dividers, tables, links, images, standard and custom
emoji shortcodes, callouts, column layouts, user and channel mentions, and
unfurls of canvases, files, messages, users, and websites.

## Slack-specific syntax

| Element | Canvas syntax | Notes |
|---|---|---|
| User | `![](@U0123ABCD)` | On its own line it renders as a profile card; inline it renders as a name. |
| Channel | `![](#C0123ABCD)` | Use the channel ID, never the name. |
| Date | `![](slack_date:2026-10-14)` | Write the date token alone; do not add a day name or date text after it. |
| Image | `![Alt text](https://example.com/chart.png)` | A public URL or a Slack file permalink. |
| Slack file | `![](https://example.slack.com/files/U.../F.../doc.pdf)` | Card on its own line, link inline. |
| Callout | `::: {.callout}` … `:::` | For warnings, prerequisites, and notices. |
| Columns | `::: {.layout}` wrapping up to three `::: {.column}` … `:::` blocks | No tables or callouts inside. |
| Link | `[label](https://example.com)` | Allowed schemes: `http`, `https`, `mailto`, `tel`, `ftp`, `slack`, and relative `/` paths. |
| Section link | `[label](https://<workspace>.slack.com/docs/<team>/<file>?focus_section_id=<id>)` | `#heading` fragment links are stripped. |

Never use message syntax such as `<@U…>` or `<#C…>` in a canvas.

The user and channel syntax is on docs.slack.dev. The date, callout, and
column syntax comes from a Slack connector's canvas tool description and is not
documented for the raw `canvases.*` API, so test it before relying on it there.

## Structure rules

These limits come from the canvas editor; content that breaks them fails with
`canvas_creation_failed` or `canvas_editing_failed`, or renders flattened.

- Headings go only at the top level, never inside lists, quotes in lists, or
  table cells. Use only `#`, `##`, and `###`.
- List items hold only inline-formatted text. No code blocks, headings, or
  quotes inside lists. Separate a list from a following code block, quote, or
  heading with a blank line.
- A nested list keeps its parent's type: bullets under bullets, numbers under
  numbers.
- Dividers go only at the top level.
- Quotes may hold paragraphs, headings, and code blocks. Keep lists out of
  quotes even where a connector's tool description allows them: Slack's own
  `canvases.edit` error example rejects a list inside a quote.
- Callouts cannot be nested and cannot hold tables.
- Tables hold at most 300 cells. Cells may hold inline formatting, links,
  mentions, checkboxes, and simple lists; use `<br>` for a line break inside a
  cell, and keep Markdown escapes such as `\|` exactly as written.
- Content is limited to 1 MiB per create call or per edit operation.
- The title is set separately from the content; do not repeat it as a heading
  at the top.

## Editing an existing canvas

Edits target sections by ID. Read the canvas first to get current section IDs;
they change after every edit, so never reuse an ID from an earlier edit. A
heading and the content under it are separate sections, so move or delete them
together. Replacing a heading replaces only the heading line.

## Layout advice

- Open with a short summary or a status line, then use `##` sections in the
  order a reader needs them.
- Turn action items into checklists, and put owners as user mentions on the
  same line.
- Use one callout for the single most important warning, not several.
- Use tables for comparisons and status grids; keep them narrow so they work on
  mobile.
- Link the canvas from a short message rather than pasting the canvas content
  into the channel.
