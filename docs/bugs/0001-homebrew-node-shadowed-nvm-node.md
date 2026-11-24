# 0001. Homebrew's node shadowed nvm's Node on a Mac

- **Found:** 2026-11-11, in the initial import (commit 0fb256d; found on a real Mac before the import)
- **Fixed in:** the initial import (commit 0fb256d)
- **Area:** `shell/common.sh`
- **Rule:** `docs/bugs/classes.md`, "PATH shadowing in the shared shell block"
- **Class:** [PATH shadowing in the shared shell block](classes.md#path-shadowing-in-the-shared-shell-block)
- **Guard:** `tests/test-install.sh`

## Symptom

On a Mac, `node` in a new shell resolved to a Node that Homebrew had installed as a formula dependency (pulled in by formulae such as shopify-cli) instead of the nvm-managed Node the bootstrap sets up.

## Cause

The managed shell block loaded nvm and then Homebrew, relying on load order to keep nvm's bin ahead. The user's own rc had already loaded nvm, so reloading nvm left its bin where it already was on `PATH`, and Homebrew's `shellenv` then prepended `/opt/homebrew/bin`, whose `node` came first. Load order alone cannot fix the final order when an earlier rc has already placed a directory.

## Fix

`emi_dev_machines_prepend_paths` moves nvm's active bin (`$NVM_BIN`) to the front explicitly, removing any existing occurrence first, near the lowest priority of its list, so it lands ahead of Homebrew while `~/.local/bin` and the pnpm directories still win. The regression test stages the end state directly, a Homebrew-like bin ahead of nvm's, so every host runs the case. Since PR #20 the managed Node is fnm's on both platforms (D0032): the block moves fnm's per-shell bin the same way, and the test stages a Homebrew-like bin ahead of fnm's instead.

## How to avoid it

Set the final `PATH` order in the managed shell block explicitly, by removing and re-prepending each directory, rather than relying on load order or on skipping directories already present.
