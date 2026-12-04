# 0013. Rebase instead of merging, and push rebased branches with a lease

- **Status:** Active; its "Humans still merge pull requests" is narrowed to
  protected bases by [0038](0038-let-agents-merge-pull-requests-into-bases-gh-agent-allows.md)
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #6; the shared seed's "Rebase, never merge", "When to rebase",
  and "Pushing rewritten history" rules, pointed to by
  `.agents/skills/emi-dev-machines/rules/git.md`
- **Area:** `agents/config/AGENTS.md`

## Context

When one pull request merged, another could no longer merge because of
conflicts. The guidance then told agents to fix that with
`git pull --no-rebase`, a merge commit, and banned every force-push, so a
conflicting branch could not be cleanly rebased onto `main`.

## Decision

Agents integrate changes by rebasing, never with merge commits, and pull with
`--rebase`. They rebase onto `origin/<default>` when a branch conflicts with the
default branch, needs changes that landed there, is rejected because its remote
moved, or when the user asks. They resolve conflicts so both sides survive,
rerun the checks, and push with
`git push --force-with-lease --force-if-includes origin HEAD`. Plain `--force`,
a `+refspec`, and force-pushing the default branch stay forbidden; a lease push
still rejected after one fetch, rebase, and retry is reported, not forced.
Humans still merge pull requests. The accepted security cost is that agents may
now force-push feature branches, in the lease form only.

## Rejected alternatives

- **Merge commits through `git pull --no-rebase`:** the previous advice; with the
  blanket force-push ban it left no clean way to bring a conflicting branch
  onto `main`.
- **A blanket ban on force-pushes:** an already-pushed branch cannot be updated
  after a rebase without a forced push; only the default branch stays banned.
- **A bare `--force-with-lease`:** agents fetch before every task, so a bare
  lease compares against the just-fetched ref and could overwrite someone
  else's push; `--force-if-includes` closes that gap.

## Revisit when

No planned revisit. On a repository whose rulesets refuse force-pushes, as
gh-agent's default guardrail rulesets describe, agents stop and report rather
than work around it.
