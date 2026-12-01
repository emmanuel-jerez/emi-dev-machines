# 0036. Cap pull request reviews by what a mistake would cost

- **Status:** Active
- **Date:** 2026-11-30
- **Decided by:** the owner (none for docs, one plus a recheck for normal work, two plus one redesign for critical work; stopping on severity; one wording pass); which work falls in each tier, dropping the automatic narrowing, the extra review after a security issue or a rebase that changed behavior, and fixing the last review's issues without another review are the implementer's, not yet confirmed by the owner
- **Where:** PR #23; `skills/git-proceed/SKILL.md`, "Review Depth"; `.agents/skills/emi-dev-machines/workflows/mr-review-loop.md`
- **Area:** `skills/git-proceed/SKILL.md`, `.agents/skills/emi-dev-machines/workflows/mr-review-loop.md`

## Context

The iterator allowed 5 reviews for each of 4 designs in each of 4 rounds, 80 in all, and other repositories had no limit. Review took an estimated 20 to 23 percent of weighted Claude tokens, and pull requests took up to 11 rounds. Late rounds mostly found wording, while later audits with one subject found 18 bugs in merged code of the fantasy app.

## Decision

Reviews are capped by tier, in every repository, in `git-proceed`'s Review Depth. A repository may ask for more. The iterator takes its limit from there and adds only how it handles issues. A change too broad to settle is reported instead of split automatically. Agent guidance installed for every repository is critical, because every agent acts on it; a repository's own guidance is standard, or almost every fantasy app change would be critical.

## Rejected alternatives

- **Review until silence:** late rounds cost more than they find.
- **A tier set by file patterns alone:** tried on the fantasy app's last 40 commits, broad patterns put most of the work in the top tier.
- **Keep narrowing after the redesign:** each narrowing starts the counts over, which is how the limit reached 80.
- **Four lanes with a classifier:** more process than the saving is worth.

## Revisit when

Two bugs in 20 pull requests reach the owner that a third review would plausibly have caught, or the checks that replace review do not arrive.
