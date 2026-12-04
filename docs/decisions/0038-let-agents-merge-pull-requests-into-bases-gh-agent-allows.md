# 0038. Let agents merge pull requests into bases gh-agent allows

- **Status:** Active
- **Date:** 2026-12-03
- **Decided by:** the owner
- **Where:** PR #26; the shared seed's "Merging pull requests", pointed to by
  `skills/git-proceed/SKILL.md`, `skills/github-pr/SKILL.md`,
  `.agents/skills/emi-dev-machines/rules/git.md`, and the local skill's
  Conflict Policy; integration branches, the main base agents merge into,
  follow [0040](0040-make-integration-branches-the-default-for-pull-requests.md)
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`,
  `skills/github-pr/SKILL.md`, `.agents/skills/emi-dev-machines/rules/git.md`,
  `.agents/skills/emi-dev-machines/SKILL.md`

## Context

gh-agent had no merge command, so the guidance said agents never merge and a
human merged every pull request, including stacked ones whose base nothing
deploys from. gh-agent now has `gh-agent pr merge`, which refuses each
repository's default branch, `main`, `master`, `production`, `prod`, and any
base its policy adds. The owner wants agents to use it to merge into
everything but those.

## Decision

Agents merge pull requests only with `gh-agent pr merge`, and only into bases
it allows. A pull request into a protected base waits for a human, with the
usual `Before merge:` and `After merge:` handoff. Merging into an allowed base
is the agent's call when its task needs it: gh-agent does not wait for CI, and
the owner left that judgement to the agent. How the seed keeps merge
commits out, skips per-merge confirmation, and names the protected bases is
recorded in
[0039](0039-keep-agent-merges-free-of-merge-commits-and-confirmations.md).

This narrows D0013's "Humans still merge pull requests" to protected bases.

## Rejected alternatives

- **Keep every merge with humans:** stacked and integration branches would
  keep stalling on a human for merges that never reach a protected branch.

## Revisit when

A merge lands somewhere it should not, or agents get their own GitHub account.
