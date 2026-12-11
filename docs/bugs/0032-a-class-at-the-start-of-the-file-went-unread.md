# 0032. A class at the start of the file went unread

- **Found:** 2026-12-11, exercising class checks
- **Fixed in:** PR #34
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) on testing structured input through the parser
- **Class:** [Partial reads of structured guidance](classes.md#partial-reads-of-structured-guidance)

## Symptom

A classes file beginning with a class heading could pass validation with the first class skipped.

## Cause

The parser split at each heading and treated the first piece as introductory text. A split at the start of a string yields no leading empty piece.

## Fix

Only take a preamble when the first piece is introductory text. Indexing and checking share that parser. The class tests exercise files with and without an introduction.
