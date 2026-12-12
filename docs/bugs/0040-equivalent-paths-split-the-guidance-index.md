# 0040. Equivalent paths split the guidance index

- **Found:** 2026-12-11, in PR #42 (review)
- **Fixed in:** PR #42
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Path identity"
- **Class:** [Path identity lost in lookup](classes.md#path-identity-lost-in-lookup)

## Symptom

A trailing slash on the topic directory made a rule disappear in lookup and fail the check.

## Cause

Joining a configured directory and a name with a literal slash could introduce a second slash. A Markdown link to the same file resolved to a different key.

## Fix

The first fix normalized individual fields but missed selectors and rooted links, which could silently skip checks or hide a fallback lesson. Project paths now share one conversion at input. Selector compilation separates the exclusion marker first. The command tests check equivalent directory spellings in lookup and validation, and ordered exclusions for records and source files.
