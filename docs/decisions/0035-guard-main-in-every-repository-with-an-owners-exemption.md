# 0035. Guard main in every repository, with an owner's exemption per clone

- **Status:** Active
- **Date:** 2026-11-30
- **Decided by:** the owner (guard `main` on every machine for both clients, with an exemption only the owner sets, and warn when `main` is unprotected)
- **Where:** PR #22; `claude/config/settings.json`; `install_codex_hooks` and `check_git_guard_enabled` in `scripts/lib/common.sh`; `docs/reference.md`, "Git Guard"; `skills/git-proceed/SKILL.md`, step 1
- **Area:** `claude/config/settings.json`, `hooks/git-guard.mjs`, `scripts/lib/common.sh`, `skills/git-proceed/SKILL.md`

## Context

`gh-agent status` reports no rulesets on the owner's private repositories, and the owner's GitHub plan cannot add them. On Ubuntu, Claude Code runs without permission prompts. `git-guard` refused pushes to `main` only in projects that enabled it, so a repository nobody configured had no protection. The owner also has hobby and experimental repositories where agents should work on `main`.

## Decision

The seeds enable `git-guard` machine-wide for Claude Code and Codex. The owner exempts a clone with `git config --local agents.allowMain true`, and the guard refuses agent commands that name it other than to read it, remove it, search for it or commit text about it, which stops accidents rather than a determined agent. The exemption lifts only the rules on committing on `main` and pushing to it, and only for a plain `git commit` or `git push` that certainly runs in that clone. The code that decides accepts a short list of words, options and separators and refuses the rest. The installer adds the guard to an existing Codex hooks file and warns when either client would run unguarded.

## Rejected alternatives

- **Claude Code deny rules for pushes that name `main`:** no setting lifts a deny, so an exempt repository could not work. They also missed pushes that do not name `main`, and Codex has no equivalent.
- **Let each project enable the guard:** a repository nobody configured stays unprotected, and Codex skips project hooks in untrusted projects and other working directories.
- **A checked-in file or an environment variable as the exemption:** an agent could add either in the course of its work. Git's local config is untracked, stays in one clone, and covers its worktrees.
- **Exempt whatever runs while the session is in an exempt clone:** `bash -c 'cd /elsewhere && git push origin main'` would pass.
- **A fuller shell parser that lists the dangerous builtins instead:** the first version was one, and review found a backgrounded `cd`, a failed redirect and a heredoc that each carried the exemption into another clone. Later reviews found that `fetch --set-upstream`, `push -u` and recursive submodule pushes lead out of the clone too, so a push also has to go to the clone's own remotes and nowhere else.
- **Claude Code's `onFailure: "block"`, so a guard that cannot start blocks:** where Node is not on `PATH` it would refuse every shell command, including the one that fixes it.
- **Pay for GitHub Pro to protect `main`:** left to the owner; local guards are free and cover the accidents seen so far.

## Revisit when

`main` gets server protection, or the guard's false refusals cost more than they save in repositories nobody chose to guard.
