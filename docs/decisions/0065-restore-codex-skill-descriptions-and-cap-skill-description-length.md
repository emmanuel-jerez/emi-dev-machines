# 0065. Restore Codex skill descriptions and cap skill description length

- **Status:** Active
- **Date:** 2026-12-23
- **Decided by:** the owner
- **Where:** `docs/reference.md`, the Codex CLI section; `.agents/skills/emi-dev-machines/rules/verification.md` "Installer changes" and "Skill descriptions"
- **Area:** `scripts/lib/common.sh`, `scripts/lib/skill-frontmatter.sh`, `scripts/check.sh`, `scripts/watch-install.sh`, `tests/test-install.sh`, `skills/`, `agents/config/tools.md`, `docs/reference.md`, `README.md`

## Context

Starting in Codex 0.176.0, Codex enabled `omit_skill_descriptions` by default to keep session prompts shorter and reduce accidental skill triggers. On bootstrapped machines, that caused Codex to receive only skill names and file paths while Claude Code received the full managed skill descriptions from `skills/`. In addition, Codex truncates each skill description past 1,024 characters (matching the Agent Skills specification), which cut `skills/find-docs/SKILL.md` (1,798 characters folded) before its code-work triggers.

## Decision

Deliberately override Codex's `omit_skill_descriptions` default by setting `omit_skill_descriptions = false` under `[features]` in the fresh `~/.codex/config.toml` seed and enforcing both `memories = false` and `omit_skill_descriptions = false` on every full install on Ubuntu and macOS (accepting roughly 6.6 KB of extra prompt context per Codex session across the managed and built-in skills). Preserve top-level dotted `features.*` representation by inserting any missing managed sibling before the first table header, and conservatively skip mixed dotted/table, duplicate, or invalid `features` syntax with a warning. Keep every `skills/*/SKILL.md` frontmatter `description` within 1,024 characters, trim `skills/find-docs/SKILL.md` to fit without dropping its question or code-work triggers, and enforce the 1,024-character limit in `scripts/check.sh`.

## Rejected alternatives

- **Keep Codex's `omit_skill_descriptions = true` default:** saves roughly 6.6 KB per session, but leaves Codex blind to the trigger guidance in shared skills that Claude Code sees.
- **Run `codex features disable omit_skill_descriptions` during install:** runs after `install_codex_config` in installer order, follows symlinks, rewrites permissions to `600`, and can emit dotted `features.*` keys at root that conflict with the installer's line editor, while leaving `memories = false` in AWK anyway.
- **Trim only `skills/find-docs/SKILL.md` without a repository check:** leaves future skill edits free to silently exceed 1,024 characters and get truncated by Codex.

## Revisit when

Codex changes its default skill-discovery mechanism or 1,024-character description cap, or the owner prefers shorter Codex prompts without inline skill descriptions.
