# 0048. Negated assertions in watch-install never failed under set -e

- **Found:** 2026-12-23, in PR #61 (review)
- **Fixed in:** PR #61
- **Area:** `scripts/watch-install.sh`, `scripts/check.sh`, `tests/test-install.sh`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Negated checks under errexit"
- **Class:** none; no class fits

## Symptom

The Ubuntu installer watch passed on a fixture that still contained `model_verbosity = "low"` in `.codex/config.toml`, even though `scripts/watch-install.sh` asserted `! grep -q '^model_verbosity[[:space:]]*=' .codex/config.toml` inside a `bash -se` block.

## Cause

POSIX shells and Bash exempt any pipeline prefixed with `!` from `set -e` (`errexit`). A standalone `! grep -q ...` returns status 1 when `grep` matches, but the shell keeps executing instead of failing the check.

## Fix

Replaced the negated assertions in `scripts/watch-install.sh` with an `assert_codex_default_config` helper that checks top-level `model_verbosity` inside an explicit `if ...; then ... exit 1; fi` branch and verified it fails when `model_verbosity = "low"` is present. Added a `checked_read` AWK guard (`no_standalone_negated`) in `scripts/check.sh` across every shell script in `shell_files` that strips quoted strings before comment removal, preserves pending continuations across blank and comment-only lines, removes POSIX `[[:...:]]` classes before stripping `[[ ... ]]` blocks so internal `||` operands cannot mask a missing error handler, tracks multi-line `if`/`elif`/`while`/`until` conditions across explicit continuations (`&&`, `||`, `|`, `\`, or a bare keyword line), and flags standalone line-leading `!` commands without an outer `||`. Remaining gaps: subshell-wrapped or mid-line chained `!` statements (such as `foo; ! bar`), multi-line `!` commands whose `||` sits on a later line, multi-line `[[ ... ]]` blocks, and commands inside a multi-line `if` split without an operator/backslash continuation are not handled by the line scanner and still depend on exercising the failure case.
