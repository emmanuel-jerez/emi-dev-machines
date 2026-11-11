# mrkdwn Reference

`mrkdwn` is Slack's own markup. It looks like Markdown but follows different
rules, so standard Markdown habits break it. Source:
<https://docs.slack.dev/messaging/formatting-message-text>.

## Where mrkdwn applies

- The top-level `text` of `chat.postMessage`, `chat.update`,
  `chat.postEphemeral`, `chat.scheduleMessage`, incoming webhooks, and slash
  command or interaction responses, unless the call sets `mrkdwn: false`.
- Block Kit text objects with `"type": "mrkdwn"`: section `text` and `fields`,
  context block text, the option `text` and `description` of checkboxes and
  radio buttons, card title, subtitle, body, and subtext, the container
  subtitle, and the alert block in modals.
- Legacy attachment fields named in `mrkdwn_in`.

It does not apply to `plain_text` objects, the `markdown` block, the
`markdown_text` argument, canvases, or a Slack connector's message tools that
take standard Markdown.

## Syntax

| Effect | mrkdwn | Notes |
|---|---|---|
| Bold | `*bold*` | One asterisk. `**bold**` shows literal asterisks. |
| Italic | `_italic_` | |
| Strikethrough | `~struck~` | One tilde. |
| Inline code | `` `code` `` | Nothing inside is formatted, so it also protects literal text. |
| Code block | ` ```code``` ` | Fences may sit on the same line as the code. No language highlighting. |
| Quote | `>quoted line` | Starts each quoted line. |
| Line break | `\n` | A real newline in the JSON string. |
| Link | `<https://example.com\|label>` | Bare URLs link automatically. URLs with spaces break. |
| Email link | `<mailto:a@example.com\|label>` | |
| User mention | `<@U0123ABCD>` | Notifies only users already in the conversation. |
| Channel link | `<#C0123ABCD>` | Shows "private channel" to viewers without access. |
| User group | `<!subteam^S0123ABCD>` | Notifies every member of the group. |
| Special mention | `<!here>`, `<!channel>`, `<!everyone>` | Avoid unless the whole audience must act now. |
| Date | `<!date^1392734382^{date_short_pretty} at {time}\|Feb 18, 2014 6:39 AM PST>` | Renders in each reader's device time zone. |
| Emoji | `:white_check_mark:` | Unicode emoji are stored as shortcodes. |

Not available in mrkdwn: headings, tables, `[label](url)` links, underline,
nested lists, real list syntax, and syntax highlighting. Fake a list with a
`•` or `-` and a newline per item. For anything richer, use a `rich_text`
block, a `markdown` block, or Block Kit layout blocks (see the
`slack-block-kit` skill).

## Escaping

Slack treats `&`, `<`, and `>` as control characters. Replace them with
`&amp;`, `&lt;`, and `&gt;` when they are literal text, and escape only those
three characters, never the whole string. Escape untrusted text before
inserting it, or it can create links and mentions, including `<!everyone>`.

Formatting characters (`*`, `_`, `~`, `` ` ``) have no escape sequence. Put
literal snippets such as file names, globs, and identifiers in inline code.
Alternatively, place a zero-width space or other separator so they do not form
a pair.

## Date tokens

`<!date^UNIX_SECONDS^TOKEN_STRING^OPTIONAL_URL|FALLBACK>`

| Token | Renders as |
|---|---|
| `{date_num}` | `2014-02-18` |
| `{date}` | `February 18th, 2014` |
| `{date_short}` | `Feb 18, 2014` |
| `{date_long}` | `Tuesday, February 18th, 2014` |
| `{date_pretty}`, `{date_short_pretty}`, `{date_long_pretty}` | As above, but "yesterday", "today", or "tomorrow" when they apply |
| `{time}` | `6:39 AM`, or `06:39` for 24-hour clients |
| `{time_secs}` | `6:39:42 AM` |
| `{ago}` | `3 minutes ago` |

The year is dropped when the date is less than six months away. The fallback is
required; include a time zone in it, because older clients show it as is.

## Parsing controls

- Use IDs for mentions and channels. Name-based parsing of user mentions is
  deprecated, and names change.
- `link_names: 1` on the top-level `text` turns `@group` and `#channel` names
  into links. Leave it off for text that includes untrusted input.
- `verbatim: true` on a mrkdwn text object stops automatic linking of bare
  URLs and names; explicit `<...>` syntax still works.
- `mrkdwn: false` on the message, or a `plain_text` object in a block, turns
  formatting off.

## Example

The status update from the skill's patterns, as a top-level `text` in mrkdwn.
The date token shows each reader the launch time in their own time zone; it
sits outside the bold markers so both render.

```text
*Checkout redesign is on track* for launch <!date^1792504800^{date_short_pretty} at {time}|Oct 20, 10:00 AM ET> :large_green_circle:
• *Done:* payment form, address autocomplete
• *Next:* QA pass Thu Oct 15, then launch
• *Risk:* Apple Pay review is still pending
Plan and owners are in the <https://example.slack.com/docs/T0/F0|launch canvas>.
```

## Gotchas

- Formatting markers need a word boundary: `*bold*text` may not render; add a
  space or punctuation after the closing marker.
- Markers do not span a line break. Bold each line separately.
- Messages retrieved from the API come back as mrkdwn, with links as
  `<url|url>` and emoji as shortcodes. Convert them before showing them
  anywhere else.
- Keep the top-level `text` under 4,000 characters. Slack truncates past 40,000,
  and `chat.update` rejects `text` over 4,000.
