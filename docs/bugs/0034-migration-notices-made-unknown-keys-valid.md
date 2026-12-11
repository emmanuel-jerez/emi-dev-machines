# 0034. Migration notices made unknown keys valid

- **Found:** 2026-12-11, in PR #34 (review)
- **Fixed in:** PR #34
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) on separating accepted keys from diagnostic text
- **Class:** none; no class fits

## Symptom

An unknown configuration key passed validation when the same file also had a retired nested setting with a matching name.

## Cause

The tool used the list of migration notices as the set of allowed legacy keys. Displaying a nested path in a notice made the literal dotted spelling valid at the top level.

## Fix

Validate the top-level keys against the supported and retired names before formatting notices. The command test mixes both forms and checks that only the real settings get an exemption.
