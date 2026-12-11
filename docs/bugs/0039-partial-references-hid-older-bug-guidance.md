# 0039. Partial references hid older bug guidance

- **Found:** 2026-12-11, in PR #42 (review)
- **Fixed in:** PR #42
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Records lookup"
- **Class:** [Partial reads of structured guidance](classes.md#partial-reads-of-structured-guidance)

## Symptom

A record passed validation and lost its fallback lesson in lookup even though the second label had no closing quote.

## Cause

Searching for complete pairs found the first label and skipped the unfinished part. Both callers inferred completeness from the same partial result.

## Fix

Read quoted labels in order and return an error with any labels already found. Check reports the error, and lookup keeps the lesson. Tests follow the same record through both commands before and after completing the quote. Parenthetical history remains outside the rule list.
