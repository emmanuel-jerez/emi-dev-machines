# 0019. Keep Claude Code's sandbox out of the settings seed

- **Status:** Active
- **Date:** 2026-11-13
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #9; `.agents/skills/emi-dev-machines/rules/security-env.md`,
  "Keep Claude Code's sandbox out of the settings seed"
- **Area:** `claude/config/settings.json`

## Context

Deny rules do not stop reads by interpreters, globs, or `bash -c`, so a
filesystem sandbox was the obvious stronger layer for the machine-wide
settings seed.

## Decision

The settings seed does not enable Claude Code's sandbox. A project can opt in
in its own `.claude/settings.json` with concrete paths, as `docs/reference.md`
shows; that per-project opt-in is the supported use.

## Rejected alternatives

- **A filesystem sandbox in the seed:** on Linux it enforces only concrete
  paths, not glob rules such as `//**/.env`, so it does not close the
  interpreter gap. With filesystem isolation on, `pnpm add` failed even with
  every pnpm folder made writable, and piped `gh-agent` calls lost the BWS
  token.

## Revisit when

The sandbox enforces glob paths on Linux and works with `pnpm add` and
gh-agent's BWS token lookup.
