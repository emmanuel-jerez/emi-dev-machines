# 0007. Branch docs broke rules that landed on main meanwhile

- **Found:** 2026-11-11, in PR #5 (review)
- **Fixed in:** PR #5
- **Area:** `docs/reference.md`, `AGENTS.md`, `.agents/skills/emi-dev-machines/rules/security-env.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md` (after rebasing onto a change to a rule, recheck the commands and any "the one exception" wording)

## Symptom

After the fnm branch integrated PRs #2, #3, and #4 from `main`, review found a documented cleanup command that would have npm-removed the dpkg-owned Corepack, and exception wording that disagreed between files. After a second rebase onto #6, review found "one exception" wording that left out Homebrew.

## Cause

The branch's docs were written before those PRs merged. #3 had just added the rule against removal commands that delete files a system package owns, and #2 had added Go as a pinning exception, so text that was fine when written now broke a rule or miscounted the exceptions. A clean rebase raises no conflict for prose that contradicts a rule elsewhere, so nothing flagged it.

## Fix

The cleanup commands leave the dpkg-owned Corepack to `apt`, and the exception wording in `AGENTS.md` and the security rules now names Homebrew, Node on Ubuntu, and Go. The docs rule now says to recheck manual commands and "the one exception" wording after rebasing onto a rule change.

## How to avoid it

After rebasing onto a change to a rule, recheck the branch's documented commands and any counted-exception wording against the new rule; a clean rebase does not mean the prose still complies.
