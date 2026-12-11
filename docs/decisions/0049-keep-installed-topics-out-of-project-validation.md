# 0049. Keep installed topics out of project validation

- **Status:** Proposed (not yet confirmed by the owner)
- **Date:** 2026-12-11
- **Decided by:** the implementer, not yet confirmed by the owner
- **Where:** Alignment plan step 2.3, [Wire it into the project](../../skills/records/SKILL.md#wire-it-into-the-project)
- **Area:** `skills/records/`, `.agents/records.json`, `tests/agent-records.test.mjs`

## Context

Two people checking the same commit can have different versions of the shared guidance installed or no copy at all.

## Decision

Use the same topic parser and file matcher for both roots. Only lookup adds the installed topics. Configure checked rule records and source files by project glob and tagged guidance by path, so a project can adopt the checks separately.

## Rejected alternatives

- **Resolve checked links against the home directory.** The same commit could pass on one machine and fail on another.
- **Require immediate migration.** A skill refresh could break the next commit in an unrelated project.

## Revisit when

A project can supply a reproducible copy of the shared guidance at check time.
