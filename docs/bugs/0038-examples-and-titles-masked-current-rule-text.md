# 0038. Examples and titles masked current rule text

- **Found:** 2026-12-11, in PR #42 (review)
- **Fixed in:** PR #42
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Records lookup"
- **Class:** [Partial reads of structured guidance](classes.md#partial-reads-of-structured-guidance)

## Symptom

Asking for "Releases" could return the title instead of the rule about manual releases. Examples could introduce duplicate labels and false reports of missing tags.

## Cause

The title was an exact match and beat the unique opening words of the rule. Tag checking and lookup each guessed where examples ended, losing track of longer fences or tildes. A carriage return at the end of a fence could also hide it from the reader.

## Fix

Exclude the first level-one heading from reference targets. Read Markdown prose once by the same fence rules for labels and tags, keeping line numbers. Tests cover both fence families and a title that masks a rule. The tool reads the project's Markdown conventions, not every extension. Normalize line endings before identifying fences. A CRLF fixture checks both lookup and validation.
