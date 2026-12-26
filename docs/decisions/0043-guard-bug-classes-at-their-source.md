# 0043. Guard bug classes at their source

- **Status:** Active, supersedes [0029](0029-keep-a-guard-line-only-where-its-check-is-shown-to-cover-the-whole-cause.md), amends [0030](0030-keep-this-repository-s-records-with-the-in-tree-tool-and-the-local-rules.md) and [0031](0031-ship-agent-records-as-one-installed-command-inside-the-records-skill.md), amended by [0067](0067-check-frontend-appearance-and-interactions-before-review-and-handoff.md) for frontend verification before each review and at handoff
- **Date:** 2026-12-11
- **Decided by:** the owner, approving the design-first review across both projects and the records changes in the [archived alignment plan](https://github.com/emmanuel-jerez/emi-dev-machines/blob/a5ed6455b9846a00957a22a35a835e64cc3a56a7/docs/plans/2026-12-04-constitution-and-harness-alignment.md#owner-decisions)
- **Where:** PR #34; [Watch it work](../../skills/git-proceed/SKILL.md#watch-it-work), [Working results](../../agents/config/AGENTS.md#working-results), [Choose the strongest guardrail](../../skills/records/SKILL.md#choose-the-strongest-guardrail), [PR Record](../../skills/git-proceed/SKILL.md#pr-record)
- **Area:** `skills/records/`, `skills/git-proceed/SKILL.md`, `agents/config/AGENTS.md`, `tests/agent-records.test.mjs`, `.agents/records.json`, `docs/bugs/`, `AGENTS.md`

## Context

An incident's check could earn a reading exemption even as the code changed. Verifying a file name and citation says little about whether a future variation of the same mistake is possible. A successful suite can also leave the actual user workflow unobserved.

## Decision

Remove the choice that caused the mistake where possible. Keep evidence for distinct behavior, retire redundant instructions and checks, and require agents to distinguish what they watched from what remains unverified.

Describe protection once per class, including gaps. Drop the nine Guard headers here, keep the underlying tests and replace the staged reminder with rule and class pointers at lookup time. New records carry Symptom, Cause and Fix. Older lessons remain readable where rules have yet to absorb them. Keep the entry file budget as a routing constraint. The CLI warns older projects about obsolete settings and hooks so they can migrate without blocking a commit.

Use the in-tree tool for this repository, since an installed version can expect the old format. The verification rule lives in the skill so a skills-only update works with an older seed. A full install also applies it outside pull requests.

## Rejected alternatives

- Retain per-incident check lists. They duplicate knowledge across records and reward tests of past spellings.
- Delete historical lessons in bulk. Some carry details their Rule pointers do not yet cover.
- Require matching tool versions across all projects at once. A shared command updates independently of each checkout.

## Revisit when

A recurring mistake escapes because the class description sent an agent to the wrong protection, or existing consumers no longer need migration notices.
