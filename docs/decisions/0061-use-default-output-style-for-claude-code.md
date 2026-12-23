# 0061. Use default output style for Claude Code

- **Status:** Active
- **Date:** 2026-12-22
- **Decided by:** the owner
- **Where:** `docs/reference.md`, the `~/.claude/settings.json` entry
- **Area:** `claude/config/settings.json`, `scripts/check.sh`, `tests/test-install.sh`, `docs/reference.md`

## Context

The shared Claude Code settings seed set `"outputStyle": "Concise"`, so every Ubuntu and macOS machine installed with this bootstrap ran Claude Code in Concise mode and reset it back to Concise on every full reinstall. The owner asked to change the output style from Concise to Default for all Claude agents.

## Decision

The shared Claude Code settings seed sets `"outputStyle": "default"`, which matches Claude Code's built-in `default` style name and is enforced on both Ubuntu and macOS on every full install. Because `install_claude_settings` merges seed scalar values over existing keys, setting `"outputStyle": "default"` actively switches existing machines that previously installed `"Concise"` back to `"default"` on reinstall, with a backup.

## Rejected alternatives

- **Remove `outputStyle` from the seed:** `install_claude_settings` preserves user-only keys when merging into an existing `~/.claude/settings.json`, so omitting `outputStyle` would leave existing machines stuck on `"Concise"` after reinstalling.
- **Set `"outputStyle": "Default"` (capitalized):** Claude Code's built-in default style name is lowercase `default` (as documented in `/output-style` and written by Claude Code to local settings), and Claude Code echoes the exact string from settings.

## Revisit when

The owner wants a different default Claude Code output style across machines, or wants `outputStyle` to become user-owned after all existing machines have migrated off `"Concise"`.
