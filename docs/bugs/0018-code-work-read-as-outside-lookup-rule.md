# 0018. Agent built against a new framework version with no docs lookup

- **Found:** 2026-11-18, in PR #11 (owner)
- **Fixed in:** PR #11
- **Area:** `agents/config/AGENTS.md`, `skills/find-docs/SKILL.md`, `skills/git-proceed/SKILL.md`
- **Rule:** `agents/config/AGENTS.md` "Software documentation lookups" ("When" and "Code changes"); `skills/find-docs/SKILL.md` "Before writing code"

## Symptom

An agent built a SvelteKit 3 feature, a version released after its training
data ends, without reading any Svelte docs or loading `find-docs`. It relied
on the installed type definitions, the scaffolder's output, and lint errors
until the code passed, and admitted it only when asked.

## Cause

The lookup rule from PR #10 covered every software "question or query", so
an agent writing code could read itself as out of scope. Type definitions,
scaffolder output, and lint messages then stood in for documentation: they
show what compiles, not what the vendor recommends, so passing tools looked
like verification.

## Fix

The seed rule now covers writing, changing, scaffolding, configuring,
migrating, debugging, and reviewing code, and requires the lookup before the
first edit. `find-docs` gained a "Before writing code" checklist: read the
project's context, pin the version from the lockfile, look up each API the
change uses, look up again when a tool error is unexpected, treat local
artifacts as evidence rather than docs, and name the sources in the final
report. `git-proceed` points its implementation step at the seed rule. A
hook was not used; see the decision on enforcing lookups through the seed.

## How to avoid it

Scope a must-do rule by the work it governs, not by one phrasing of it such
as "question", and say which tool outputs do not count as having done it.
