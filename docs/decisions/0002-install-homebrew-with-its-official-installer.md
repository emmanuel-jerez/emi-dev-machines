# 0002. Install Homebrew with its official installer, downloaded to a file

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** initial import (commit 0fb256d, no PR); `AGENTS.md` "Safety Defaults"
- **Area:** `scripts/install-macos.sh`

## Context

The bootstrap requires every remote artifact to have an intentional source, version, and integrity check, and never pipes downloaded content into a shell. Homebrew has no version-pinned, signed artifact that stays valid: brew updates itself the first time it runs, and its official installer is the only supported install path.

## Decision

Homebrew on macOS is the standing exception to pinning. When `brew` is not found, the macOS installer downloads Homebrew's official installer to a file and runs it with `NONINTERACTIVE=1`, never piping it into a shell, and only when Homebrew is absent. The step is privileged and may prompt once for the sudo password.

## Rejected alternatives

- **Install a pinned Homebrew `.pkg`:** brew updates itself on first run, so a pinned package would be stale immediately and pinning buys nothing.
- **Pipe the official installer into a shell:** forbidden by the repository's remote-artifact rule; running it from a file puts the script that executes on disk first.

## Revisit when

Homebrew publishes an artifact that can be pinned and verified and stays valid, or the owner prefers Homebrew to be a manual prerequisite again.
