# 0014. Positional git deny rules missed -C and flag-after forms

- **Found:** 2026-11-13, in PR #9 (review)
- **Fixed in:** PR #9
- **Area:** `claude/config/settings.json`
- **Rule:** `.agents/skills/emi-dev-machines/rules/security-env.md`, the rule
  on writing a seeded Bash deny rule for a git command as
  `git *<command>*<flag>`
- **Class:** [Command guard matches only one spelling](classes.md#command-guard-matches-only-one-spelling)
- **Guard:** `scripts/check.sh`

## Symptom

In round 1 of review, `git -C <dir> push --force`, `git -C <dir> checkout --`,
and `git -C <dir> restore .` ran despite the seeded deny rules, and
`git reset HEAD --hard` slipped past both reset rules. After `-C` and
flag-after-argument rules were added, round 2 found `git clean build -f` and
`git restore --source HEAD --worktree <file>` still running.

## Cause

A Bash deny rule matches the command text, so a prefix rule such as
`git push --force:*` or `git reset --hard:*` fixes where the flag must sit.
Git accepts global options such as `-C <dir>` before the subcommand and flags
after arguments, so one flag has many positions. Each rule per position
covered only the spellings someone thought of.

## Fix

Each destructive command now has rules of the form `git *<command>*<flag>`,
which match the flag anywhere after the subcommand; 13 rules replace 29. A
live headless session denied 18 destructive forms and allowed 14 everyday
commands. Adding more positional rules was the obvious fix and had already
failed twice. The extra over-blocking is accepted, as the decision record on
over-blocking from the same pull request explains.

## How to avoid it

Write git deny rules as `git *<command>*<flag>`, never one rule per flag
position, and verify a changed rule list in a live headless session with
commands that must be denied and commands that must still run.
