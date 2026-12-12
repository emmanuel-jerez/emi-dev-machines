# 0028. Move incident stories out of rules by deleting only the narration

- **Status:** Active, amended by [0052](0052-share-the-writing-and-checks-guides-across-projects.md): rewording may accompany a move when meaning is preserved
- **Date:** 2026-11-24
- **Decided by:** the implementer, confirmed by the owner on 2026-12-04
- **Where:** PR #16; the `records` skill's "Set it up" step 4. Step 4.1 of the alignment plan will revisit the rewording rule.
- **Area:** `skills/records/SKILL.md`, `.agents/skills/emi-dev-machines/rules/`

## Context

The backfill moved incident stories out of the rules files, such as the Stop hook that "spent three extra turns on breakage it rightly refused to revert". The first approach rewrote each passage as a shorter rule with a newly worded reason. Two review rounds in a row found a trimmed passage that had lost part of its reason: the docs rule on fixing paraphrases, then the Stop hook's case of a check the user's request makes unsatisfiable.

## Decision

Restore each passage as written, delete only the sentences that narrate a past incident, and cite the record that now holds the story. A rule and its reason are never reworded in the same change that moves the story out.

## Rejected alternatives

- **Rewrite each passage into a shorter rule and reason:** tried first; it lost meaning twice in review, because the reworded reason covered only the case the writer had in mind.
- **Leave the stories in place and only add citations:** keeps incidents in always-read guidance, against the records policy.

## Revisit when

A guidance file passes its byte budget and a passage must be shortened, not just stripped of narration.
