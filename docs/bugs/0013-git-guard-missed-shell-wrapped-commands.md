# 0013. git-guard missed git commands inside shell wrappers

- **Found:** 2026-11-13, in PR #9 (audit)
- **Fixed in:** PR #9
- **Area:** `hooks/git-guard.mjs`
- **Rule:** the header comment of `hooks/git-guard.mjs` on quote stripping, and
  `docs/reference.md`'s "Know the boundary" paragraph, which leaves the
  shell-wrapped git commands to `git-guard`
- **Class:** [Command guard matches only one spelling](classes.md#command-guard-matches-only-one-spelling)
- **Guard:** `hooks/git-guard.test.mjs`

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

## How to avoid it

A guard that matches command tokens normalises quoting before matching, and
its tests include the `bash -c`, `sh -c`, and `eval` forms of blocked commands.
