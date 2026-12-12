# 0036. Large file lists exceeded the command output buffer

- **Found:** 2026-11-24, in PR #15 (review)
- **Fixed in:** PR #15
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Command output"
- **Class:** none; no class fits

## Symptom

The records tool crashed with `ENOBUFS` in a large repository.

## Cause

The combined file names from `git ls-files` grew beyond the 1 MiB default output buffer of `execFileSync`. No single name needed to be large.

## Fix

The Git file listing helper gives all its calls a 256 MiB buffer. This keeps the existing synchronous lookup and covers the repository sizes expected here. It still has a finite limit. The test exercises a list larger than the original buffer.
