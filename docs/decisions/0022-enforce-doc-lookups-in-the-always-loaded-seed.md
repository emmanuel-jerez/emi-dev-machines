# 0022. Enforce documentation lookups through the always-loaded seed

- **Status:** Active
- **Date:** 2026-11-18
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #10 and PR #11; `agents/config/AGENTS.md` "Software documentation lookups"; explained in `docs/reference.md` "Imported Engineering Skills"
- **Area:** `agents/config/AGENTS.md`, `skills/find-docs/SKILL.md`

## Context

Agents skipped `find-docs` when a question read as conceptual (PR #10) and
when they were writing code rather than answering a question (PR #11), even
though the skill's description said to use it even when confident. The
lookup rule needed a place that applies however the task reads.

## Decision

The shared instruction seed, which every agent loads at session start, holds a
"Software documentation lookups" rule covering every software question and
all code work (writing, changing, scaffolding, configuring, migrating,
debugging, reviewing). It points to `find-docs`' "Source order" and "Before
writing code" sections by heading rather than restating them. Enforcement is
written guidance only.

## Rejected alternatives

- **Rely on the skill description alone:** a description only helps once the
  agent decides the skill applies; the seed applies regardless.
- **A hook that blocks edits without a lookup:** repository policy keeps agent
  hooks disabled in user-global configuration apart from the npm guard, and a
  hook cannot tell whether an edit depends on a library API.
- **Make the skill longer if agents still skip lookups:** PR #11 names a more
  forceful seed rule as the next step instead.

## Revisit when

Real sessions show agents still skipping the lookup or not naming their
sources despite the seed rule.
