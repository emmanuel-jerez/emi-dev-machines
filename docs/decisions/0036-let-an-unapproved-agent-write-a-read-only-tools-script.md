# 0036. Let an unapproved agent write a read-only tool's script

- **Status:** Active
- **Date:** 2026-12-01
- **Decided by:** the owner
- **Where:** PR #24; `agents/config/AGENTS.md` "Approval before coding" ("Before approval"); an exception to [0026](0026-require-approval-before-unrequested-coding.md), which otherwise stands
- **Area:** `agents/config/AGENTS.md`

## Context

A local service tool such as `vercel-read-only` gets its token through
`bws-secret-run`, which runs a wrapper script the agent writes. 0026 allows no
file to be created before the owner approves a task, so an agent asked why a
deployment failed could not read the log that answers the question.

## Decision

Before approval, an agent may create one kind of file: the wrapper script the
`bws-env` skill asks for, outside every project, to run a read-only command found
through the seed's "Local service tools" section. It deletes the script afterwards.

## Rejected alternatives

- **Ask each time:** the owner would approve reading a log that changes nothing.
- **Allow any temporary file:** it would let a prototype or a test be written
  before approval, which 0026 rules out.
- **Name only `vercel-read-only`:** the next read-only tool would need the same
  exception again.

## Revisit when

The secret runner can run a command without a script, or an agent uses the
exception for anything but reading.
