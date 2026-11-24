# 0016. Stop hook blocked on failures that predated the session

- **Found:** 2026-11-13, in PR #9 (testing)
- **Fixed in:** PR #9
- **Area:** `hooks/project/check-on-stop.sh`, `hooks/project/check-baseline.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md`, the rule
  that a `Stop` hook running a repository check blocks only on failures the
  session caused
- **Guard:** `hooks/project/check-hooks.test.mjs`

## Symptom

A first version of this repository's `Stop` hook ran `./scripts/check.sh` every
time Claude tried to finish. In testing it sent Claude back three times per
turn over a failure that existed before the session, which Claude rightly
refused to revert.

## Cause

The hook treated any failing check as the session's fault. A check that was
already failing, or one the user's request makes unsatisfiable, cannot pass
through the agent's own fixes, so every stop was blocked and each turn spent
extra rounds on breakage the session did not cause.

## Fix

A `SessionStart` hook records whether the check passes before the agent
changes anything. The `Stop` hook runs the check only after a passing baseline
and exits `2` to send Claude back. After three failed attempts in one stop
sequence it prints a non-blocking notice and lets the turn end, and the count
starts again at the next user turn. Always running the check was the obvious
design and is what failed.

## How to avoid it

A `Stop` hook that runs a repository check blocks only on failures the session
caused, by comparing against a result recorded at `SessionStart`, and stops
blocking after a few attempts.
