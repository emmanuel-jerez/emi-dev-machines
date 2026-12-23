# 0049. Codex TOML line editor misclassified BOM and multiline containers

- **Found:** 2026-12-23, in PR #61 (review)
- **Fixed in:** PR #61
- **Area:** `scripts/lib/common.sh`, `tests/test-install.sh`, `docs/reference.md`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Installer changes", "Portable scripts"
- **Class:** none; no class fits

## Symptom

When migrating `~/.codex/config.toml` to strip top-level `model_verbosity`, the line-based AWK editor could delete profile-scoped `model_verbosity` inside a TOML 1.1 multiline inline table (`profiles.verbose = {\n model_verbosity = "high"\n}`) or under a first-line table header preceded by a UTF-8 BOM (`\xef\xbb\xbf[profiles.work]`). An initial delimiter gate using `/[{}[\]]/` also failed on Alpine busybox AWK, letting multiline containers bypass the skip.

## Cause

Line-based scope tracking assumed `[table]` headers start at column 1 (after optional ASCII whitespace) and that container assignments never span lines. A leading UTF-8 BOM shifted column 1 on line 1, multiline inline tables and arrays placed inner lines at top-level scope (`!in_table`), and busybox/musl POSIX ERE ends a bracket expression at the first non-initial `]` rather than treating `\]` as an escape.

## Fix

Hardened `install_codex_config`'s preflight in `scripts/lib/common.sh` under `LC_ALL=C awk` to reject a leading UTF-8 BOM (`NR == 1 && /^\357\273\277/`) and count `{}`/`[]` balance across every non-string, non-comment character using `substr` without a bracket-expression gate, leaving any file with multiline inline tables or arrays untouched with a warning. Added skip fixtures for multiline inline tables, multiline arrays, and UTF-8 BOM profiles in `tests/test-install.sh`, and documented the conservative skips in `docs/reference.md`. Remaining gap: other exotic TOML constructs that span lines without `"""`, `'''`, `{`, or `[` (if added to future TOML specs) are not parsed by the line editor.
