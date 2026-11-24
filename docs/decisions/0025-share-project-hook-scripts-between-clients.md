# 0025. Run the same project hook scripts for Claude Code and Codex

- **Status:** Active
- **Date:** 2026-11-19
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #13; `AGENTS.md` "Repository Layout For Agents"; `.agents/skills/emi-dev-machines/rules/verification.md`; described in `docs/reference.md` "Project Hooks"
- **Area:** `hooks/project/`, `hooks/git-guard.mjs`, `.codex/hooks.json`, `.claude/settings.json`

## Context

This repository's Git guard and check hooks ran only for Claude Code: the
guard lived in `claude/hooks/`, the check scripts in `.claude/hooks/`, and the
scripts found the repository through `CLAUDE_PROJECT_DIR`. Codex sessions
opened here had neither.

## Decision

Both clients call one set of scripts. The Git guard lives in `hooks/` and the
`SessionStart` and `Stop` check scripts in `hooks/project/`. Each script finds
the repository from its own location, so it needs no client-specific
variable; `.codex/hooks.json` resolves the scripts through
`git rev-parse --show-toplevel`, and `.claude/settings.json` through
`$CLAUDE_PROJECT_DIR`. Both configurations are per-project opt-ins checked
into this repository, not user-global hooks, and Codex needs the project's
hooks trusted with `/hooks`. The baseline state files keep their
`claude-check-baseline-` name so resumed Claude Code sessions keep their
baseline.

## Rejected alternatives

- **Separate copies per client:** `rules/docs.md` asks for client-neutral
  assets without manually maintained client-specific copies, which drift.
- **Rename the state files to a client-neutral prefix:** resumed Claude Code
  sessions would lose the baseline they recorded under the old name.

## Revisit when

A client's hook payload or project discovery stops matching the other's, or
T3's hook behavior, unverified in PR #13, turns out to differ.
