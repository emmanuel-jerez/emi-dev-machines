# 0028. git-guard let pushes reach main by other spellings

- **Found:** 2026-11-30, while denying pushes to `main` (a test against real Git), and in PR #22 (review)
- **Fixed in:** PR #22
- **Area:** `hooks/git-guard.mjs`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md`, "Test a guard that decides what a command does against the program itself"
- **Class:** [Command guard matches only one spelling](classes.md#command-guard-matches-only-one-spelling)

## Symptom

From a feature branch, `git push --all`, `git push --mirror`, a matching push (`:`), a wildcard refspec, `git push origin main` inside `$(...)` or backticks, after another git command and a lone `&`, with a redirection such as `2>&1` in place of a refspec (from `main`), with the branch name in a variable, through a path to git, or split over two lines all reached `main` unblocked. So did `git push origin @` from `main`, and a plain push from a branch that tracks `origin/main` with `push.default=upstream`.

## Cause

The guard compared tokens with the spellings its author listed. It read a missing refspec as "the current branch", although `--all` and `:` push others, and split commands only where its author expected one to end.

## Fix

The guard now recognises those forms. A test runs every command in a grammar of refspecs, options and shell wrappers against a throwaway remote, from three branches, and requires a refusal of each one that moved the remote's `main`. Adding the missed spellings to the old list was the obvious fix, but a list cannot show what it lacks; Git decides here. The first fix looked for any token ending in `/git` and so took `GIT_DIR=/srv/git` for the program, hiding the push after it; the guard now inspects every candidate. No Guard line, because the grammar is not complete: variables, aliases and exotic quoting still evade a token guard. Stronger rungs do not fit: GitHub cannot refuse the push on the owner's plan, and a hook is what a tool call needs.

## How to avoid it

Let the guarded program decide which commands have the effect, and require the guard to refuse all of them.
