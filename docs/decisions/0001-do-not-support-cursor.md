# 0001. Do not support Cursor

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** initial import (commit 0fb256d, no PR); `AGENTS.md` "Safety Defaults" and `.agents/skills/emi-dev-machines/rules/docs.md`

## Context

The bootstrap installs agent configuration and skills for the clients it supports. Cursor assets had been part of the project before the import; the guidance calls them "no longer supported".

## Decision

The bootstrap supports Claude Code and Codex only. It ships no Cursor settings, rules, or skills, and it leaves any existing user-owned Cursor configuration untouched. Do not reintroduce Cursor assets, and do not describe removed Cursor behavior as current support. `scripts/check.sh` and the installers' repository validation (`validate_repository` in `scripts/lib/common.sh`) fail when a `cursor/` directory exists in the repository.

## Rejected alternatives

- None recorded.

## Revisit when

The owner asks for Cursor support.
