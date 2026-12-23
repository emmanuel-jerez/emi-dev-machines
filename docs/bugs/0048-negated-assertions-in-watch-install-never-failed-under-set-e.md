# 0048. Negated assertions in watch-install never failed under set -e

- **Found:** 2026-12-23, in PR #61 (review)
- **Fixed in:** PR #61
- **Area:** `scripts/watch-install.sh`, `tests/test-install.sh`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Negated checks under errexit"
- **Class:** none; no class fits

## Symptom

A standalone `! grep -q '^model_verbosity[[:space:]]*=' .codex/config.toml` assertion in `scripts/watch-install.sh`'s `bash -se` block would have passed silently even if `model_verbosity = "low"` remained in `.codex/config.toml` (reproduced directly under `bash -se`).

## Cause

POSIX shells and Bash exempt any pipeline prefixed with `!` from `set -e` (`errexit`). A standalone `! grep -q ...` returns status 1 when `grep` matches, but the shell keeps executing instead of failing the check.

## Fix

Replaced the negated assertions in `scripts/watch-install.sh` with an `assert_codex_default_config` helper using an explicit `if ...; then ... exit 1; fi` branch, and added a behavioral regression test in `tests/test-install.sh` that extracts `assert_codex_default_config` from `scripts/watch-install.sh` and runs it under `bash -se` on failing (`model_verbosity = "low"` present, or `memories = true`) and passing (top-level absent, profile-scoped verbosity present) configs. A static line scanner in `scripts/check.sh` was tried and rejected because line-based AWK scanning cannot reliably distinguish Bash grammar such as `[^[:alnum:]]` inside `[[ ... ]]`, `{ ... || ...; }` groups, heredocs, and valid early-return `! cmd && return 0` idioms without a full Bash parser. Remaining gap: negated assertions added to other `set -e` scripts rely on review and exercising their failing case under `bash -se`.
