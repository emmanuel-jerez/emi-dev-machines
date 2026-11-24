# 0022. A push to an open PR's branch was both bounded and PR work

- **Found:** 2026-11-18, in PR #12 (review)
- **Fixed in:** PR #12
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the bullet "Keep one skill's sections consistent with each other" ("The same holds across files")
- **Class:** [Guidance that disagrees on a boundary case](classes.md#guidance-that-disagrees-on-a-boundary-case)

## Symptom

Review 1 found that pushing to a branch that already had an open pull request
was both a bounded commit-or-push step and PR work: `git-proceed`'s
bounded-step text and its follow-up section for existing pull requests
disagreed about it once the new "Default for PR work" rule routed PR work to
the skill.

## Cause

The seed rule routed PR work to `git-proceed` and excluded requests that stop
short of a pull request, but its boundary was not checked against every
section of the skill. A case that two sections handle differently stays
ambiguous, and an agent follows whichever section it reads.

## Fix

The seed now says outright that pushing commits to a branch with an open pull
request updates it and so is PR work, so the two `git-proceed` sections no
longer disagree. `rules/docs.md` now asks for each boundary case of a seed
rule that routes work to a skill, or excludes work from it, to be checked
against every section of that skill.

## How to avoid it

When a seed rule routes work to a skill or excludes work from it, walk each
boundary case through every section of that skill and settle it in the seed.
