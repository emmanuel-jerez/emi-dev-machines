# 0033. Allow fnm to install Node without a checksum on both platforms

- **Status:** Active
- **Date:** 2026-11-24
- **Decided by:** the owner
- **Where:** PR #20; `AGENTS.md` "Safety Defaults" and `.agents/skills/emi-dev-machines/rules/security-env.md` (version-pinning exceptions)
- **Area:** `scripts/lib/common.sh`

## Context

Remote artifacts need an intentional source, version, and integrity check. fnm downloads Node from nodejs.org over HTTPS without checking the archive's checksum. Until now that gap was an Ubuntu-only exception; macOS used nvm, which checks each Node download against the release's `SHASUMS256.txt`. Moving macOS to fnm (see the fnm decision) widens the gap to macOS, and the exception says it may not be extended without the owner's request. The owner was asked and accepted it.

## Decision

Node from fnm is an owner-approved exception to integrity checking on both platforms, next to Homebrew and Go. fnm itself stays verified: Ubuntu pins its release zip by SHA-256, and macOS installs it from Homebrew, which verifies its bottles. The gap is documented, not hidden, in `AGENTS.md`, the security rules, `docs/reference.md`, and the README. Do not extend the exception to other tools without the owner's request.

## Rejected alternatives

- **Keep nvm on macOS for its checksum check:** the owner chose fnm on both platforms.
- **Verify the Node archive in the installer after fnm downloads it:** it would mean fetching and matching nodejs.org's checksum list against fnm's install layout, a second download path the owner did not ask for.

## Revisit when

fnm verifies the Node archives it downloads, or the owner withdraws the exception.
