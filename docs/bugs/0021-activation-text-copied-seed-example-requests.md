# 0021. git-proceed kept copying the seed's example requests

- **Found:** 2026-11-18, in PR #12 (review)
- **Fixed in:** PR #12
- **Area:** `skills/git-proceed/SKILL.md`, `skills/github-pr/SKILL.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the bullet "When a skill, workflow, or seed depends on a rule defined elsewhere" ("A list of example requests that the rule covers is a trigger list too")
- **Class:** [Restated rule in a dependent file](classes.md#restated-rule-in-a-dependent-file)

## Symptom

Review 1 found `git-proceed`'s activation text repeating the seed's list of
example PR-work requests. After that was trimmed, review 2 found one example
still copied there.

## Cause

The docs rule already banned restating another rule's trigger list, but a
list of example requests did not read as a trigger list, so the copy was not
recognised as one. Trimming the list item by item left a remnant, because the
passage was still written as a description of the trigger rather than as a
pointer to it.

## Fix

Because the issue came back, the activation passage was rewritten instead of
trimmed again: it now names the seed's "Default for PR work" rule and states
only the skill's own behavior for Git work that rule leaves out. `github-pr`
was reduced to the same pointer. `rules/docs.md` now says a list of example
requests counts as a trigger list.

## How to avoid it

Treat example requests as part of a rule's trigger list: a dependent file
names the rule by heading and copies none of its examples.
