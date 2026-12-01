# 0031. A nested suite-slot call freed the slot for a moment

- **Found:** 2026-12-01, in PR #25 (review)
- **Fixed in:** PR #25
- **Area:** `bin/suite-slot`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md`, "Under `set -e`, a command whose only job is to inform"

## Symptom

In a crowd of suites that each ran themselves through `suite-slot` twice, about 1 in 200 overlapped another suite.

## Cause

A suite that replaces its own process with a nested call, as `scripts/check.sh` does, still holds the lock on the descriptor it inherited. The nested call opened the lock file on the same descriptor number, which closed the held one and freed the lock. A waiter could take it before the nested call read the holder file and took the old token as its own.

## Fix

The holder passes on which descriptor it used, and a nested call opens the other, so the held one stays open. Checking the token before opening the file was the obvious fix, but a token that outlived its holder would then skip the wait. No Guard line, because the overlap needs timing that a test reaches often but not always; with the fix removed it failed every time on one lock and not on the other. No design or static check fits: the shell gives no way to open a file only if a descriptor is free.

## How to avoid it

Before opening a descriptor by number, ask who may already hold something on it, such as a parent that became this process.
