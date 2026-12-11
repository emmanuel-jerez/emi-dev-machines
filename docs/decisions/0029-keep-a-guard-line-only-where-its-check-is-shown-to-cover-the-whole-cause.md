# 0029. Keep a Guard line only where its check is shown to cover the whole cause

- **Status:** Superseded by [0043](0043-guard-bug-classes-at-their-source.md)
- **Date:** 2026-11-24
- **Decided by:** the implementer, confirmed by the owner on 2026-12-04
- **Where:** PR #16; the `records` skill's "Choose the strongest guardrail"
- **Area:** `skills/records/SKILL.md`, `docs/bugs/`

## Context

A bug record with a `Guard` line is read only when its guard changes or fails, so an over-claimed guard hides a lesson an agent still needs. The backfill took each Guard from a drafter's note naming the test. Review then found guards that covered only part of their cause, one at a time: B0002 (no test for the signal trap or the staging directory's mode), B0014 (two argument-taking deny rules not required), and B0010 (no test of `install_fnm` with a non-executable `fnm`).

## Decision

A record keeps a Guard line only where its check is shown to fail with each part of the fix reverted, in every file the Area names. A check that covers part of the cause cites the record in a comment ("Covers part of B…") and the record has no Guard line. B0014's guard was completed instead of dropped by requiring the missing deny rules in `scripts/check.sh`.

## Rejected alternatives

- **Trust the drafter's or implementer's reading of the test:** review kept finding gaps that reading had missed.
- **Drop every Guard line from the backfill:** loses the protection where coverage was confirmed (B0001, B0008, B0009, B0012, B0013, B0014, B0016, B0023).

## Revisit when

`agent-records` can run a record's guard against the reverted fix itself.
