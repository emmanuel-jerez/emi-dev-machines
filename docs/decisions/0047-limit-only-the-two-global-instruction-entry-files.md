# 0047. Limit only the two global instruction entry files

- **Status:** Active
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** PR #41, alignment plan step 1.4, verification rule "Entry files"
- **Area:** `agents/config/AGENTS.md`, `claude/config/CLAUDE.md`, `scripts/check.sh`

## Context

Both entry files load before an agent knows the task. Detailed procedures in those files use space in every session and hide the instructions every agent needs.

## Decision

Check the whole size of each global entry file and route task-specific detail to topics. Keep the reasons for the rules. The [proposed amounts](0046-reserve-entry-space-for-shared-instructions.md) are an implementation choice.

## Rejected alternatives

- **Cap every topic and bullet.** That limits the explanation available to the agent doing the work even though other agents need never read it.

## Revisit when

The clients load instruction topics independently on demand with no shared entry file.
