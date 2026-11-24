# 0004. Leave Claude Code and uv updates to their own commands, and drop destroy

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** commit 3c3b0c2 (no PR); `docs/reference.md` "Terminal Update Commands"
- **Area:** `scripts/lib/common.sh`, `docs/reference.md`

## Context

Earlier releases installed `claude-update`, `uv-update`, and `destroy` into `~/.local/bin`. `claude-update` migrated an earlier bootstrap's regular-file Claude launcher to the native versions/symlink layout before running `claude update`; `uv-update` chose between `brew upgrade uv` and `uv self update`; `destroy` purged named packages with `apt purge` or `brew uninstall`.

## Decision

The installers put only `git-proceed`, `codex-update`, `pnpm-update`, and `machine-update` in `~/.local/bin`. Claude Code is updated with `claude update`, and uv with `uv self update` (Ubuntu) or `brew upgrade uv` (macOS). A regular-file Claude launcher from an earlier bootstrap is preserved and not migrated; moving it aside and rerunning the installer switches to the managed layout. The installers neither install nor remove the old commands, so copies on existing machines stay until the user deletes them.

## Rejected alternatives

- None recorded.

## Revisit when

A tool's own updater stops covering what a wrapper did, such as the launcher migration.
