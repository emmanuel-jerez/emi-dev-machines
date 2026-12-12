# 0009. Keep the shared agent instructions in ~/.agents and link Codex to them

- **Status:** Active, amended by [0051](0051-use-one-constitution-across-projects-and-skills.md): the shared constitution governs instruction precedence
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #4; `AGENTS.md` "Safety Defaults" (instruction seeds split by audience) and "Repository Layout For Agents"
- **Area:** `agents/config/AGENTS.md`, `claude/config/CLAUDE.md`, `scripts/lib/common.sh`

## Context

The instructions every agent shares lived in Codex's folder, and Claude Code imported them from there. On a machine whose hand-maintained setup already kept shared rules in `~/.agents/AGENTS.md`, a full install would have switched Claude Code's import to `~/.codex/AGENTS.md`, and Claude Code would silently have stopped loading that machine's own rules. Codex reads global instructions only from `~/.codex/AGENTS.md` (or a non-empty `AGENTS.override.md` beside it), has no import syntax, and follows symlinks.

## Decision

The shared seed installs to `~/.agents/AGENTS.md`, a location no single tool owns. Claude Code's `~/.claude/CLAUDE.md` imports it on its first line, and `~/.codex/AGENTS.md` is a symlink to it, so both agents read one copy. On an existing machine, a regular `~/.codex/AGENTS.md` is backed up and replaced by the link; any symlink there, live or dangling, and any directory are left alone, and the installer says where a symlink points when it is not the shared file. The installer warns while `AGENTS.override.md` exists. A user's own dotfiles link keeps working, at the cost of Codex not reading the shared file until they change it.

## Rejected alternatives

- **Copy the seed to both places:** two copies drift as soon as one is edited by hand.
- **Hard link:** breaks silently once the installer or an editor writes a new copy of the file.
- **Point `CODEX_HOME` at `~/.agents`:** moves all of Codex's config, sessions, and logins.
- **Codex's `model_instructions_file` setting:** replaces Codex's built-in system prompt, the wrong layer for user instructions.
- **Keep the real file in `~/.codex`:** removing Codex would remove the shared rules too.

## Revisit when

Codex gains an import syntax or reads instructions from another location, or the installer stops assuming Codex lives in `~/.codex` (with a custom `CODEX_HOME`, Codex does not read the shared file).
