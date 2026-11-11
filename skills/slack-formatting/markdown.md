# Standard Markdown In Slack

Slack accepts standard Markdown in three places, and it converts the Markdown
into Slack's own blocks before rendering. Sources:
<https://docs.slack.dev/reference/block-kit/blocks/markdown-block> and
<https://docs.slack.dev/reference/methods/chat.postMessage>.

## Where it applies

| Path | Surfaces | Limits and rules |
|---|---|---|
| A Slack connector's send, schedule, and draft message tools | Messages | Follow the tool's own description. One connector caps each text element at 5,000 characters and cannot post to Slack Connect channels. |
| The `markdown` block | Messages only | 12,000 characters across all `markdown` blocks in one payload. Its `block_id` is dropped, and one block may become several after conversion. |
| The `markdown_text` argument of `chat.postMessage`, `chat.update`, `chat.postEphemeral`, `chat.scheduleMessage`, and the `chat.*Stream` methods | Messages only | 12,000 characters. Cannot be combined with `text` or `blocks`; Slack returns `markdown_text_conflict`. |

Modals, Home tabs, unfurls, and canvases do not accept it. Canvases have their
own dialect; see [canvas.md](canvas.md).

## What renders

| Feature | Syntax | Result in Slack |
|---|---|---|
| Bold | `**bold**` or `__bold__` | Bold |
| Italic | `_italic_` or `*italic*` | Italic |
| Bold italic | `***both***` | Bold italic |
| Strikethrough | `~~struck~~` | Strikethrough |
| Link | `[label](https://example.com)` | Linked label |
| Bulleted list | `- item` | Bulleted list |
| Numbered list | `1. item` | Numbered list |
| Task list | `- [ ] open` and `- [x] done` | Checkbox list (display only) |
| Heading | `#` to `######` | A heading, but every level renders at the same size |
| Inline code | `` `code` `` | Inline code |
| Code block | Fenced with three backticks and an optional language | Code block, highlighted when a language is given |
| Quote | `> quoted` | Block quote |
| Divider | `---` on its own line | Horizontal rule |
| Table | Pipe table with a `---` separator row | Formatted table |
| Image | `![alt](https://example.com/a.png)` | A text link only; no inline image |

Backslash escapes work for `` \ ` * _ { } [ ] ( ) # + - . ! ``. In a table cell,
escape a literal pipe as `\|` and leave the structural pipes alone.

## What does not carry over

- Slack's mrkdwn forms mean something else here: `*text*` is italic, not bold.
  Write strikethrough as `~~text~~`, the documented form. Never mix the two
  dialects in one message.
- Heading levels give no visual hierarchy, so use one level and few headings.
- Images do not embed. Post an image through a file upload, an image block, or
  a canvas.
- The docs list no mention, channel, or date syntax for standard Markdown, and
  no nested-list support. When a mention must notify someone, use
  `<@USER_ID>`, then confirm it rendered as a mention by reading the sent
  message back. When rendering is uncertain, prefer a
  `rich_text` block or mrkdwn, where mention and date syntax is documented.

## Layout advice for Markdown messages

- Tables render on mobile but get cramped. Keep them to about four short
  columns, and put long values in a list instead.
- Use `**bold**` labels at the start of lines (`**Status:** shipped`) for
  scannable key-value data instead of a table when there are only a few rows.
- A heading followed by one short list reads better than several headings.
  Prefer bold lead-ins inside a short message.
- Keep the first line meaningful on its own. Notifications and channel
  previews show only the start of the text.
- Do not stream tables or long lists piece by piece; they look broken until
  complete. Send them in one update.
