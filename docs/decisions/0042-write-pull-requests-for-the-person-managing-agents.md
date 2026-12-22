# 0042. Write pull requests for the person managing agents

- **Status:** Active, amended by [0062](0062-record-what-the-request-covers-in-each-task-pull-request.md): task pull requests always include the technical details section
- **Date:** 2026-12-07
- **Decided by:** the owner
- **Where:** `skills/mr-pr-description/SKILL.md`'s "Who reads it" and
  template, `.github/pull_request_template.md`,
  `.agents/skills/emi-dev-machines/rules/git.md`, and the integration pull
  request that `skills/git-proceed/scripts/integration-branch.mjs` writes
- **Area:** `skills/mr-pr-description/SKILL.md`,
  `.github/pull_request_template.md`

## Context

Pull requests were written for a reviewer who reads code. The person who
actually reads them and decides whether to merge manages agents and is not a
developer. The integration pull request was the clearest case: its title was
`Integration: integration/<date>-<n> (1 change)`, which also became the
commit subject on `main`, and its body repeated the same boilerplate every
time without saying what the bundle changed.

## Decision

- **Audience everywhere:** every pull request on a bootstrapped machine is
  written for a non-developer who manages agents and answers four questions:
  what changes for them, whether it is safe to merge, what they must decide,
  and what they must do. A repository's own pull request rules or template
  override this, as they already override the format.
- **Plain language:** titles say the outcome in everyday words; sections leave
  out commit hashes, code names, and jargon the reader need not act on;
  verification says what was proven, then names the command.
- **"What needs your decision"** replaces "Where a reviewer should look": only
  the reader's choices, each with a recommendation.
- **Developer detail is kept, folded away:** an optional collapsed
  `## Technical details` section holds what a later agent needs.
- **`Before merge:` and `After merge:`** are steps a non-developer can follow.
- **Integration pull request:** its title is `Integration: <summary>`, where an
  agent writes the summary with `integration-branch summary` after each merge
  and the newest wins; without one, the title is the first task's title plus a
  count. The body lists each task's own short version and collects each
  task's decisions.

## Rejected alternatives

- **Drop the `Integration:` prefix:** `gh-agent pr list` returns only titles,
  so the prefix is the only cheap way to find integration pull requests;
  without it the tool would open every pull request, about a second each, on
  every run. The owner chose to keep it. It also tells the reader which pull
  request is the bundle to merge.
- **Have the tool join task titles mechanically for the summary:** it needs no
  agent step, but reads poorly beyond two changes. It stays only as the
  fallback.
- **Leave developer detail out entirely:** later agents would lose facts such
  as the commit that was tested.

## Revisit when

`gh-agent pr list` reports branch names, or the owner finds the plain-language
descriptions hide something they need.
