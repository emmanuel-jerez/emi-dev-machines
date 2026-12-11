# 0031. Ship agent-records as one installed command inside the records skill

- **Status:** Active, amended by [0043](0043-guard-bug-classes-at-their-source.md): the command reports rules and classes in place of per-incident guards
- **Date:** 2026-11-24
- **Decided by:** the owner, approving the implementer's recommendation; placing the tool inside the skill folder is the implementer's
- **Where:** PR #15; `docs/reference.md` "Decision And Bug Records"; the `records` skill's "Wire it into the project"
- **Area:** `bin/agent-records`, `skills/records/scripts/agent-records.mjs`

## Context

The fantasy app keeps its records tool in its own repository. Generalising it for every repository raised the question of where the tool lives: in each project, or once per machine.

## Decision

One copy, shipped inside the `records` skill at `scripts/agent-records.mjs` and installed with the skill into each client's skills folder. `bin/agent-records`, installed into `~/.local/bin` by a full installer run, runs the installed skill's copy. Projects skip the records check with a message where the command is absent, such as in CI. The tool uses an explicit `.mjs` extension so Node never has to guess its module type.

## Rejected alternatives

- **Vendor a copy into each project:** works in CI and on machines without the bootstrap, but every copy drifts from the source.
- **A standalone file in `bin/`:** a `--skills-only` refresh would update the skill's instructions without the tool they describe.

## Revisit when

A project needs the records check to block in CI rather than skip there.
