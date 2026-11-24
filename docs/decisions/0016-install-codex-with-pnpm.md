# 0016. Install Codex with pnpm, the way codex-update does

- **Status:** Active
- **Date:** 2026-11-12
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #8; the `install_codex` comment in `scripts/lib/common.sh` and
  `docs/reference.md`'s "Codex CLI" section
- **Area:** `scripts/lib/common.sh`, `bin/codex-update`

## Context

The installers installed Codex with `npm install --global` into the default
Node, so `codex` vanished whenever another Node was active. `codex-update`
already used pnpm, so updating left a second copy. Nothing recorded a reason
for npm: it was left over from the NodeSource and Corepack setup.

## Decision

Both installers run `pnpm --config.minimum-release-age=0 add -g
@openai/codex@latest` from `/`, after pnpm is installed and its hardening
defaults are written. It is exactly the command `codex-update` runs, and a test
pins the two together. The installers no longer run npm at all. Only an
executable `codex` already in pnpm's global bin directory skips the install; a
`codex` elsewhere on `PATH` does not. A Codex installed some other way, such as
by Homebrew, therefore gets a pnpm copy ahead of it. That was accepted because
the bootstrap and `codex-update` both manage the pnpm copy, and
`pnpm remove -g @openai/codex` undoes it. The old npm copy is left alone, and
`docs/reference.md` gives the command that removes it.

## Rejected alternatives

- **Keep npm in the default Node:** Codex disappeared with that Node, and the
  installer and `codex-update` managed different copies.
- **Keep npm but install into a fixed Node:** still ties Codex to one Node
  version and leaves the installer disagreeing with `codex-update`.
- **Skip the install when any `codex` is on `PATH`:** the old npm copy would
  keep blocking the move to pnpm on existing machines.
- **Share one command string between `install_codex` and `codex-update`:**
  raised in review and not adopted; the test that pins them together keeps them
  from drifting.

## Revisit when

`codex-update` changes how it installs Codex; the installer must keep running
the same command.
