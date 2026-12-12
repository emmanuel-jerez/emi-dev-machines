# 0053. Check commits through a tracked opt-in Git hook

- **Status:** Proposed
- **Date:** 2026-12-11
- **Decided by:** the implementer, pending owner confirmation of how each clone enables the hook
- **Where:** Alignment plan step 4.2, [Project Hooks](../reference.md#project-hooks)
- **Area:** `.githooks/`, `scripts/check.sh`, `docs/reference.md`

## Context

The [owner chose a tracked pre-commit check](0054-route-topics-from-the-entry-and-run-checks-before-commits.md) in addition to the Stop hook. This project has no package installation step to activate Git hooks. A machine installer can run in a checkout with its own hooks.

## Decision

Let the clone owner set the relative hooks path locally. Git then runs the version checked out in each worktree. Leave the existing hook setup to its owner where the clone already has one. Run the normal checks on the working tree and show failures and waits for the machine's slot. The Stop hook still checks after edits that have no commit.

## Rejected alternatives

- **Set the path during installation.** This could silently disable an existing hook and would miss clones used only for development.
- **Copy the hook into the Git directory.** The copy would age independently of the tracked check.

## Revisit when

The repository has a setup step specifically for contributors or measurements justify a different way to share check results.
