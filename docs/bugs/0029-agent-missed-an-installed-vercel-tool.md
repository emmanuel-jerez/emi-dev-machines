# 0029. Agent missed an installed Vercel tool

- **Found:** 2026-12-01, by the owner, while an agent worked on the Premier League app's PR #78
- **Fixed in:** PR #24
- **Area:** `agents/config/AGENTS.md`,
  `.agents/skills/emi-dev-machines/rules/docs.md`, `scripts/check.sh`
- **Rule:** `agents/config/AGENTS.md` "Local service tools";
  `.agents/skills/emi-dev-machines/rules/docs.md`

## Symptom

A Vercel build failed. Instead of reading its log with `vercel-read-only`,
which was installed and configured, the agent pushed two trial commits that
slept for a time that encoded what was wrong.

## Cause

Three things agreed that there was no way to read it. The agent looked only
for a command named `vercel`. The always-loaded seed listed Vercel under "Not
available" as a connector that needs sign-in. The skill that described the
tool had been removed with the GitLab-hosted tools, while the tool itself
moved to GitHub and was installed again, so nothing an agent loads named it.

## Fix

The seed has a "Local service tools" section that says how to look for a local
command, names `vercel-read-only`, and is pointed to from the "Not available"
list. `scripts/check.sh` fails when the section loses its search rule or the
tool's name. That protects the text but cannot tell whether an agent follows
it, so there is no Guard line. Nothing stronger than text with a check fits,
because no design or lint rule can see an agent overlook a command. The
approval rule gained an exception for the script the tool needs (D0036).
Restoring the skill alone was rejected: a skill's description acts only once
an agent thinks it applies, and this one had already decided there was no
tool. A session hook that lists installed tools was rejected as one more hook
in every session for a single command.

## How to avoid it

Before calling a service unavailable or working around it, search the
commands on `PATH` for the service's name. When a tool's guidance is removed,
keep a line that names any copy of the tool that may stay installed.
