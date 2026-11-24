# 0012. Reach fnm's Node from login shells through a ~/.profile block

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #5; `.agents/skills/emi-dev-machines/rules/security-env.md` (keep a replaced system-wide install reachable outside interactive shells) and `docs/reference.md` "Ubuntu Node Versions"
- **Area:** `shell/profile.custom`, `scripts/install.sh`

## Context

With Node moved from `/usr/bin/node` to fnm, only shells that load the managed `~/.bashrc` block found it. Login shells that skip the interactive part of `~/.bashrc`, such as the ones editors and remote launchers start, had no Node, and the agent npm guard hook the bootstrap enables runs `node`.

## Decision

The Ubuntu installer adds a guarded block to `~/.profile`, after a backup, that sources `profile.custom`. That POSIX `sh` file puts fnm's `default` alias bin on `PATH` once, and leaves a shell that already loaded fnm alone. It needs no root and matches the owner's own setup. Cron jobs, system services, `sudo`, and a plain non-login `ssh host command` still do not see Node, and an agent started from one of those runs its hooks without Node; `docs/reference.md` says so. macOS adds no login-shell block, and the reference records that too.

## Rejected alternatives

- **A `sudo` link at `/usr/local/bin/node`:** reaches more contexts, but needs root and does not match the owner's setup.

## Revisit when

An enabled hook or tool must run from cron, services, or non-login `ssh`, or a bash login shell skipping `~/.profile` because `~/.bash_profile` exists becomes a problem in practice.
