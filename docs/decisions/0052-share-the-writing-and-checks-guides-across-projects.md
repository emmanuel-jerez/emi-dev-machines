# 0052. Share the writing and checks guides across projects

- **Status:** Active, amends [0028](0028-move-incident-stories-out-of-rules-by-deleting-only-the-narration.md)
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** Alignment plan step 4.1, [Writing rules](../../agents/config/writing.md#writing-rules), [Checks and hooks](../../agents/config/checks.md), [Saved plans](../../skills/docs-maintenance/SKILL.md#saved-plans)
- **Area:** `agents/config/`, `skills/docs-maintenance/`, `skills/records/`, `scripts/lib/common.sh`, `tests/test-install.sh`

## Context

The fantasy app settled where a fact belongs, how an agent finds an instruction and how to keep a lesson without another copy of the rule. Those choices apply across projects. This repository used to forbid rewording when removing an incident because earlier edits had lost parts of the rule.

## Decision

Carry the [fantasy app's decisions 0103 through 0106](https://github.com/emmanuel-jerez/emi-premier-league-fantasy-app/tree/e1c0ca2/docs/decisions) into the shared guidance. Keep one source per fact and use labelled instructions that the records command can print. Rewording during migration is allowed when the agent verifies that the scope, duties, exceptions and reasons survive. Move an extra instruction from a lesson into the guidance and retarget the record before deleting the lesson.

Install guidance for writing and checks beside the shared entry and route it on demand. Keep project commands and local checks with their projects. Saved plans track what remains and retire with the final change, leaving lasting decisions in records.

## Rejected alternatives

- **Keep the wording frozen.** A sentence tied to an old incident may obscure the general rule or fit several instructions into a single lookup.
- **Repeat the guides in every project.** The next correction would have to land separately wherever the rules were copied.

## Revisit when

A project cannot use the shared guidance in the environment where its agents work.
