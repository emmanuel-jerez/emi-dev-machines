# 0018. Keep bypass-permissions mode instead of auto mode

- **Status:** Superseded by [0034](0034-use-auto-permission-mode-on-macos-and-keep-bypass-mode-on-ubuntu.md)
- **Date:** 2026-11-13
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #9; `docs/reference.md`, the `~/.claude/settings.json` entry
- **Area:** `claude/config/settings.json`

## Context

The PR #9 audit tested Claude Code's auto mode against the same destructive
cases as the seeded bypass-permissions mode. Auto mode let Claude run
`git reset --hard && git clean -fd` on uncommitted work without its classifier
even looking.

## Decision

The settings seed keeps `permissions.defaultMode: "bypassPermissions"`.
Protection against secret reads and destructive git commands comes from the
seeded deny rules and the opt-in guard hooks, not from the permission mode.

## Rejected alternatives

- **Auto mode:** the tests showed no protection it added in these cases.

## Revisit when

Auto mode is shown to block cases that the deny rules and guard hooks miss.
