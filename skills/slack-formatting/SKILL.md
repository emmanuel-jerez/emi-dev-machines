---
name: slack-formatting
description: Use when writing, drafting, scheduling, or reviewing text that people will read in Slack, such as a message, reply, DM, announcement, status update, digest, or canvas, whether it goes through a Slack connector's tools, the Web API, a webhook, or app code. Picks the syntax the destination accepts (standard Markdown, Slack mrkdwn, canvas Markdown, or plain text) and lays the content out so it scans fast on desktop and mobile. For Block Kit JSON, buttons, modals, or Home tabs, use slack-block-kit.
---

# Slack Formatting

- **Destination:** Slack has four text dialects, and each works only in certain places. Text in the wrong dialect shows up as literal asterisks, brackets, or broken links. Pick the dialect from the destination first, then lay the content out for a reader who is skimming a notification or a phone screen. (Principle: know)

- **Live documentation:** Verified against docs.slack.dev on 2026-10-14. Slack changes formatting features often: when a detail matters and this skill seems out of date, read the live page on docs.slack.dev, following the `find-docs` skill's "Source order" (append `.md` to any docs.slack.dev URL for a Markdown copy). (Principle: know)

## 1. Identify the destination

| Destination | Dialect | Details |
|---|---|---|
| A Slack connector's send, schedule, or draft message tool | Standard Markdown (`**bold**`, `[label](url)`) | [markdown.md](markdown.md) |
| A Slack connector's canvas tools, or the `canvases.*` API | Canvas Markdown (`![](@U…)` mentions, callouts, columns) | [canvas.md](canvas.md) |
| `text` in `chat.postMessage` and related methods, incoming webhooks, slash-command and interaction responses, and `mrkdwn` text objects in blocks | Slack mrkdwn (`*bold*`, `<url\|label>`) | [mrkdwn.md](mrkdwn.md) |
| The `markdown` block, or the `markdown_text` argument | Standard Markdown, messages only | [markdown.md](markdown.md) |
| Headers, buttons, labels, placeholders, menu options, modal titles, and other `plain_text` fields | Plain text; only emoji shortcodes render | `slack-block-kit` skill |
| Buttons, menus, field grids, tables, cards, or charts in an app message, a modal, or a Home tab | Block Kit JSON | `slack-block-kit` skill |

- **Tool syntax:** A tool's own description wins. When a connector tool states its format or limits, follow it over this skill, except where a reference file records a documented failure, such as lists inside canvas quotes. (Principle: know)
- **Connector syntax:** A connector message tool that takes a Markdown string cannot post Block Kit JSON, buttons, or modals. Those need a Slack app or a bot token (see `slack-block-kit`). (Principle: know)
- **Returned text:** Text read back from Slack, through a connector or the API, arrives as mrkdwn with `<url|label>` links and `:shortcode:` emoji. Convert it before quoting it into a Markdown message or a canvas. (Principle: know)

## 2. Use the right syntax

| Effect | Standard Markdown (connector, `markdown` block) | mrkdwn | Canvas Markdown |
|---|---|---|---|
| Bold | `**text**` | `*text*` | `**text**` |
| Italic | `_text_` | `_text_` | `_text_` |
| Strikethrough | `~~text~~` | `~text~` | `~~text~~` |
| Link | `[label](https://…)` | `<https://…\|label>` | `[label](https://…)` |
| User | `<@U…>`, rendering not documented; check it | `<@U…>` | `![](@U…)` |
| Channel | `<#C…>`, rendering not documented; check it | `<#C…>` | `![](#C…)` |
| Date | Write it out with a time zone | `<!date^…\|fallback>`, localized for each reader | `![](slack_date:YYYY-MM-DD)` |
| Heading | `#` to `######`, all rendered the same size | None; use a bold line | `#`, `##`, `###` |
| Table | Pipe table | None | Pipe table, up to 300 cells |
| Checklist | `- [ ]`, display only | None | `- [ ]`, clickable |
| Lists | `-` and `1.` | None; write `•` lines | `-` and `1.`, nesting without mixing types |
| Code block | Fenced, with a language for highlighting | Fenced, no highlighting | Fenced |
| Image | Becomes a link | None | Embeds |

- **Dialects:** Never mix dialects in one piece of text. The most common failures are `**bold**` in mrkdwn (shows asterisks), `*bold*` in standard Markdown (renders italic), `[label](url)` in mrkdwn (shows the brackets), and `<@U…>` in a canvas (shows raw text). (Principle: know)

## 3. Lay it out for scanning

- **Opening:** Lead with the point. The first line must work alone: what happened or what is needed, from whom, and by when. Notifications, channel previews, and collapsed threads show only the start, and mobile push notifications use only a message's top-level text. (Principle: know)

**Size to the destination.**

- **Message size:** A channel message should be one to three short paragraphs or about ten lines. Put details in a thread reply. (Principle: less)
- **Long content:** Content that is longer than a screen, or that people will come back to, belongs in a canvas. Post a short message that says why it matters and links the canvas. (Principle: less)
- **Threads:** Answer in the thread you were asked in. Broadcast a thread reply to the channel only when everyone needs it. (Principle: know)

- **Structure:** Match structure to the content. (Principle: know)

| Content | Format |
|---|---|
| One or two sentences | Plain text, no formatting |
| Three or more parallel items | Bulleted list |
| Ordered steps | Numbered list |
| A few facts about one subject | Lines with bold labels: `**Owner:** Dana` |
| Several items compared on several attributes | A narrow table of up to about four columns; tables are not available in mrkdwn |
| Commands, IDs, paths, error text | Inline code or a code block |
| A decision or request | Lead with the question and the deadline, then the options |

- **Emphasis:** Keep emphasis rare. Bold only the words a skimmer must catch: status, owner, deadline, decision. Never bold whole sentences, and never use all caps. In messages, prefer bold lead-ins to headings, since every heading level renders the same size. (Principle: less)

**Write for everyone.**

- **Plain language:** Use short sentences, plain words, and spelled-out abbreviations. (Principle: know)
- **Color and emoji:** Never let color or emoji carry meaning alone. Pair a status emoji with a word, put it at the end of the line, use at most one per line, and never use emoji as bullets or in place of words. Screen readers read every emoji name aloud. (Principle: know)
- **Directional wording:** Avoid directional references like "see above"; layouts reflow on mobile. (Principle: know)
- **Link text:** Give links descriptive labels, never "here". Every link may unfurl into a large preview; keep to one or two links, or turn off unfurling when the call allows it. (Principle: know)

- **Mentions:** Mention deliberately. Mention people by ID, and only people who must act or decide. Use `@here`, `@channel`, or `@everyone` only when the whole audience must act now. App-posted mentions notify only people who are already in the conversation. (Principle: know)

- **Times:** Make times unambiguous. In mrkdwn, use `<!date^…>` tokens so each reader sees their own time zone. Elsewhere, write the date with a time zone, such as "Thu Oct 15, 3:00 PM ET". Avoid "today" and "tomorrow" in scheduled messages. (Principle: know)

## 4. Patterns

Status update, in standard Markdown for a connector message tool:

```markdown
**Checkout redesign is on track for Tue Oct 20** :large_green_circle:

- **Done:** payment form, address autocomplete
- **Next:** QA pass Thu Oct 15, launch Tue Oct 20
- **Risk:** Apple Pay review is still pending

Plan and owners are in the [launch canvas](https://example.slack.com/docs/T0/F0).
```

Decision request:

```markdown
**Decision needed by Fri Oct 16, 5 PM ET:** launch the new pricing page Monday, or hold a week?

- **Launch Monday:** lines up with the email campaign; copy review is done
- **Hold a week:** gives legal time to review the discount terms

Reply in this thread with your pick.
```

Incident update:

```markdown
**Checkout errors at 12% since 14:05 UTC, investigating** :red_circle:

- **Impact:** about 1 in 8 card payments fails; PayPal is unaffected
- **Cause so far:** a payment provider timeout, not our deploy
- **Next update:** 14:45 UTC in this thread
```

[mrkdwn.md](mrkdwn.md) shows the same status update in mrkdwn.

## 5. Before sending

- **Step 1 · Formatting:** Check every formatting mark against the destination's dialect in section 2. (Principle: watch)
- **Step 2 · Notification:** Read the first line alone, as a notification. It should say what the reader needs to know or do. (Principle: watch)
- **Step 3 · Limits:** Check limits: one connector caps a message text element at 5,000 characters; mrkdwn `text` should stay under 4,000; all `markdown` blocks in one payload share 12,000, and `markdown_text` holds 12,000; a section's text holds 3,000. (Principle: watch)
- **Step 4 · Permission:** Sending, scheduling, or editing a Slack message or canvas is a write to an external service, so it follows the machine's confirmation rule: show the user the final text and destination and get approval first, unless they already approved that exact content. Offer a draft when they want to review it in Slack. A scheduled message cannot be edited through the API after it is scheduled. (Principle: cause)
- **Step 5 · Uncertain rendering:** When a mention, table, or other feature's rendering is uncertain, read the sent message back, or draft first when the draft tool's description lists the same features as the send tool. Share the message or canvas link with the user afterward. (Principle: watch)
