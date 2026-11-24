# 0015. Drop the second-opinion workflow from the Claude Code seed

- **Status:** Active
- **Date:** 2026-11-12
- **Decided by:** the owner
- **Where:** PR #7; the `AGENTS.md` safety default "Keep the user-global
  instruction seeds split by audience", which limits the Claude Code seed to
  Claude Code workflows such as monitoring updates
- **Area:** `claude/config/CLAUDE.md`

## Context

The Claude Code instruction seed told Claude to have a fresh subagent review
every plan or change before committing to the plan or finishing. The owner
asked to drop that second-opinion workflow and everything tied to it.

## Decision

The Claude Code seed holds the import of the shared instructions and the
Monitoring section only; monitoring updates are the only Claude-specific
workflow it adds. Do not add a fresh-subagent review step back to the seed.
This repository's own pull-request review loop, the `code-review` skill run by
`workflows/mr-review-loop.md`, is a separate mechanism and stays. Plain-English
uses of "second opinion" in the pull-request template and the
`mr-pr-description` skill are unrelated and stay too.

## Rejected alternatives

- **Keep the second-opinion review in the seed:** the owner asked to remove it;
  the pull request records no further reason.

## Revisit when

The owner asks for a review step in the Claude Code seed again.
