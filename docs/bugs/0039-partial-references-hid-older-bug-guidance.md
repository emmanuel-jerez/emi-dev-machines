# 0039. Partial references hid older bug guidance

- **Found:** 2026-12-11, in PR #42 (review)
- **Fixed in:** PR #42
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Records lookup"
- **Class:** [Partial reads of structured guidance](classes.md#partial-reads-of-structured-guidance)

## Symptom

A record passed validation and lost its fallback lesson in lookup even though the second label had no closing quote.

## Cause

Searching for complete pairs found the first label and skipped the unfinished part. Both callers inferred completeness from the same partial result. Splitting the input at each link also lost parentheses around historical links. Two link readers disagreed about link titles and bracketed targets, so a new quote could still be read against the previous file. Treating only existing files as guidance let a deleted topic vanish from the result.

## Fix

Read quoted labels in order and return an error with any labels already found. Check reports the error, and lookup keeps the lesson. Tests follow the same record through both commands before and after completing the quote. Parenthetical history remains outside the rule list. Give both callers one scanner that skips literal examples and keeps backticks inside labels. Read destinations independently of the caption so wrapping or nesting a label cannot hide its link. Reuse the topic filename rule so index links stay ordinary. Parse the whole Rule with one cursor, including links, quotes and parentheses. Classify project topic paths independently of which files still exist. Exercise a linked aside and a missing second topic.
