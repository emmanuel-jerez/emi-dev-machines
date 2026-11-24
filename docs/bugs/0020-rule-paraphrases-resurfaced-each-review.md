# 0020. Paraphrases of find-docs' source order kept resurfacing in review

- **Found:** 2026-11-18, in PR #11 (review)
- **Fixed in:** PR #11
- **Area:** `agents/config/AGENTS.md`, `skills/find-docs/SKILL.md`, `skills/research/SKILL.md`, `skills/git-proceed/SKILL.md`, `skills/slack-formatting/SKILL.md`, `skills/slack-block-kit/SKILL.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the bullet "When a skill, workflow, or seed depends on a rule defined elsewhere"
- **Class:** [Restated rule in a dependent file](classes.md#restated-rule-in-a-dependent-file)

## Symptom

Review after review found another file restating `find-docs` instead of
pointing to it: round 1 found the seed and `git-proceed` repeating the
"Before writing code" checklist, round 4 found `research` paraphrasing the
source order, round 5 found the seed paraphrasing it, and round 6 found the
Slack skills naming `find-docs` without a heading. PR #10's first review had
already found the seed restating the source order.

## Cause

The pointers were written in the same change as the rule they pointed to, and
the docs rule against restating another file's rule did not yet say it
covered that case, so each pointer carried a summary of the new rule. When
the rule's content then changed (the move to first-party docs), every summary
went stale, and each review round fixed only the one paraphrase it found,
leaving the rest drifting.

## Fix

After round 5 the per-finding fixes were replaced by one sweep of every file
that names `find-docs`, reducing each mention to a reference to the exact
heading ("Source order", "Before writing code"). `rules/docs.md` now says a
pointer stays a pointer even when written with its rule, and that changing a
rule's content means grepping for every file that names it in the same change.

## How to avoid it

When a rule's content changes, grep for every file that names it and reduce
each mention to a pointer to the exact heading in the same change; never fix
restated copies one review finding at a time.
