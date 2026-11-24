# 0006. Copying only the wrappers broke pnpm-update on Corepack machines

- **Found:** 2026-11-11, in PR #3 (review)
- **Fixed in:** PR #3
- **Area:** `docs/reference.md`, `bin/pnpm-update`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md` (say which machines need a full installer run before a documented shortcut works)

## Symptom

Following the reference's shortcut for existing machines, copying just the `~/.local/bin` update wrappers without a full install, gave a `pnpm-update` that failed on any machine whose pnpm still came from Corepack.

## Cause

The new `pnpm-update` runs `pnpm self-update`, which works only on the standalone pnpm that a full installer run puts in place; pnpm refuses `self-update` under Corepack. The shortcut assumes each wrapper works on its own, and nothing in the docs said this one had stopped doing so.

## Fix

The Terminal Update Commands section of `docs/reference.md` now says that a machine whose pnpm still comes from Corepack needs one platform installer run first, and why.

## How to avoid it

When an installed command starts depending on state that only a full installer run creates, name the machines that need that run next to every documented shortcut.
