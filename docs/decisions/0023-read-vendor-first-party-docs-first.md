# 0023. Read the vendor's first-party docs first and keep Context7 as a last resort

- **Status:** Active
- **Date:** 2026-11-18
- **Decided by:** the owner
- **Where:** PR #11; `skills/find-docs/SKILL.md` "Source order" and "Fallback: Context7", pointed to by `agents/config/AGENTS.md` "Software documentation lookups"; described in `docs/reference.md` "Imported Engineering Skills"
- **Area:** `skills/find-docs/SKILL.md`, `skills/research/SKILL.md`, `skills/slack-formatting/SKILL.md`, `skills/slack-block-kit/SKILL.md`, `agents/config/AGENTS.md`

## Context

PR #10 sent every documentation lookup to Context7 first. Context7 is a
third-party index: it can lag behind a vendor's newest release, and the
snippets it ranks may mix versions. The owner asked for lookups to go to the
vendor's own documentation instead.

## Decision

Read the vendor's first-party sources first, in whatever order fits the
question: the official docs site (its `llms.txt` or Markdown copy when one
exists), the project's repository at the release in use with its changelogs
and migration guides, the installed package's bundled docs, source, and
`--help` output, and the vendor's API reference. Web search only locates the
vendor's own pages; blogs, tutorials, forum answers, and AI summaries are
leads, never sources. Use Context7 only when first-party docs cannot be found
or reached, or three first-party attempts do not answer, and say why. Training
data is never a source. `research` and the Slack skills follow the same order.

## Rejected alternatives

- **Context7 first (PR #10's rule):** a third-party index that can lag a
  release and mix versions; the vendor's docs and repository at the pinned
  release are the source of truth.
- **Drop Context7 entirely:** keeping it as a fallback means a lookup still
  has a current source when a docs site is down or blocked.
- **Count whatever web search returns as a source:** third-party write-ups are
  now leads to a first-party page only.

## Revisit when

Agents regularly give up on first-party docs too early, such as on vendors
with no `llms.txt` and client-rendered docs, or the three-attempt threshold
proves wrong in practice.
