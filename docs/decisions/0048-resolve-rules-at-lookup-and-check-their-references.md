# 0048. Resolve rules at lookup and check their references

- **Status:** Active
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** Alignment plan step 2.3, [When to write a record](../../skills/records/SKILL.md#when-to-write-a-record). [0055](0055-distinguish-program-paths-from-citations.md) proposes how to distinguish program paths from code citations.
- **Area:** `skills/records/`, `.agents/records.json`, `tests/agent-records.test.mjs`

## Context

A bug can keep the reason for a fix after its guidance changes. A second statement of the rule in that record can direct the next agent to an obsolete procedure.

## Decision

Print the current rule named by a bug and use the same resolver to check labels in records and code. Check principle tags against the shared list. Route shared topics during lookup. Migrate files incrementally so existing records remain useful. The [implementation choice](0049-keep-installed-topics-out-of-project-validation.md) describes which sources affect validation.

## Rejected alternatives

- **Require a separate lesson on every bug.** A copied rule needs a second edit on every change and can silently drift.

## Revisit when

A project needs to build against an installed rule outside its own checkout.
