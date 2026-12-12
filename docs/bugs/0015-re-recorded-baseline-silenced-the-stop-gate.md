# 0015. Re-recorded check baseline silenced the Stop gate

- **Found:** 2026-11-13, in PR #9 (review)
- **Fixed in:** PR #9
- **Area:** `hooks/project/check-baseline.sh`, `hooks/project/check-on-stop.sh`,
  `.claude/settings.json`, `.codex/hooks.json`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Session baseline"

## Symptom

A session that broke a passing check stopped being sent back after it was
resumed or compacted: the `Stop` gate went quiet. Round 1 of review found this
for a `SessionStart` that fired again; after that fix, round 2 found it again
for a session resumed after it had ended.

## Cause

`SessionStart` also fires on resume and compaction with the same session id,
and a session can be resumed after it ends. The first version overwrote the
baseline on every `SessionStart`, and its fix still deleted the state in a
`SessionEnd` hook. Either way the next `SessionStart` ran the check on the
session's own broken tree and recorded `fail`, and the `Stop` hook skips the
check when the baseline failed.

## Fix

The first recorded result is kept for the life of the session id:
`SessionStart` never overwrites an existing baseline, the `SessionEnd` hook is
gone, `SessionStart` prunes state files untouched for more than a week, and
each `Stop` refreshes the baseline's age, including a failing one, so an
active session keeps it. Patching the re-recording a second time would not
have settled it, so the state model changed instead.
