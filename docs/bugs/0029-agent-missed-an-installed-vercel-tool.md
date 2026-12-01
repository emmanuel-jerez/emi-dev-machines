# 0029. Agent missed an installed Vercel tool

- **Found:** 2026-12-01, by the owner, while an agent worked on the Premier League app's PR #78
- **Fixed in:** PR #24
- **Area:** `agents/config/AGENTS.md`
- **Rule:** `agents/config/AGENTS.md` "Local service tools"

## Symptom

A Vercel build failed. Instead of reading its log with `vercel-read-only`,
which was installed and configured, the agent pushed two trial commits that
slept for a time that encoded which check had failed, and had written that
the log could not be read.

## Cause

Three things agreed that there was no way to read it. The agent looked only
for a command named `vercel`. The always-loaded seed listed Vercel under "Not
available" as a connector that needs sign-in. The skill that described the
tool had been removed with the GitLab-hosted tools, while the tool itself
moved to GitHub and was installed again, so nothing an agent loads named it.

## Fix

The seed has a "Local service tools" section that says how to look for a
local command, names `vercel-read-only`, and is pointed to from the "Not
available" list. `scripts/check.sh` fails without it, which protects the text
but cannot tell whether an agent follows it, so there is no Guard line.
Restoring the skill alone was rejected: a skill's description acts only once
an agent thinks it applies, and this one had already decided there was no
tool. A session hook that lists installed tools was rejected as one more hook
in every session for a single command.

## How to avoid it

Before calling a service unavailable or working around it, list the local
commands and search them for the service's name. When a tool's guidance is
removed, remove the tool or keep one line that names it.
