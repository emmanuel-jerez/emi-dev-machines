# 0027. Keep record IDs out of installed files

- **Status:** Proposed (not yet confirmed by the owner)
- **Date:** 2026-11-24
- **Decided by:** the implementer, not yet confirmed by the owner
- **Where:** PR #16; `AGENTS.md` "Decision And Bug Records"
- **Area:** `scripts/check.sh`, `agents/config/AGENTS.md`, `claude/config/CLAUDE.md`, `skills/`, `shell/`

## Context

The installer copies the seeds, `skills/`, `hooks/*.mjs`, `shell/`, `bin/`, and `codex/` onto every machine, where they serve every repository. This repository's records stay here. A record ID such as `D0005` in an installed file would point at nothing on a machine, or at an unrelated record in whatever repository the agent is working in.

## Decision

Installed files never cite this repository's record IDs; the rule and its reason are written out in full there. `scripts/check.sh` fails when one does. The `records` skill is exempt, because its IDs are format examples and its tool's tests use fixture IDs. The check's path list mirrors what `scripts/lib/common.sh` copies and must be kept in step with it.

## Rejected alternatives

- **Ship the records with the installed files:** they describe this repository's history, not the target repository's, so they would mislead there.
- **Strip IDs at install time:** a second transformation step to maintain, and the source would still read differently from what agents load.

## Revisit when

The installer gains a way to install files with this repository's history attached, or the check's path list drifts from the installer's.
