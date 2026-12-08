# 0041. Run integration branches through one tool and keep their state on GitHub

- **Status:** Proposed (not yet confirmed by the owner)
- **Date:** 2026-12-04
- **Decided by:** the implementer, not yet confirmed by the owner
- **Where:** PR #28; `skills/git-proceed/SKILL.md`'s "Integration Branch",
  `skills/git-proceed/scripts/integration-branch.mjs`, and the shared seed's
  "Integration branches" and Safety section for the approval scope
- **Area:** `skills/git-proceed/scripts/integration-branch.mjs`,
  `bin/integration-branch`, `tests/integration-branch.test.mjs`

## Context

[0040](0040-make-integration-branches-the-default-for-pull-requests.md)
records what the owner decided. Making it work across many agents, clones,
and repositories needed choices the owner did not make. Three plan reviews
found the risky parts: two agents creating two integration branches, a
task merged into a branch the owner had just merged, pull requests GitHub
moves to `main` when it deletes a merged branch, a reused branch name bringing
back shipped commits, and tasks rebased after a squash replaying commits
already in `main`. `gh-agent pr list --json` shows no head or base, so finding
the integration pull request takes a lookup per candidate.

## Decision

- **One tool:** `integration-branch` (shipped with the `git-proceed` skill,
  with a `~/.local/bin` shim) does every step agents must do the same way:
  `find`, `ensure`, `merge`, `rebase`, `sync`, `note`, `summary`, and
  `describe`. The
  guidance says when to run it; the tool owns how.
- **State on GitHub, not on a machine:** the active branch is the
  `integration/<YYYY-MM-DD>-<n>` branch whose open pull request into the
  default branch is titled `Integration: ...`. The tool's comments on that
  pull request record merged pull requests, notes, and old branch tips. Its
  description is rebuilt from those every time, so concurrent agents
  converge instead of overwriting each other.
- **Names never repeat:** a new name skips every branch on GitHub and the
  branch of every integration pull request closed the same day. Since
  [0042](0042-write-pull-requests-for-the-person-managing-agents.md) titles
  describe the work, so the tool reads each branch name from its pull request.
  It reads every one the list returns, because the list's order need not match branch
  dates; this runs only when a branch is created. A new branch starts with one
  empty commit dated from the default branch's tip, because GitHub refuses a
  pull request with no commits, and so two agents starting at once make the
  same commit. An agent that finds such a branch without a pull request adopts
  it.
- **Leave GitHub's "Automatically delete head branches" alone:** when the
  owner merges, GitHub moves open task pull requests to `main`, where
  gh-agent refuses to merge. Every `ensure` moves them back, recognising
  them by an `Integration branch: <name>` line in their description, or by a
  base on an old integration branch. It brings each to one end state, a
  comment telling its agent to rebase and then the base change, checking each
  part first, so an interrupted run is finished by the next one.
- **Rebase from the newest shared point:** `rebase` starts after the newest
  commit the task shares with any integration branch, including the tips of
  merged integration pull requests, fetched from GitHub's pull request refs
  when the clone never saw them, and tips recorded before `sync` rewrote the
  branch, so only the task's own commits move.
- **Rebase only on conflict:** agents rebase when GitHub reports a conflict or
  a base moved, not before every merge; the integration pull request's checks
  catch changes that merge cleanly but break together.
- **`sync` keeps the lease rule:** it retries a rejected lease push once and
  then stops, as "Pushing rewritten history" says.
- **Upkeep is part of the task:** creating the integration branch, rebasing
  it and task branches, moving pull requests onto it, and commenting on or
  rewriting its pull request are part of any approved pull request task, so
  they need no new approval (an exception to [0026](0026-require-approval-before-unrequested-coding.md)'s "work that widens the
  task") and no confirmation under the seed's Safety section. Before
  approval, only the read-only `find` runs.
- **The integration pull request's text is generated:** an exception to the
  `mr-pr-description` skill for that one pull request, because hand edits
  would be lost at the next rebuild. Its title and short version come from
  the newest `summary` comment, as
  [0042](0042-write-pull-requests-for-the-person-managing-agents.md) records.

## Rejected alternatives

- **Prose rules only:** each agent would re-implement discovery and the
  sweep, and the plan reviews showed how easily that goes wrong.
- **One long-lived `integration` branch:** squash merges leave it out of step
  with `main`, so it would need a reset after every owner merge.
- **Turn off automatic branch deletion:** a manual step per repository that
  agents cannot verify, and it stops `git-sync` from cleaning up merged
  branches.
- **Require every task to be up to date with the integration branch before
  merging:** gh-agent cannot pin the base, so the check cannot hold, and with
  several agents it sends each one back through rebase and checks.
- **Move stranded pull requests only when a branch is created, or as a
  sequence of actions:** review found that an interrupted run left pull
  requests stranded, or moved without the comment, and no later run would
  notice.
- **Have `ensure` rebase other agents' branches:** another agent may still be
  working on them; `ensure` only moves their pull requests and comments.

## Revisit when

gh-agent can list pull requests by head or base or pin a merge's base, two
open integration pull requests show up in practice, or the owner wants
different branch names.
