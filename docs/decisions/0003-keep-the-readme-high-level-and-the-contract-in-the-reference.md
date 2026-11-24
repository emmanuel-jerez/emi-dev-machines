# 0003. Keep the README high level and the installer contract in docs/reference.md

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** commit 383cebd (no PR); `AGENTS.md` "Required Context" and `.agents/skills/emi-dev-machines/rules/docs.md`
- **Area:** `README.md`, `docs/reference.md`

## Context

The imported README held both the overview and the full installer contract, about 1,360 lines in one file.

## Decision

`README.md` explains why the bootstrap exists, what it sets up, and the step-by-step install. `docs/reference.md` holds the full installer contract: every prerequisite, installer, verification, and cleanup behavior, managed setting, and recovery note. The two together are the user-facing contract, and the README's steps must stay consistent with the reference. Agent guidance points to the reference for detailed behavior. A change to installation behavior, safety defaults, or managed commands updates both.

## Rejected alternatives

- None recorded.

## Revisit when

No planned revisit.
