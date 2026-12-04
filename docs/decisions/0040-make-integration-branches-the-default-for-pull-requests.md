# 0040. Make integration branches the default for pull requests

- **Status:** Active
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** this PR; the shared seed's "Integration branches", pointed to by
  `skills/git-proceed/SKILL.md`'s "Integration Branch",
  `skills/github-pr/SKILL.md`, `skills/mr-pr-description/SKILL.md`, and
  `.agents/skills/emi-dev-machines/rules/git.md`
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`

## Context

Pull requests went straight to each repository's default branch, which only a
person merges. When one merged, the next often conflicted, and no agent was
running for it until the owner went back and asked one to rebase. The owner
wanted agents to rebase and fix conflicts themselves, so the owner only merges
into `main` when ready.

## Decision

- On GitHub, every repository uses an integration branch by default: task pull
  requests target it, and agents merge them there with `gh-agent pr merge`,
  which D0038 already allows.
- The owner merges the integration pull request into the default branch with
  GitHub's "Squash and merge".
- Agents decide when to merge into the integration branch from all the
  context and data they have; there is no fixed gate such as required CI.
- Repositories may assume force-pushes to branches other than the default
  branch are allowed. Where one is refused anyway, the seed's existing
  "Pushing rewritten history" rule applies: stop and report.
- A repository's own guidance can opt out, and the owner can ask for a single
  task to go to the default branch.

How the flow works is recorded in
[0041](0041-run-integration-branches-through-one-tool-and-keep-their-state-on-github.md).

## Rejected alternatives

- **Rebase more often, or keep watcher agents per pull request:** when pull
  request A merges and B conflicts, nothing is running for B; a watcher per
  pull request costs a session each and still misses some cases.
- **A scheduled agent that sweeps for conflicting pull requests:** it fixes
  conflicts late and needs an owner for every fix it makes.
- **Opt in per repository:** the owner chose the default, with an opt-out.

## Revisit when

The owner stops merging into `main` by hand, a forge other than GitHub is
used, or merges keep landing where the owner did not expect.
