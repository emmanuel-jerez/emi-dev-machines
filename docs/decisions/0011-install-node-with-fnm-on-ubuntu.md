# 0011. Install Node with fnm on Ubuntu instead of NodeSource

- **Status:** Superseded by [0032](0032-manage-node-with-fnm-on-both-platforms-on-the-newest-node-26-and-remove.md)
- **Date:** 2026-11-11
- **Decided by:** the owner
- **Where:** PR #5; `docs/reference.md` "Ubuntu Node Versions" and `.agents/skills/emi-dev-machines/SKILL.md` "Platform Layout"
- **Area:** `scripts/install.sh`, `shell/common.sh`

## Context

The owner's Ubuntu workstation already ran Node through fnm, with the latest LTS as its default, and that is how they want Node set up. The installer accepted only Node 24 from NodeSource's apt repository, so a full install on that machine would have added the repository, a second system-wide Node at `/usr/bin/node`, and global installs with `sudo npm`.

## Decision

On Ubuntu, Node comes from fnm, a user-level version manager. The installer downloads a pinned fnm release zip for x64 or arm64, checks it against a checked-in SHA-256, and puts the binary in `~/.local/share/fnm`, where fnm's own installer puts it. A machine without an fnm `default` gets `fnm install --lts`; an existing fnm is never replaced and an existing `default` alias is never changed. The managed shell block loads fnm and switches versions on `cd`. No Node install needs `sudo`, and no third-party apt repository or signing key is added. NodeSource packages left by earlier releases are not managed or removed; `docs/reference.md` gives cleanup commands. macOS keeps nvm.

## Rejected alternatives

- **Keep NodeSource and skip it only when some Node is already present:** protects the owner's machine, but fresh machines would still get a Node setup the owner does not want. fnm also matches the macOS design, where nvm keeps Node user-owned and switchable.
- **Install fnm with its install script:** it would have to be piped into a shell, and it edits rc files, which the managed shell block owns.

## Revisit when

The owner changes their Node manager, or fnm starts verifying the Node archives it downloads (which would retire the separate checksum exception).
