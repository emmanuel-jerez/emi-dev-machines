# 0030. suite-slot waiters exited without running their command

- **Found:** 2026-12-01, in PR #25 (review)
- **Fixed in:** PR #25
- **Area:** `bin/suite-slot`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md`, "Under `set -e`, a command whose only job is to inform"

## Symptom

In a crowd of short suites, about 1 in 200 ended with status 1 and never ran, with no message. With a full `/tmp`, none ran.

## Cause

Under `set -e`, reading the file that names the holder ended the script. A holder emptied that file before writing it, so a waiter could read it empty, and `read` fails at the end of a file. Writing it failed the same way when the disk was full.

## Fix

The file is written aside and moved into place, reading it can no longer fail the script, a holder that cannot write it runs without the slot, and a waiter no longer leaves a process behind to report on it. Retrying the read was the obvious fix, but it leaves the script one unexpected file away from not running the suite. Dropping `set -e` would have ended the cause by design, but would let a failed step go unnoticed elsewhere in the script, and no static check tells a command that informs from one that matters. No Guard line, because the tests cover the cases found, not every way `set -e` can end a script.

## How to avoid it

Under `set -e`, guard every command that only informs, and test it with a crowd and with files that are empty, half-written, and unwritable.
