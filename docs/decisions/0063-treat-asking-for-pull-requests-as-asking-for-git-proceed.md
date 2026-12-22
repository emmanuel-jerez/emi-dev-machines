# 0063. Treat asking for pull requests as asking for Git Proceed

- **Status:** Active, amends [0024](0024-run-all-pr-work-through-git-proceed.md) and [0060](0060-carry-git-proceed-through-the-agreed-work.md)
- **Date:** 2026-12-22
- **Decided by:** the owner: "git proceed is essentially a 'create pr' workflow. so saying either git proceed or 'create pr/s' should invoke". The implementer proposed that a request for one part covers only that part, following 0060's narrower instructions, and the owner confirmed it
- **Where:** PR #60, [Git Proceed](../../skills/git-proceed/SKILL.md#activation) "Explicit request", described in [Maintaining Bootstrap Changes](../reference.md#maintaining-bootstrap-changes)
- **Area:** `skills/git-proceed/SKILL.md`

## Context

[0024](0024-run-all-pr-work-through-git-proceed.md) already runs all pull request work through the skill. [0060](0060-carry-git-proceed-through-the-agreed-work.md) lets an explicit Git Proceed request cover publishing every approved part. It did not say whether "create PRs" was such a request, so an agent could run the workflow and still ask again before publishing the next part.

## Decision

Asking to create one or more pull requests, in any wording, is an explicit Git Proceed request and gives the same consent. It covers the work the owner asked for with it, so a pull request requested for one part does not cover the others.

## Rejected alternatives

- **Require the words Git Proceed:** the owner would have to name the skill to get what asking for pull requests already means.
- **Let a pull request requested for one part cover the rest of the work:** the owner may want to see that part before anything else is published.

## Revisit when

Agents publish more than the owner meant by "create a PR", or the owner wants the two requests to differ.
