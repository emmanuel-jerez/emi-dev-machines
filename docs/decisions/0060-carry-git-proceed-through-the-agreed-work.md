# 0060. Carry Git Proceed through the agreed work

- **Status:** Active, amends [0024](0024-run-all-pr-work-through-git-proceed.md) and [0026](0026-require-approval-before-unrequested-coding.md), amended by [0062](0062-record-what-the-request-covers-in-each-task-pull-request.md): each task pull request records the request and a later agent relies on it, and by [0063](0063-treat-asking-for-pull-requests-as-asking-for-git-proceed.md): asking for pull requests is an explicit Git Proceed request
- **Date:** 2026-12-13
- **Decided by:** the owner, asking to correct the early stop and carry Git Proceed through the remaining roadmap
- **Where:** PR #57, [Shared instructions](../../agents/config/AGENTS.md#pull-request-work) "Continuing work" and [Git Proceed](../../skills/git-proceed/SKILL.md#activation) "Activation"
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`

## Context

The [early stop](../bugs/0047-an-intermediate-merge-ended-git-proceed-early.md) exposed a gap between approval to code and consent to publish the result across several pull requests.

## Decision

An explicit Git Proceed request follows the work it names through completion. It confirms the pushes and pull request updates needed to deliver that work, including later approved stages. Each stage still needs its own outstanding decisions settled. Respect narrower instructions and cancellations. Keep other external actions and unrelated tasks outside that consent.

## Rejected alternatives

- End the request at each merge. This makes the owner repeat the same instruction for every stage.
- Treat every go-ahead as permission to publish. A user may approve local implementation alone.

## Revisit when

The owner changes how agents should handle publication across several stages.
