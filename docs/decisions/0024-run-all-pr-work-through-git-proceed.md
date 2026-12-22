# 0024. Run all pull request work through git-proceed by default

- **Status:** Active, amended by [0060](0060-carry-git-proceed-through-the-agreed-work.md) for continuing Git Proceed and [0063](0063-treat-asking-for-pull-requests-as-asking-for-git-proceed.md): asking for pull requests is an explicit Git Proceed request
- **Date:** 2026-11-18
- **Decided by:** the owner
- **Where:** PR #12; `agents/config/AGENTS.md` "Default for PR work", pointed to by `.agents/skills/emi-dev-machines/rules/git.md`; described in `docs/reference.md` "Maintaining Bootstrap Changes"
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`, `skills/github-pr/SKILL.md`, `.agents/skills/emi-dev-machines/rules/git.md`

## Context

The owner wanted every pull request delivered the same way: isolated
worktree, verification, a complete description, the review loop, and the
merge handoff. That happened only when they typed `git-proceed` or clearly
asked for end-to-end delivery, so requests like "address the review comments"
or "update the PR" could skip parts of it.

## Decision

All PR work runs through `git-proceed` without the user naming it. PR work is
opening a pull request or updating an open one, including new commits, review
fixes, rebases, and title or description changes; pushing to a branch that
already has an open pull request counts as updating it. Only an explicit
instruction for that task opts out. A request that stops short of a pull
request, such as "commit and push this" on a branch without one, keeps the
skill's bounded steps and never opens one. The seed defines the rule once;
`git-proceed`, `github-pr`, and the repository git rules point to it.

## Rejected alternatives

- **Run git-proceed only when named or when end-to-end delivery is asked
  for:** the previous behavior, which let ordinary PR updates skip the
  workflow.
- **Treat a push to a branch with an open pull request as a bounded step:**
  it contradicted `git-proceed`'s own follow-up section for existing pull
  requests.

## Revisit when

The cost of running small updates, such as a title fix, through the full
review loop outweighs the consistency, or the owner asks.
