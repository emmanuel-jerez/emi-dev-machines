# 0023. A failing check baseline was never refreshed at Stop

- **Found:** 2026-11-19, in PR #13 (review)
- **Fixed in:** PR #13
- **Area:** `hooks/project/check-on-stop.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md`, the bullet "A hook that blocks must exit `2`" (its last sentence, "Refresh the age of any recorded baseline at `Stop`")
- **Guard:** `hooks/project/check-hooks.test.mjs`

## Symptom

The Spec review caught a baseline retention regression: a session whose
check already failed at `SessionStart` stopped refreshing its baseline file,
so a week into a live session it could be pruned, and the next resume or
compaction would record a new baseline instead of the session's original
result.

## Cause

The PR changed the `Stop` hook's early exit from "baseline is `fail`" to
"baseline is not `pass`", so a missing baseline also lets the agent stop.
In the same edit the `touch` that refreshes the baseline's age moved below
that exit. `check-baseline.sh` prunes state files untouched for seven days,
so only passing baselines stayed fresh. The existing age test used a passing
baseline, which is touched on either side of the exit, so it still passed.

## Fix

`touch` runs before the early exit again, for any baseline that exists, and
the age test now uses a failing baseline, the path that skips the check.
Refreshing every recorded baseline keeps the rule that a session id keeps its
first result for its whole life.

## How to avoid it

Refresh per-session state before any early exit that skips the hook's work,
and test the refresh on the path that exits early.
