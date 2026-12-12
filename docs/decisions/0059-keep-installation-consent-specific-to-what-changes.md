# 0059. Keep installation consent specific to what changes

- **Status:** Active, amends [0026](0026-require-approval-before-unrequested-coding.md)
- **Date:** 2026-12-12
- **Decided by:** the owner, asking to proceed with the outstanding review corrections
- **Where:** PR #53, [Safety](../../agents/config/AGENTS.md#safety) "Installation"
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`

## Context

Moving consent out of the plugin instructions made it cover every install. Preparing an approved task in a fresh worktree could then require another request for permission. Subagents cannot ask for it.

## Decision

Approval covers project dependencies needed for the task. Installing or removing a plugin or machine-wide software requires the owner's consent because it changes the environment shared by other tasks. The ban on installing before task approval still applies.

## Rejected alternatives

- Ask before every install. This makes routine verification depend on another reply.
- Let project approval cover machine-wide changes. Other projects can depend on the existing setup.

## Revisit when

A project needs to change shared software as part of its normal verification.
