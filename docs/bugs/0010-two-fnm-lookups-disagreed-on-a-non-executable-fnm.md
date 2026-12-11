# 0010. Two fnm lookups disagreed on a non-executable fnm

- **Found:** 2026-11-11, in PR #5 (review)
- **Fixed in:** PR #5
- **Area:** `scripts/install.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md` (give installer steps that locate the same tool one shared lookup)
- **Class:** [Installer steps disagree on tool lookup](classes.md#installer-steps-disagree-on-tool-lookup)

## Symptom

With a non-executable file named `fnm` on `PATH`, the Ubuntu installer's fnm step and its Node step would have picked different fnm binaries; the Node step could try to run the file that the fnm step had skipped.

## Cause

Each step located fnm on its own. bash's `command -v` also reports a non-executable file on `PATH`, so a lookup that trusts it alone finds that file, while a lookup that also checks `-x` skips it and falls back to fnm's install directory. The two steps used different checks.

## Fix

Both steps now call one `installed_fnm` helper: an executable `fnm` on `PATH`, otherwise the one in fnm's install directory. A test puts a non-executable `fnm` on `PATH` and checks that the Node step uses the installed fnm.

## How to avoid it

When several installer steps locate the same tool, give them one shared lookup, and test a case where separate lookups would disagree, such as a non-executable file of that name on `PATH`.
