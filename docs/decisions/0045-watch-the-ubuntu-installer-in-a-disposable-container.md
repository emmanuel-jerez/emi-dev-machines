# 0045. Watch the Ubuntu installer in a disposable container

- **Status:** Active
- **Date:** 2026-12-11
- **Decided by:** the owner, approving the installer watch and the exception for Docker
- **Where:** [Installer watch PR](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Atest%2Fwatch-ubuntu-install), [Safety Defaults](../../AGENTS.md#safety-defaults) and [Installer watch](../../.agents/skills/emi-dev-machines/rules/verification.md#installer-watch)
- **Area:** `scripts/watch-install.sh`, `scripts/install.sh`, `scripts/install-macos.sh`, `scripts/lib/`, `.agents/skills/emi-dev-machines/rules/verification.md`

## Context

Temporary homes can exercise migrations quickly. Stubs cannot establish that real packages download, signatures verify or a new shell can run the tools. Testing on the owner's machine puts existing settings and credentials at risk.

## Decision

Keep the fixtures and require the owner-session agent to watch installer changes on a clean Ubuntu machine in Docker. Only this container may run the real installer during verification. Use committed inputs, no secrets and no host mounts. Exercise a fresh install, an unchanged reinstall and a reinstall with user settings. Record any one-change waiver from the owner in the pull request.

## Rejected alternatives

- Run on the host. Backups cannot undo every system change.
- Rely on fixtures alone. They cannot show the result a new user receives.

## Revisit when

A disposable runner can also exercise the remaining platform, service or sign-in steps safely.
