# 0039. Keep agent merges free of merge commits and confirmations

- **Status:** Active
- **Date:** 2026-12-03
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #26; the shared seed's "Merging pull requests" and its Safety
  section
- **Area:** `agents/config/AGENTS.md`, `docs/reference.md`

## Context

[0038](0038-let-agents-merge-pull-requests-into-bases-gh-agent-allows.md)
lets agents merge into every base gh-agent allows, at their own discretion.
Writing that into the seed meant three choices the owner did not make
up front; the implementer made them and the owner accepted them in review. gh-agent's default method falls back to a merge commit when a
repository allows nothing else, which the seed's "Rebase, never merge" rules
out. The seed's Safety section asks before every external write, and a merge
is one. The protected bases had to be named somewhere.

## Decision

- Agents never pass `--method merge`, and a pull request in a repository that
  allows only merge commits waits for a human, so no agent merge makes a merge
  commit.
- A merge the seed's "Merging pull requests" allows needs no confirmation
  beyond the task's approval; the Safety section says so.
- The seed names the protected bases through `gh-agent policy` instead of
  listing them, so the list lives in gh-agent alone.

## Rejected alternatives

- **Let gh-agent's default method choose freely:** in a repository that
  allows only merge commits it would make one, against "Rebase, never merge".
- **Ask the user before each allowed merge:** the owner made merging into an
  allowed base the agent's call, and gh-agent's refusal of protected bases is
  what keeps merges off the branches that matter.
- **List the protected branch names in the seed:** a second copy of gh-agent's
  list would drift from it.

## Revisit when

gh-agent gains a way to refuse merge commits itself, or a merge into an
allowed base does harm that a confirmation would have caught.
