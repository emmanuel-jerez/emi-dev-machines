# 0034. Use auto permission mode on macOS and keep bypass mode on Ubuntu

- **Status:** Active
- **Date:** 2026-11-24
- **Decided by:** the owner
- **Where:** PR #20; `docs/reference.md`, the `~/.claude/settings.json` entry
- **Area:** `claude/config/settings.json`, `claude/config/settings.macos.json`, `scripts/install-macos.sh`

## Context

The shared Claude Code settings seed set `permissions.defaultMode` to `bypassPermissions` on every machine, after a PR #9 audit found auto mode let `git reset --hard && git clean -fd` run without its classifier looking. The owner runs auto mode on their Mac and asked for macOS machines to keep it, enforced on every full install.

## Decision

The shared seed keeps `bypassPermissions` and `skipDangerousModePermissionPrompt: true`, so Ubuntu is unchanged. The macOS installer merges `claude/config/settings.macos.json` over the seed: `permissions.defaultMode: "auto"` and `skipDangerousModePermissionPrompt: false`. Like every managed value, the overlay wins on every full install, so a Mac switched to bypass mode is set back to auto. The merge needs node, so on macOS the settings step runs after fnm's Node is installed. The seeded deny rules and the opt-in guard hooks remain the protection against secret reads and destructive git commands in both modes.

## Rejected alternatives

- **Auto mode on both platforms:** the owner asked for macOS only.
- **Set auto mode only on a fresh Mac and leave an existing value alone:** the owner chose to enforce it.
- **A complete macOS copy of the settings seed:** two copies of the deny rules and hooks would drift; the overlay holds only what differs.

## Revisit when

The owner wants another mode on either platform, or auto mode is shown to block cases that the deny rules and guard hooks miss, which would argue for it on Ubuntu too.
