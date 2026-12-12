# 0046. Reserve entry space for shared instructions

- **Status:** Proposed (not yet confirmed by the owner)
- **Date:** 2026-12-11
- **Decided by:** the implementer, not yet confirmed by the owner
- **Where:** PR #41, step 1.4 of the alignment plan, the verification rule "Entry files"
- **Area:** `agents/config/AGENTS.md`, `claude/config/CLAUDE.md`, `scripts/check.sh`

## Context

The owner chose to limit the two files that load in every session. The shared file now takes about 10.5 KB and the Claude import and monitoring rules take 1.6 KB. The signed-off constitution still needs about 3.3 KB. Principle tags and two more topic links follow it.

## Decision

Use 16,000 bytes for the shared file and 2,000 for Claude. Count bytes with the existing shell check so it runs even without Node. Keep reasons in the rules and move details that apply only to particular work behind a link.

## Rejected alternatives

- **Freeze the current sizes.** That would force the next change to cut meaning just to fit the approved text.
- **Cap each rule and topic.** A local limit makes an explanation compete for space even when an agent loads it only for the work it governs.

## Revisit when

A rule every agent needs on every task no longer fits after task-specific material has moved to topics.
