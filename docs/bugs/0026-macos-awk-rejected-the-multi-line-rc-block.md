# 0026. macOS awk rejected the multi-line rc block

- **Found:** 2026-11-24, in PR #19 (the implementer, running `./scripts/check.sh` on a Mac while preparing another change)
- **Fixed in:** PR #19
- **Area:** `scripts/lib/common.sh`
- **Rule:** `AGENTS.md` "Safety Defaults" (installed and sourced code must stay portable across GNU, busybox, and BSD userland)
- **Guard:** `tests/test-install.sh`

## Symptom

On macOS, `./scripts/check.sh` stopped with `awk: newline in string # emi-dev-machines c... at source line 1` and exit status 1. The macOS installer would have failed the same way on any machine whose `~/.zshrc` or `~/.bashrc` still held the `machine-bootstrap` source block that releases before the rename wrote.

## Cause

`install_shell_rc_source` replaced the legacy block by passing the new, multi-line source block to awk as `-v block="$block"`. The one-true-awk that macOS ships (version 20200816 here) rejects a newline inside a `-v` value. GNU awk and busybox awk accept it, so the tests passed on Ubuntu and Alpine and failed only on a Mac.

## Fix

The block now reaches awk through the environment and is read as `ENVIRON["EMI_DEV_MACHINES_RC_BLOCK"]`. POSIX awk, macOS awk, busybox, and GNU awk all provide `ENVIRON`, and it passes the value without escape processing. Writing the block to a temporary file for awk to read would also work, but it adds a file to create and clean up for a value the environment already carries. The existing machine-bootstrap migration cases in `tests/test-install.sh` are the guard: with the fix reverted they fail on macOS, which `./scripts/check.sh` must pass on. They pass on Ubuntu and Alpine either way, because those awks accept the newline, so only a macOS run catches a regression.

Stronger guardrails did not fit. Making it impossible by design would mean one wrapper for every multi-line awk substitution, but this is the only call that passes a multi-line value, so the wrapper would serve a single caller. A static check in `./scripts/check.sh` cannot see the bug's shape: whether a `-v` value holds a newline is decided by runtime data, not by the source text. A check that flagged every `awk -v` would also flag the single-line `-v` values in `scripts/install.sh`, `shell/common.sh`, and the fixed call itself, so its message would be false for them.

## How to avoid it

Never pass a multi-line value to `awk -v`; macOS awk rejects the newline. Pass it through `ENVIRON` instead, and run the installer tests on macOS before calling a portability change done.
