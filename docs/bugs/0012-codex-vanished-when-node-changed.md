# 0012. Codex vanished when the active Node changed

- **Found:** 2026-11-12, in PR #8 (deployment)
- **Fixed in:** PR #8
- **Area:** `scripts/lib/common.sh`
- **Rule:** [Security and environment rules](../../.agents/skills/emi-dev-machines/rules/security-env.md) "Global CLI location"

## Symptom

`codex` disappeared from `PATH` after entering a project pinned by `.nvmrc` or
`.node-version`, after `fnm use` or `fnm default`, or after uninstalling a
Node. Re-running the installer inside such a project did not bring it back.
Running `codex-update` left a second copy, and the npm copy stayed behind,
stale.

## Cause

`npm install --global` puts a package inside the Node that ran it, and that
Node's bin directory is on `PATH` only while that Node is active. fnm switches
Node on `cd` into a pinned project, so the command went with it. The
installer's skip check also accepted any `codex` on `PATH`, so it could not
move a machine off the npm copy.

## Fix

The installers install Codex with pnpm into pnpm's global bin directory, which
lives outside every Node version, using the command `codex-update` runs; only
an executable `codex` in that directory skips the install. Installing into a
fixed Node was the obvious alternative and was rejected, as the decision record
from the same pull request explains. Codex's launcher is a Node script, so it
still needs some `node` on `PATH`.
