# 0050. Design and review guardrails for ordinary mistakes

- **Status:** Active, amends [0026](0026-require-approval-before-unrequested-coding.md)
- **Date:** 2026-12-11
- **Decided by:** the owner
- **Where:** PR #42, [Working results](../../agents/config/AGENTS.md#working-results) "Assume good faith"
- **Area:** `agents/config/AGENTS.md`, `skills/records/`, `skills/git-proceed/`, `.agents/skills/emi-dev-machines/workflows/`

## Context

A review can keep growing a check by inventing new ways around it. Every workaround adds a rule or branch for the next agent to understand. [D0043](0043-guard-bug-classes-at-their-source.md) already asks us to fix the underlying design.

## Decision

Assume agents are trying to do the right thing. Apply that assumption both when building a tool and when reviewing it. Consider a realistic mistake and its consequences. For example, a renamed rule can leave a broken reference. A deliberately disguised reference alone does not warrant a change. Continue to enforce security boundaries and explicit requirements.

## Rejected alternatives

- **Patch every conceivable bypass.** An agent could always invent a new spelling, while the common path would keep getting harder to maintain.
- **Apply this only during implementation.** A reviewer could still send the change back for the same unnecessary checks.

## Revisit when

A tool becomes responsible for enforcing a security boundary against untrusted input.
