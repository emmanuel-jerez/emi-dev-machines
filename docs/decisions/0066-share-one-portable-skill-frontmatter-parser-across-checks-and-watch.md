# 0066. Share one portable skill frontmatter parser across checks and watch

- **Status:** Active
- **Date:** 2026-12-23
- **Decided by:** the implementer, under the owner's pull-request review iterator delegation
- **Where:** `scripts/lib/skill-frontmatter.sh`; `.agents/skills/emi-dev-machines/rules/verification.md` "Shared parser" and "Pattern examples"
- **Area:** `scripts/lib/skill-frontmatter.sh`, `scripts/check.sh`, `scripts/watch-install.sh`, `tests/test-install.sh`

## Context

Enforcing the 1,024-character skill description limit ([0065](0065-restore-codex-skill-descriptions-and-cap-skill-description-length.md)) while also verifying Codex's rendered `find-docs` description in `scripts/watch-install.sh` initially led to separate YAML frontmatter readers in `scripts/check.sh` (AWK), `scripts/watch-install.sh` (Python), and `tests/test-install.sh` (Python). Those readers diverged on multi-paragraph folded (`>-`) descriptions, where Codex collapses runs of whitespace (including newlines) to single spaces, while `scripts/check.sh`'s boundary self-tests ran on dummy input detached from the real skill loop.

## Decision

Place one portable `LC_ALL=C awk` YAML frontmatter `description:` reader in `scripts/lib/skill-frontmatter.sh` exposing a single `skill_description [max_chars]` function (default 1024) that validates the raw decoded YAML Unicode character count and prints the Codex-normalized single-line description. Source it from `scripts/check.sh`, `scripts/watch-install.sh`, and `tests/test-install.sh`, keep the `jq`-based Codex prompt adapter thin inside `scripts/watch-install.sh`, and route every `skills/*/SKILL.md` file directly through `checked_read` in `scripts/check.sh` so boundary and format examples cannot be detached from real validation.

## Rejected alternatives

- **Two-entry-point library (`skill_description [--max-chars N] [--collapse]` plus `verify_skill_prompt`):** splits option flags unnecessarily and pulls `jq`-dependent prompt matching into the dependency-free portable shell helper.
- **Generic multi-field, multi-encoding frontmatter reader (`fm_read [-f FIELD] [-F raw|folded|collapsed|tsv]`):** adds speculative options and formats no caller needs.
- **Keep separate AWK and Python readers in each script:** violates "Shared parser", requires Python in test helpers that otherwise run on minimal Alpine containers, and already caused paragraph-folding drift.

## Revisit when

Skills add frontmatter fields that multiple scripts must parse, or Codex changes how it normalizes or truncates skill descriptions.
