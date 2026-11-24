# 0005. Keep Go on the latest stable release

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the owner
- **Where:** PR #2; `AGENTS.md` "Safety Defaults" and `.agents/skills/emi-dev-machines/rules/security-env.md` (version-pinning exceptions)
- **Area:** `scripts/install.sh`, `scripts/prerequisites.sh`, `scripts/install-macos.sh`

## Context

The Ubuntu installer installed apt's `golang-go`, which is Go 1.22 on Ubuntu 24.04. On a machine that already had Go 1.27.3 in `/usr/local/go`, `/usr/bin` comes first on a typical `PATH`, so plain `go` would have silently dropped to 1.22. The owner asked for the latest Go, always. Every other download in the bootstrap is pinned to a version and a checked-in checksum.

## Decision

Go is the one tool whose version is not pinned. On Ubuntu, `scripts/install.sh` reads the latest stable version from go.dev on every run and replaces an older `/usr/local/go`; the prerequisites script installs the latest Go only when no `go` is on `PATH` and `/usr/local/go` does not exist. On macOS, Homebrew's `go` is installed when missing and `brew upgrade go` runs on every later install, unless the formula is pinned with `brew pin go`. A symlink, a newer release (such as a release candidate), or a non-Go directory at `/usr/local/go` is left alone. After the swap the previous toolchain is deleted rather than backed up, because it can be re-downloaded and is not user configuration. Do not extend this exception to other tools without the owner's request.

## Rejected alternatives

- **Pin a Go version and its archive checksums, as uv and Claude Code are pinned:** stronger reproducibility, but not "latest, always"; every Go release would need a bootstrap change.
- **Keep apt's `golang-go`:** ships an old Go (1.22 on Ubuntu 24.04) that shadows a newer `/usr/local/go` through `/usr/bin`.

## Revisit when

The owner wants a reproducible, pinned Go again. Until then a new Go arrives only when the installer is rerun (`machine-update` does not update it); a dedicated update command was left as a possible follow-up.
