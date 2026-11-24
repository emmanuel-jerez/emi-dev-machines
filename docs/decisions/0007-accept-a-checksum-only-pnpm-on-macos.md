# 0007. Accept a checksum-only pnpm install on macOS

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #3; `.agents/skills/emi-dev-machines/rules/security-env.md` (package repositories and signing keys) and `docs/reference.md` "Standalone pnpm"
- **Area:** `scripts/lib/common.sh`

## Context

The security rules require a downloaded macOS binary to have its Apple code signature and expected Developer Team ID verified, not only its checksum, as the installers do for Claude Code. pnpm does not sign its macOS builds with a Developer ID: the arm64 binary has only an ad-hoc signature with no Team ID, and the x64 binary is unsigned. Review of the standalone pnpm install found the rule unaddressed.

## Decision

On macOS, the pinned SHA-256 is the only check for pnpm, and `docs/reference.md` records the exception and its reason. For any vendor that ships no Developer ID signature, keep the checksum pin and document the exception rather than adding a `codesign` check that proves nothing the checksum does not.

## Rejected alternatives

- **Install Homebrew's pnpm on macOS:** not the install method the owner asked for.
- **Drop pnpm from the macOS installer.**

## Revisit when

pnpm starts signing its macOS builds with a Developer ID; then add the Team ID check.
