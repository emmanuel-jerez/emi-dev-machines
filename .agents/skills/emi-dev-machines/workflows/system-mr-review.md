# System pull-request review

Use this workflow for each review in the pull-request review iterator. The
review is the shared `code-review` skill, run by the implementation agent from
the implementation worktree. Its Standards and Spec sub-agents are the fresh,
independent reviewers. This workflow supplies the skill's inputs and the safety
limits its sub-agents need in this repository.

## Setup

1. Record the pull-request number and URL, title, description, source branch,
   target branch, and latest source commit.
2. Fetch origin and confirm the implementation worktree's `HEAD` matches the
   fetched source branch tip. Push first if it does not.
3. Give both sub-agents these limits in their prompts. They are read-only:
   Do not create, update, or remove worktrees.
   Do not checkout, reset, or edit files.
   Do not run installer or prerequisite scripts, privileged commands, BWS, or
   gh-agent; those can mutate the host, act on GitHub, or expose credentials
   and are not needed for a source review.

## Inputs

Run the `code-review` skill with these inputs:

- **Fixed point**: `origin/<target_branch>`.
- **Spec**: found the way the skill's own lookup order describes. Resolve issue
  and pull-request references through `docs/agents/issue-tracker.md`. For the
  path argument, write the originating request (the task as the user gave it,
  or the saved plan item it implements) to a file outside the repository and
  pass that path. After a narrowing, add the pull request's
  `## What was broken out` list to that file so the Spec axis can tell
  deliberate gaps from missing requirements. The pull-request description is
  the implementation agent's own account of the change, not the spec.
- **Both reviewers**: Include "Assume good faith" from the repository's
  [Working results](../../../../agents/config/AGENTS.md#working-results)
  in both briefs, including when the installed instructions are older.
- **Suite result**: the `./scripts/check.sh` result for this source commit, as the
  shared instructions' "Full test suites" section describes.
- **Decision log**: the file mr-review-loop.md describes, given to both
  sub-agents, headed as the implementation agent's decisions rather than the
  user's.
- **Standards sources**: AGENTS.md, CLAUDE.md,
  .agents/skills/emi-dev-machines/SKILL.md, the files under
  .agents/skills/emi-dev-machines/rules/, and the records AGENTS.md and those
  rules cite in docs/decisions/ and docs/bugs/, in addition to anything else the skill
  finds.

## Output

Keep the `code-review` report exactly as that skill defines it, with each
finding labelled **Issue**, **Stale**, or **Note** as the Issues and notes
section of mr-review-loop.md defines them. Add one verdict per axis, so the
axes stay separate:

    Standards verdict: ACTIONABLE_FEEDBACK or NO_ACTIONABLE_FEEDBACK
    Spec verdict: ACTIONABLE_FEEDBACK or NO_ACTIONABLE_FEEDBACK

An axis is ACTIONABLE_FEEDBACK when it reports at least one issue, and
NO_ACTIONABLE_FEEDBACK when it reports only stale documentation, notes, or
nothing. The review is ACTIONABLE_FEEDBACK when either axis is, and
NO_ACTIONABLE_FEEDBACK only when both are.
