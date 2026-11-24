# 0002. An interrupted Go swap could delete both toolchains

- **Found:** 2026-11-11, in PR #2 (review)
- **Fixed in:** PR #2
- **Area:** `scripts/install.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/security-env.md` (replace an installed toolchain by unpacking beside it and restoring from every exit path)
- **Guard:** `tests/test-install.sh`

## Symptom

An interrupt during the installer's Go upgrade, including Ctrl-C between the two `mv` commands of the swap, could leave the machine with neither the old nor the new `/usr/local/go`.

## Cause

The upgrade moves the old toolchain into a root-owned staging directory beside `/usr/local/go`, then moves the new one into place, and deletes the staging directory on exit. Review found two gaps in that sequence: an exit between the two moves could delete the staging directory, and the old toolchain inside it, without putting it back; and the restore check, which runs as the user, could not see inside the staging directory, because `sudo mktemp -d` makes it private to root.

## Fix

The staging directory is opened (`sudo chmod 755`) so the trap can see inside it. The EXIT trap moves `staging/previous` back to `/usr/local/go` whenever the destination is missing, before any cleanup, and HUP, INT, and TERM exit through that trap.

## How to avoid it

When swapping an installed tree, restore the previous copy from every exit path, signals included, and make sure the code that checks a privileged staging directory can read it.
