# 0037. Show the owner unconfirmed decisions in the pull request

- **Status:** Active
- **Date:** 2026-11-30
- **Decided by:** the owner (the section, read from `Decided by`); including choices that have no record, and not counting a merge as confirmation, are the implementer's, not yet confirmed by the owner
- **Where:** PR #23; `skills/mr-pr-description/SKILL.md`, "Target Format"
- **Area:** `skills/mr-pr-description/SKILL.md`, `.github/pull_request_template.md`

## Context

The owner reviews outcomes, not code. Agents decide things the request left open and mark them unconfirmed in a decision record, which the owner does not read. In the fantasy app, nine records held an unconfirmed part while only three had the Proposed status, so a status check misses most.

## Decision

A pull request description lists them under `## Decisions needing your nod`, read from each record's `Decided by` line. A merge does not confirm them.

## Rejected alternatives

- **Treat the merge as confirmation:** a merge click does not show the owner saw the question.
- **List every Proposed record in the repository:** it would repeat old questions on unrelated pull requests.

## Revisit when

Records get a machine-readable field for the unconfirmed part.
