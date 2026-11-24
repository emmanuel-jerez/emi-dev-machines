# 0009. The npm guard failed open where login shells had no Node

- **Found:** 2026-11-11, in PR #5 (review)
- **Fixed in:** PR #5
- **Area:** `shell/profile.custom`, `scripts/install.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/security-env.md` (before replacing a system-wide install with a user-level one, find what ran it outside interactive shells)
- **Guard:** `tests/test-install.sh`

## Symptom

After the switch from NodeSource to fnm, an agent started by an editor or a remote launcher on Ubuntu could run npm package commands unchecked: the npm guard hook did not stop them.

## Cause

The npm guard is a Node script, so it needs `node` on `PATH`. NodeSource had put Node at `/usr/bin/node`, which every process sees. fnm's Node was loaded only by the interactive part of the managed `~/.bashrc` block, and the login shells that editors and remote launchers start skip that part. In those shells the hook could not run, and a hook that cannot run does not block, so the guard failed open.

## Fix

The installer adds a `~/.profile` block that puts fnm's default Node on `PATH` for login shells (see the decision to reach fnm's Node through `~/.profile`). A `sudo` link at `/usr/local/bin/node` was rejected because it needs root and does not match the owner's setup. Contexts that still lack Node (cron, services, `sudo`, non-login `ssh`) are documented.

## How to avoid it

Before moving a tool from a system path to a per-user manager, list what ran it outside interactive shells, such as enabled agent hooks, editors, and remote launchers, and keep it reachable for them or document that it no longer is.
