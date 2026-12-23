# 0064. Use default verbosity for Codex

- **Status:** Active
- **Date:** 2026-12-23
- **Decided by:** the owner
- **Where:** `docs/reference.md`, the Codex CLI section
- **Area:** `scripts/lib/common.sh`, `tests/test-install.sh`, `scripts/watch-install.sh`, `docs/reference.md`

## Context

The Codex configuration seed set `model_verbosity = "low"` and forced it on every full reinstall. The owner asked to leave both Claude Code ([0061](0061-use-default-output-style-for-claude-code.md)) and Codex on their out-of-the-box verbosity defaults. Unlike Claude Code, Codex has no `"default"` value for `model_verbosity` (only `"low"`, `"medium"`, or `"high"`): omitting the key uses the selected model or preset default. In Codex 0.180.0's cached model catalog, all 13 models currently default to `low`, so unsetting the key keeps current behavior unchanged while letting future models pick their own defaults.

## Decision

Omit `model_verbosity` from the fresh `~/.codex/config.toml` seed and strip any supported top-level `model_verbosity` assignment on every full install on Ubuntu and macOS, with a backup when the file changes. Table-scoped `model_verbosity` entries such as profiles stay untouched, and files with unsupported TOML syntax continue to be skipped with a warning.

## Rejected alternatives

- **Remove only `model_verbosity = "low"` on reinstall:** treats an intentional `"low"` differently from `"medium"` or `"high"` and cannot guarantee out-of-the-box defaults after reinstall, diverging from [0061](0061-use-default-output-style-for-claude-code.md).
- **Stop managing `model_verbosity` on reinstall:** leaves existing bootstrapped machines stuck on the legacy `model_verbosity = "low"` override.
- **Set `model_verbosity = "medium"`:** imposes a non-default override when the owner wants each model's built-in default.

## Revisit when

The owner wants a specific Codex verbosity override across machines, or wants top-level `model_verbosity` to become user-owned after existing machines have migrated off `"low"`.
