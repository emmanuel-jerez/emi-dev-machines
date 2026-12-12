# 0041. Unrelated documents shared a guidance filename

- **Found:** 2026-12-11, in PR #42 (review)
- **Fixed in:** PR #42
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Path identity"
- **Class:** [Path identity lost in lookup](classes.md#path-identity-lost-in-lookup)

## Symptom

Enabling reference checks for one skill made paths to other skills fail.

## Cause

A basename match was enough to classify a mention as a shortened reference. Many independent skills have the filename `SKILL.md`.

## Fix

Use the project's file list to recognize complete paths to other documents. A bare filename or relative spelling still needs correction. The test covers all three cases. Ignored files are outside that list.
