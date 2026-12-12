# 0045. A copied heading let a duplicate section pass

- **Found:** 2026-12-12, review of PR #35
- **Fixed in:** [Integration review corrections](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Afix%2Falign-shared-workflows)
- **Area:** `scripts/check.sh`, `agents/config/AGENTS.md`, `claude/config/CLAUDE.md`
- **Rule:** [Verification](../../.agents/skills/emi-dev-machines/rules/verification.md) "Pattern examples"
- **Class:** [Restated rule in a dependent file](classes.md#restated-rule-in-a-dependent-file)

## Symptom

The check accepted a copy of the shared PR heading in Claude’s instructions.

## Cause

The search and its example both used the obsolete MR/PR heading. They agreed even after the shared heading changed.

## Fix

Read the shared top-level headings directly and compare whole lines. Renaming a section now updates the check automatically. Review still catches paraphrases.
