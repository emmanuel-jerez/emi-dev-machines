# 0019. find-docs counted type definitions as a docs source

- **Found:** 2026-11-18, in PR #11 (review)
- **Fixed in:** PR #11
- **Area:** `skills/find-docs/SKILL.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the bullet "Keep one skill's sections consistent with each other"
- **Class:** [Guidance that disagrees on a boundary case](classes.md#guidance-that-disagrees-on-a-boundary-case)

## Symptom

Review round 4 (Spec axis) found `find-docs` listing the installed package's
type definitions as a first-party source, while its "Before writing code"
checklist said type definitions never replace the docs. An agent could read
only `.d.ts` files and call that the lookup.

## Cause

Two sections of one skill disagreed about what counts. An agent satisfies
whichever list it reads first, so the looser "Source order" entry undid the
stricter checklist, which is the same shortcut that prompted PR #11.

## Fix

"Source order" and "Workflow" now qualify type definitions everywhere they
appear: they can confirm an exact signature but never count as the lookup on
their own, with a pointer to "Before writing code". `rules/docs.md` gained a
rule that when one section says an item does not count, every other list in
the skill that names it carries the same qualification.

## How to avoid it

When a skill excludes an item in one section, qualify that item in every
other list in the skill that names it.
