# 0054. Route topics from the entry and run checks before commits

- **Status:** Active, amends [0030](0030-keep-this-repository-s-records-with-the-in-tree-tool-and-the-local-rules.md)
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** Alignment plan step 4.2, [Where the rules live](../../AGENTS.md#where-the-rules-live), [Verification](../../AGENTS.md#verification)
- **Area:** `AGENTS.md`, `.agents/records.json`, `.agents/skills/emi-dev-machines/`, `.githooks/`, `scripts/check.sh`

## Context

The local skill routed tasks to the rules. An agent had to find it to see the map. The Stop hook ran only for agent sessions with a passing baseline.

## Decision

Put the topic table, fact map and glossary in the project entry that every agent reads. Keep workflow routing in the skill and check it as a document. Use the existing check at commit time through a tracked pre-commit hook and retain the Stop hook. [The proposed activation method](0053-check-commits-through-a-tracked-opt-in-git-hook.md) is separate.

## Rejected alternatives

- **Keep both topic lists.** A new topic could be absent from the route an agent follows.
- **Rely only on the Stop hook.** A person committing outside an agent session would miss the check.

## Revisit when

The clients stop loading the entry or the two checks materially slow normal work.
