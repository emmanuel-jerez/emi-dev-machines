# 0038. Let agents merge pull requests into bases gh-agent allows

- **Status:** Active
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** PR #26; the shared seed's "Merging pull requests", pointed to by
  `skills/git-proceed/SKILL.md`, `skills/github-pr/SKILL.md`,
  `.agents/skills/emi-dev-machines/rules/git.md`, and the local skill's
  Conflict Policy
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`, `skills/github-pr/SKILL.md`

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
the owner left that judgement to the agent. Agents never pass
`--method merge`, so a merge never makes the merge commits "Rebase, never
merge" rules out. The guidance names the protected bases through
`gh-agent policy` rather than listing them, so the list lives in gh-agent
alone.

This narrows D0013's "Humans still merge pull requests" to protected bases.

## Rejected alternatives

- **Keep every merge with humans:** stacked and integration branches would
  keep stalling on a human for merges that never reach a protected branch.
- **Ask the user before each allowed merge:** the owner made merging into an
  allowed base the agent's call, and gh-agent's refusal of protected bases is
  what keeps merges off the branches that matter.
- **List the protected branch names in the seed:** a second copy of gh-agent's
  list would drift from it.

## Revisit when

A merge lands somewhere it should not, or agents get their own GitHub account.
