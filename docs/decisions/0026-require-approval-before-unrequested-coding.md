# 0026. Require approval before starting a coding task the user did not directly request

- **Status:** Active, amended by [0050](0050-design-and-review-guardrails-for-ordinary-mistakes.md) and [0051](0051-use-one-constitution-across-projects-and-skills.md): the constitution now governs shared rules inside skills. Also amended by [0059](0059-keep-installation-consent-specific-to-what-changes.md) for installation consent and [0060](0060-carry-git-proceed-through-the-agreed-work.md) for continuing Git Proceed
- **Date:** 2026-11-20
- **Decided by:** the owner
- **Where:** PR #14; `agents/config/AGENTS.md` "Approval before coding"; recorded as the exception in `AGENTS.md` "Safety Defaults", the local skill's "Conflict Policy", and `docs/reference.md` "Imported Engineering Skills"; [0036](0036-let-an-unapproved-agent-write-a-read-only-tools-script.md) adds an exception; [0041](0041-run-integration-branches-through-one-tool-and-keep-their-state-on-github.md) counts integration branch upkeep as part of an approved pull request task
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`

## Context

Agents treated questions, problem reports, and their own findings as
permission to start changing code, through `git-proceed` and through
discovery, testing, and prototype workflows. The owner wants to approve that
work before it starts, without being asked to confirm requests they already
made directly.

## Decision

A direct request to make a change ("fix X"), or an instruction to go ahead
with a change already discussed ("proceed with this", "git proceed with
this"), is the approval. Otherwise, including a task the agent works out from
a branch name or dirty files, the agent says what it would change, where, and
how it would verify it, then waits, doing only read-only work (the
start-of-task fetch and fast-forward included). An approval covers the task
to its end, including its review-loop fixes; subagents work under the
launching session's approval. The rule lives in the always-loaded seed, is the
one exception to "imported skill wins", and `git-proceed` points to it before
creating a branch or worktree.

## Rejected alternatives

- **Put the rule in individual skills:** much of this work runs through
  imported skills, which stay as upstream wrote them; only an always-loaded
  rule recorded as an exception covers every workflow.
- **Copy the rule into `git-proceed`:** it points to the seed instead, so the
  two cannot drift apart.

## Revisit when

Agents start coding tasks without approval in practice (the rule is
instructions only, with no hook), or the owner's phrasing for a go-ahead
falls outside the rule's wording.
