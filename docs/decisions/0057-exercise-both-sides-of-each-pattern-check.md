# 0057. Exercise both sides of each pattern check

- **Status:** Active
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** Alignment plan step 6, [Checks and hooks](../../agents/config/checks.md) "Examples" and "Coverage"
- **Area:** `scripts/check.sh`, `agents/config/checks.md`

## Context

A passing checkout cannot show whether a pattern catches the mistake it was written for. Testing the mistake alone leaves a check free to reject valid work.

## Decision

Apply the fantasy app’s lint case rule to this repository. Each pattern check needs a case it must flag and a close, valid case it must accept. Missing cases must fail the check. [D0056](0056-require-examples-where-shell-patterns-run.md) proposes how to run them.

## Rejected alternatives

- **Check only the current files.** A pattern that never matches can pass unnoticed.

## Revisit when

A different design makes a pattern check unnecessary.
