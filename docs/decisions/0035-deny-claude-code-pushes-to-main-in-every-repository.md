# 0035. Deny Claude Code pushes to main in every repository

- **Status:** Active
- **Date:** 2026-11-30
- **Decided by:** the owner (deny agent pushes to `main`, and warn when `main` is unprotected); the patterns, and covering every repository rather than named ones, are the implementer's, not yet confirmed by the owner
- **Where:** PR #22; `claude/config/settings.json`; `docs/reference.md`, the deny rules; `skills/git-proceed/SKILL.md`, step 1
- **Area:** `claude/config/settings.json`, `hooks/git-guard.mjs`, `skills/git-proceed/SKILL.md`

## Context

`gh-agent status` reports no rulesets on the owner's private repositories, and the owner's GitHub plan cannot add them. On Ubuntu, Claude Code runs without permission prompts. The seed denied force-pushes but not `git push origin main`, and `git-guard` runs only in projects that enable it.

## Decision

The settings seed denies a push that names `main` as its destination, in every repository. `git-guard` covers the forms that do not name it, where a project enables it. `git-proceed` reports `UNPROTECTED MAIN` when GitHub has no rulesets.

## Rejected alternatives

- **Enable `git-guard` machine-wide:** the seed enables only the npm guard, because a machine-wide hook runs in every repository and this one over-blocks.
- **A Codex rule for the same push:** Codex rules match a command's leading words, so one rule per spelling, and Codex's seeded sandbox has no network, so a push there already asks first.
- **Pay for GitHub Pro to protect `main`:** left to the owner; local guards are free and cover the accidents seen so far.
- **`Bash(git *push* main*)`, without the space after `push`:** it also denies messages such as "Stop pushes to main from deploying" and branches such as `main-page`.

## Revisit when

`main` gets server protection, or the owner wants agents to push to `main` in some repository.
