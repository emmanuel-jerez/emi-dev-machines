# 0032. Manage Node with fnm on both platforms, on the newest Node 26, and remove nvm

- **Status:** Active
- **Date:** 2026-11-24
- **Decided by:** the owner
- **Where:** PR #20; `.agents/skills/emi-dev-machines/SKILL.md` "Platform Layout" and `docs/reference.md` "Node Versions"
- **Area:** `scripts/lib/common.sh`, `scripts/install.sh`, `scripts/install-macos.sh`, `shell/common.sh`

## Context

Ubuntu already took Node from fnm (see the decision this one supersedes), while macOS installed nvm at a pinned commit and Node 24, and the managed shell block loaded both managers, keeping nvm's Node ahead of fnm's. The owner wants one Node manager, fnm, on both platforms, with Node 26 (the current LTS, "Lithium") as the default, and nvm gone from the bootstrap.

## Decision

- **fnm on both platforms:** Node comes from fnm on Ubuntu and macOS. Ubuntu keeps its checksum-pinned fnm release zip. macOS installs fnm with Homebrew, which is fnm's supported install there; an fnm that the shared `installed_fnm` lookup already finds is left alone.
- **Node 26, moved forward every run:** both platforms share one `install_node_runtime` step, which runs `fnm install 26` (the newest Node 26 release) and `fnm default 26` (the newest installed Node 26) on every full run. That replaces any earlier default, including one the user chose. `NODE_MAJOR` in `scripts/lib/common.sh` names the line.
- **nvm removed:** the installers no longer install or load nvm, and the managed shell block no longer loads it. fnm's Node is placed ahead of an nvm Node that a user's own rc still loads.
- **No nvm cleanup on machines:** the installer never deletes `~/.nvm` or edits the user's own rc lines. `docs/reference.md` gives the manual migration and removal steps.

## Rejected alternatives

- **Keep nvm on macOS:** two managers for one job, and not the owner's preferred setup.
- **Install fnm on macOS from its pinned release zip:** fnm's macOS binary has no Developer ID signature, so it would need a second checksum-only exception like pnpm's, while Homebrew is fnm's supported route on macOS and verifies its bottles.
- **Track the latest LTS (`fnm install --lts`) instead of a major line:** the owner chose Node 26; following `--lts` would move every machine to the next major as soon as it becomes LTS.
- **Keep an existing fnm default:** the owner chose moving the default to the newest Node 26 on every run.
- **Have the installer delete `~/.nvm` and the nvm lines in rc files:** both are user-owned, and deleting Node installs and their global packages cannot be undone; manual steps are documented instead.

## Revisit when

Node 26 leaves its LTS window or the owner wants a newer major, which means bumping `NODE_MAJOR` deliberately; or the owner changes Node manager.
