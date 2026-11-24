# 0021. Look up every software question through Context7 before answering

- **Status:** Superseded by [0023](0023-read-vendor-first-party-docs-first.md)
- **Date:** 2026-11-17
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #10; `agents/config/AGENTS.md` "Software documentation lookups" (since rewritten by PR #11)
- **Area:** `agents/config/AGENTS.md`, `skills/find-docs/SKILL.md`, `skills/slack-formatting/SKILL.md`, `skills/slack-block-kit/SKILL.md`

## Context

An agent answered a conceptual question about Svelte, Solid, Zod, and Effect
from memory and got current details wrong. The `find-docs` skill already said
to use it even when confident, but the agent read the question as conceptual
rather than as an API lookup and skipped the skill.

## Decision

Every software engineering question or query, including conceptual overviews
and comparisons, starts with `find-docs` and a Context7 lookup of every
library it names. Training data never counts as a source. Web search is
spill-over after Context7, and the Slack skills check `find-docs` before the
live Slack docs.

## Rejected alternatives

- **Widen the `find-docs` description alone:** a description only helps once
  the agent decides the skill applies, so the rule also went into the
  always-loaded shared seed.

## Revisit when

Superseded: PR #11 made the vendor's first-party docs the first source and
kept Context7 only as a last-resort fallback.
