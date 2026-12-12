# 0046. New shared guides could skip installation and checks

- **Found:** 2026-12-12, review of PR #35
- **Fixed in:** PR #53
- **Area:** `agents/config/`, `.agents/records.json`, `scripts/lib/common.sh`, `tests/test-install.sh`, `skills/records/`, `tests/agent-records.test.mjs`
- **Rule:** [Documentation](../../.agents/skills/emi-dev-machines/rules/docs.md) "Shared guides" and [Verification](../../.agents/skills/emi-dev-machines/rules/verification.md) "Records lookup" and "Instruction fixtures"
- **Class:** [Restated rule in a dependent file](classes.md#restated-rule-in-a-dependent-file)

## Symptom

In a disposable checkout a new shared guide passed the records check with an untagged rule and was absent from a fresh home. Review also found that removing a guide hid a source citation error and an older lesson.

## Cause

The installer, its fixture and the tag configuration each listed the same four topics. All three could agree while missing a fifth. Expanding a pattern to existing files fixed additions but lost the scope needed to recognize references to deleted files.

## Fix

Use the Markdown files in the shared folder as the set. The installer still checks for missing files named by the entry. A fixture compares the installed copies, and a command test adds a guide with a missing tag and then fixes it. The same pattern recognizes deleted targets in source and record citations. The command test exercises both kinds of citation and checks the fallback lesson. Review the wording of each entry pointer since a filename cannot show when to read the guide.
