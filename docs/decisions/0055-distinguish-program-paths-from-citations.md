# 0055. Distinguish program paths from citations

- **Status:** Proposed
- **Date:** 2026-12-11
- **Decided by:** the implementer, pending owner confirmation
- **Where:** [Code references](../../skills/records/SKILL.md#wire-it-into-the-project), [B0042](../bugs/0042-installer-inputs-were-mistaken-for-guidance-citations.md)
- **Area:** `skills/records/`, `tests/agent-records.test.mjs`, `.agents/records.json`

## Context

Topic files are written to provide guidance. Installers also read and copy the seeds and skills as data. Treating all paths alike generated false alarms when the new check met real shell scripts.

## Decision

Use the same path and label syntax for every rule citation. Extend the entry file's plain mention convention to files outside the project topic folder. A bare path to one of these files identifies the file alone. This leaves a missing label on such a mention to review.

## Rejected alternatives

- **Exclude installer scripts.** Real citations to project guidance in these scripts would go unchecked.
- **Parse shell commands.** Every language would need its own rules for arguments, strings and variables.

## Revisit when

A project has ordinary unlabeled citations that readers mistake for checked references.
