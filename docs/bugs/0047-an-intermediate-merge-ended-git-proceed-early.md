# 0047. An intermediate merge ended Git Proceed early

- **Found:** 2026-12-13, reported by the owner
- **Fixed in:** PR #57
- **Area:** `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`
- **Rule:** [Shared instructions](../../agents/config/AGENTS.md) "Continuing work", [Git Proceed](../../skills/git-proceed/SKILL.md) "Explicit request", "Continuing Git Proceed", "Publication consent", "Request scope", "Request line" and "Recorded request", [Documentation rules](../../.agents/skills/emi-dev-machines/rules/docs.md) "Approval boundaries"
- **Class:** [Guidance that disagrees on a boundary case](classes.md#guidance-that-disagrees-on-a-boundary-case)

## Symptom

After "Git proceed with all" on an agreed roadmap, the owner merged the roadmap pull request, said "Merged. Proceed with work" and answered rule questions. The agent stopped at a local implementation commit.

## Cause

Coding approval lasted through completion, but Git Proceed described one pull request at a time. The agent treated the first merge as the end of publication consent and looked only at the latest reply for a new request.

## Fix

The shared instructions route resumed work back to the [scope decision](../decisions/0060-carry-git-proceed-through-the-agreed-work.md) in the skill. Requiring another invocation would repeat the mistake. An agent must still judge whether the original request covered implementation or only the document, and check for later limits. Git history alone cannot answer that question.
