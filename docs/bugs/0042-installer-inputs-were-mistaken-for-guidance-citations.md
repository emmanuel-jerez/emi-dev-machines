# 0042. Installer inputs were mistaken for guidance citations

- **Found:** 2026-12-11, enabling source references for the shared instructions
- **Fixed in:** Alignment step 4.3, shared instructions
- **Area:** `skills/records/scripts/agent-records.mjs`, `tests/agent-records.test.mjs`, `scripts/check.sh`
- **Rule:** [Verification](../../.agents/skills/emi-dev-machines/rules/verification.md) "Code citations"
- **Class:** [Path identity lost in lookup](classes.md#path-identity-lost-in-lookup)

## Symptom

Enabling source checks reported 64 problems. These included two old citations but also paths to the instruction files that the installer copies.

## Cause

The checker assumed that naming any tagged file meant referring to a specific rule. The same file can be an input to a command.

## Fix

Keep the label requirement for project topic paths. For other documents, check references with labels and leave plain paths alone. Test a copy command, an unquoted argument and a genuine citation together. This avoids teaching the checker each shell command. A bare mention outside the topic folder conveys no rule and cannot be checked as one.
