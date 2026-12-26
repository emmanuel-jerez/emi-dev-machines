# 0067. Check frontend appearance and interactions before review and handoff

- **Status:** Active, amends [0043](0043-guard-bug-classes-at-their-source.md)
- **Date:** 2026-12-26
- **Decided by:** the owner
- **Where:** [Watch it work](../../skills/git-proceed/SKILL.md#watch-it-work) "Frontend checks", used by [Working results](../../agents/config/AGENTS.md#working-results) and [Workflow](../../skills/git-proceed/SKILL.md#workflow)
- **Area:** `skills/git-proceed/SKILL.md`, `agents/config/AGENTS.md`

## Context

A review fix can leave a button looking right but unable to receive clicks.
An earlier walkthrough says nothing about that fix.

## Decision

Inspect the latest rendered UI and exercise its interactions before each
review iteration and again before finishing frontend work, including tasks
without a pull request. Keep both checks in the verification procedure that
the shared instructions already require for every change.

## Rejected alternatives

- Checking only before the first review misses regressions introduced during review.
- Checking only at the end lets a regression survive through several reviews.
- Relying on screenshots alone misses broken interactions.

## Revisit when

The owner changes when frontend work needs verification.
