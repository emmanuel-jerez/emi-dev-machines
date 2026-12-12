# 0013. git-guard missed git commands inside shell wrappers

- **Found:** 2026-11-13, in PR #9 (audit)
- **Fixed in:** PR #9
- **Area:** `hooks/git-guard.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Token matching"
- **Class:** [Command guard matches only one spelling](classes.md#command-guard-matches-only-one-spelling)

## Symptom

The audit that prompted PR #9 found that `git-guard` let any git command
wrapped in `bash -c` through. The seeded permission deny rules miss these
wrapped forms too, so nothing stopped them.

## Cause

`git-guard` splits each command segment on whitespace and inspects the tokens.
In `bash -c 'git reset --hard'` the token is `'git`, with the quote attached,
so it never equals `git` and the guarded command is not recognised.

## Fix

Each token is stripped of surrounding quotes before matching, so `bash -c`,
`sh -c`, and `eval` wrappers are inspected like the bare command. The cost is
that the guard now also blocks commands that only mention a guarded git command
inside quotes, such as `echo 'git reset --hard'`, and commit messages that
contain `-n` or `-f` as words. Over-blocking stays the accepted failure
direction, as the decision record on over-blocking from the same pull request
explains.
