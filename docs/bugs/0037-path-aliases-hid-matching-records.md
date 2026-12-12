# 0037. Path aliases hid matching records

- **Found:** 2026-11-24, in PR #15 (review)
- **Fixed in:** PR #15
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Path identity"
- **Class:** [Path identity lost in lookup](classes.md#path-identity-lost-in-lookup)

## Symptom

Looking up a file through a linked directory could silently return no records. Resolving the entire path then lost records for a tracked symlink and could take the lookup outside the repository.

## Cause

Git reported the physical root while the typed path could name a directory alias such as `/tmp` on macOS. The last component has a different meaning because Git can track the link itself.

## Fix

Resolve the root and parent directories and preserve the last component. Skip paths outside the repository with a message. Tests exercise directory aliases and tracked links separately.
