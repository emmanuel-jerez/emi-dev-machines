# 0051. Use one constitution across projects and skills

- **Status:** Active, amends [0009](0009-share-agent-instructions-from-agents-and-link-codex.md) and [0026](0026-require-approval-before-unrequested-coding.md)
- **Date:** 2026-12-04
- **Decided by:** the owner
- **Where:** Alignment plan step 3.1, [Constitution](../../agents/config/AGENTS.md#constitution)
- **Area:** `agents/config/AGENTS.md`, `AGENTS.md`, `.agents/skills/emi-dev-machines/`, `skills/git-proceed/SKILL.md`, `skills/mr-pr-description/SKILL.md`, `skills/test-audit/SKILL.md`, `skills/records/`, `tests/constitution.test.mjs`

## Context

A rule could change according to where it was read. Each exception to skill precedence needed several synchronized copies. The fantasy project already described how agents should weigh simplicity, verification and a working result.

## Decision

Place the six principles in the shared instructions every project receives. They bind all skills. Project guidance adds local rules and commands. The shared rule written most specifically for a task applies unless the seed or a shared topic explicitly extends a rule inside skills. Approval before coding keeps that scope. Check the seed's slugs against the list the records tool uses for tags.

## Rejected alternatives

- **Let each project replace the shared principles.** Agents could drop verification or truthful reporting where project rules differ.
- **Give imported skills automatic priority.** An exception such as approval before coding would still depend on copies in unrelated files.

## Revisit when

The supported clients can no longer share a single instruction source.
