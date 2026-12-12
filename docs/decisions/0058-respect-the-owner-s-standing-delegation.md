# 0058. Respect the owner’s standing delegation

- **Status:** Active
- **Date:** 2026-12-12
- **Decided by:** the owner, approving the integration review findings
- **Where:** PR #52 after review of PR #35, [Records](../../skills/records/SKILL.md#when-to-write-a-record) "Decision status"
- **Area:** `skills/records/SKILL.md`, `agents/config/AGENTS.md`

## Context

The [league’s decision 0121](https://github.com/emmanuel-jerez/emi-premier-league-fantasy-app/blob/e1c0ca2/docs/decisions/0121-confirm-decisions-by-results.md) delegates implementation choices. Under D0051, the shared skill governs their status.

## Decision

A decision made within an owner’s delegation is Active when made. Attribute it to the person or agent who made it. The owner still settles reserved questions.

## Rejected alternatives

- **Confirm every choice individually.** This takes back authority the owner already granted.
- **Assume delegation everywhere.** Projects without that grant still need confirmation.

## Revisit when

The owner changes how decisions are delegated.
