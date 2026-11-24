# 0017. Agent answered a conceptual library question from memory

- **Found:** 2026-11-17, in PR #10 (owner)
- **Fixed in:** PR #10
- **Area:** `agents/config/AGENTS.md`, `skills/find-docs/SKILL.md`
- **Rule:** `agents/config/AGENTS.md` "Software documentation lookups" ("When")

## Symptom

Asked how Svelte and Solid deal with typing and tools like Zod and Effect, an
agent answered from memory. It missed SvelteKit 3 and Solid 2.0, and treated
Effect Schema as a Standard Schema when it must be wrapped with
`Schema.toStandardSchemaV1`.

## Cause

The `find-docs` description already said to use it even when confident, but
its triggers read as API lookups. The agent classified the question as
conceptual, decided the skill did not apply, and so never reached the rule
that bans training data. A skill description only acts once the agent has
decided the skill applies.

## Fix

The always-loaded shared seed gained a "Software documentation lookups" rule
whose scope names conceptual questions, overviews, and comparisons
explicitly, and requires a lookup of every library a comparison names. The
`find-docs` description was widened the same way. Widening the description
alone was rejected, because the agent's own reading of the question decides
whether a description is consulted at all.

## How to avoid it

State a must-do rule's scope in always-loaded guidance, and name the
borderline kinds of task (conceptual, comparison) explicitly rather than
relying on a skill description the agent may judge irrelevant.
