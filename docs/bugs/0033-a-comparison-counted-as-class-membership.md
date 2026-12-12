# 0033. A comparison counted as class membership

- **Found:** 2026-12-11, in PR #34 (review)
- **Fixed in:** PR #34
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) on sharing the parser between validation and use
- **Class:** [Partial reads of structured guidance](classes.md#partial-reads-of-structured-guidance)

## Symptom

A record saying no class fit appeared in the list for a class it mentioned only for comparison.

## Cause

Validation recognised the explicit opt-out. Indexing independently counted every link in its explanation as membership.

## Fix

The class reader handles the opt-out before reading links. The command test checks the generated list and validation together with a member and a comparison pointing to the same class.
