# 0008. Install pnpm as a standalone executable from a pinned release archive

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the owner
- **Where:** PR #3; `docs/reference.md` "Standalone pnpm"
- **Area:** `scripts/lib/common.sh`, `bin/pnpm-update`

## Context

The installers installed Corepack globally with `npm` (with `sudo` on Ubuntu) and put Corepack's `pnpm` shim in `~/.local/bin`, ahead of the standalone pnpm the owner had set up with pnpm's official installer. A full install would have replaced the pnpm the owner's shell finds with a Corepack one. The owner prefers the standalone install.

## Decision

Both installers install pnpm the way pnpm's own installer does, without Node.js: download the `pnpm-<platform>-<arch>.tar.gz` release archive for a pinned version, check it against a checked-in SHA-256 for each of the four platforms, unpack it, and run `pnpm pm setup --force --no-modify-path`, so pnpm lands in `$PNPM_HOME/bin` and no rc file is edited. An executable already at `$PNPM_HOME/bin/pnpm` is kept and nothing is downloaded, so a rerun never moves pnpm back to the pin. Corepack's `pnpm` and `pnpx` symlinks in `~/.local/bin` are removed without a backup, but only while they still point at Corepack's files, because the bootstrap created them and `corepack enable pnpm` recreates them; any other `~/.local/bin/pnpm` stays, with a warning. `pnpm-update` runs `pnpm self-update` from `/`, so a project's `packageManager` field is not changed instead.

## Rejected alternatives

- **Keep Corepack:** not the install the owner uses; it needed global npm installs (with `sudo` on Ubuntu) and followed Corepack's `latest` instead of a pin.
- **Run pnpm's `get.pnpm.io/install.sh` with a pinned checksum, as uv's installer is pinned:** that URL is not versioned, so the checksum would break whenever pnpm edits the script, and piping it into a shell is against the repository rules.

## Revisit when

pnpm changes its release archive layout or its built-in setup command, or the owner moves away from the standalone install.
