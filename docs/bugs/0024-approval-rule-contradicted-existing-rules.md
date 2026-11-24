# 0024. The approval rule contradicted three rules it had to live with

- **Found:** 2026-11-20, in PR #14 (review)
- **Fixed in:** PR #14
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`, `AGENTS.md`, `.agents/skills/emi-dev-machines/SKILL.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the bullet "Keep one skill's sections consistent with each other" ("When a seed rule limits what an agent may do" and "When a seed rule must hold inside an imported skill")
- **Class:** [Guidance that disagrees on a boundary case](classes.md#guidance-that-disagrees-on-a-boundary-case)

## Symptom

Review 1 of the new "Approval before coding" rule found three contradictions:

- Its read-only phase forbade the seed's own start-of-task fetch and
  fast-forward from "Before starting work".
- It overrode imported skills such as `diagnosing-bugs` and `tdd` without
  being recorded as an exception to "imported skill wins".
- `git-proceed`'s paragraph on inferring a task from the branch and dirty
  files still read as permission to go ahead; a later staleness sweep found
  its opening paragraph still went straight to creating a worktree.

## Cause

The rule was written against the work it limits, not against the rules it
meets. A limiting rule collides with any rule that requires an action in the
same window, and an unrecorded override loses to an imported skill's own
trigger, because guidance says the imported skill wins.

## Fix

The read-only phase now allows the start-of-task update by its heading. The
rule names imported skills, and the exception is recorded at all three places
"imported skill wins" is stated: `AGENTS.md`, the local skill's Conflict
Policy, and `docs/reference.md`'s Imported Engineering Skills. The imported
skills were left unedited, since they stay as upstream wrote them.
`git-proceed` applies the rule before inferring a task and before its first
worktree step.

## How to avoid it

Check a rule that limits what an agent may do against every rule that
requires an action or claims precedence, and resolve each meeting point by
heading, including every place an override must be recorded.
