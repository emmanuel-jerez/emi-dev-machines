# 0044. Shared precedence changed project decisions and cleanup

- **Found:** 2026-12-12, review of PR #35
- **Fixed in:** [Integration review corrections](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Afix%2Falign-shared-workflows)
- **Area:** `agents/config/AGENTS.md`, `skills/records/SKILL.md`, `skills/git-proceed/SKILL.md`, `.agents/skills/emi-dev-machines/rules/security-env.md`
- **Rule:** [Documentation](../../.agents/skills/emi-dev-machines/rules/docs.md) "Precedence", [Records](../../skills/records/SKILL.md) "Decision status" and [Git](../../skills/git-proceed/SKILL.md) "Step 16 · Cleanup"
- **Class:** [Guidance that disagrees on a boundary case](classes.md#guidance-that-disagrees-on-a-boundary-case)

## Symptom

Following shared instructions would reopen delegated league decisions and allow force-removing worktrees this project protects.

## Cause

Changing which instruction wins made two old defaults override project policy. Reviewing each skill alone missed the change in outcome.

## Fix

Respect standing delegation (D0058) and leave refused worktree removals to the owner. Review the same task under both policies because a text check cannot judge authority.
