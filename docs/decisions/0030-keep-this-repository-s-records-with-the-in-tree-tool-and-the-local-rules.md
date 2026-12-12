# 0030. Keep this repository's records with the in-tree tool and the local rules as topics

- **Status:** Active, amended by [0043](0043-guard-bug-classes-at-their-source.md), then [0054](0054-route-topics-from-the-entry-and-run-checks-before-commits.md): the project entry routes topics and a Git hook runs the existing check
- **Date:** 2026-11-24
- **Decided by:** the implementer, confirmed by the owner on 2026-12-04; the owner approved adopting records here and backfilling them
- **Where:** PR #16; `AGENTS.md` "Decision And Bug Records"; `.agents/records.json`
- **Area:** `.agents/records.json`, `scripts/check.sh`, `.agents/skills/emi-dev-machines/rules/`

## Context

The owner asked this repository to adopt the records it ships to others and to backfill them from its pull requests. Its guidance already has a router, `.agents/skills/emi-dev-machines/SKILL.md`, that sends tasks to four rules files. It has no Git pre-commit hook, and it hard-wraps Markdown.

## Decision

- `scripts/check.sh` runs `skills/records/scripts/agent-records.mjs check` from the tree, because this repository holds the tool's source.
- The rules files are the topic files, each with an `Applies to` line, and the local skill is the router; the workflows are checked as documents.
- Byte budgets apply to whole files only (`AGENTS.md` 9,000, a rules file 8,000), because a per-bullet budget would measure only a hard-wrapped bullet's first line.
- `agent-records staged` is not wired, since there is no pre-commit hook; the check runs in `./scripts/check.sh` and the agent Stop hook.

## Rejected alternatives

- **Run the installed `agent-records`:** the repository would check itself with whatever version the machine last installed, not the one in the change.
- **Move the rules into `docs/agents/`, the tool's default:** churns every path the router, the reference, and other skills name, for no gain.

## Revisit when

The repository gains a pre-commit hook or CI, or its guidance moves out of the local skill.
