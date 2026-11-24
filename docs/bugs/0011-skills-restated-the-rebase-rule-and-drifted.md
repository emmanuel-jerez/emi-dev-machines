# 0011. Skills restated the seed's rebase rule and drifted

- **Found:** 2026-11-11, in PR #6 (review)
- **Fixed in:** PR #6
- **Area:** `skills/git-proceed/SKILL.md`, `skills/github-pr/SKILL.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the rule for a
  skill, workflow, or seed that depends on a rule defined elsewhere
- **Class:** [Restated rule in a dependent file](classes.md#restated-rule-in-a-dependent-file)

## Symptom

The Standards review of PR #6 found the `git-proceed` and `github-pr` skills
copying the shared seed's lease push and its trigger list for rebasing. The
copies had already drifted from the seed in the same pull request: they had no
`+refspec` ban and named only the conflict trigger.

## Cause

Each skill restated a rule that the shared seed defines once, including its
command, flags, and trigger list. A restated copy is a second definition that
nobody updates when the original changes, so the copies and the seed disagreed
as soon as the seed's wording moved on.

## Fix

The skills, this repository's `AGENTS.md`, its git rules, and the review loop
now name the seed's "Rebase, never merge", "When to rebase", and "Pushing
rewritten history" rules by heading and add only what is specific to them,
such as `git-proceed`'s step for a branch that conflicts with the default
branch. Correcting the copies was the obvious alternative, but it would leave
two definitions to drift again. The docs rule was sharpened: a rule's
commands, flags, and trigger lists are part of the rule, and a seed bullet
label counts as a heading. `docs/reference.md` stays the full user-facing
description.

## How to avoid it

When a file depends on a rule defined elsewhere, name that rule by its exact
heading and add only what is specific to the file; never restate its commands,
flags, or trigger list.
