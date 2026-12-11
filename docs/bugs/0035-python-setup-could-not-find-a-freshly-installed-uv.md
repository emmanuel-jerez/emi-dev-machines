# 0035. Python setup could not find a freshly installed uv

- **Found:** 2026-12-11, during the first Ubuntu installer watch
- **Fixed in:** [Installer watch PR](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Atest%2Fwatch-ubuntu-install)
- **Area:** `scripts/install.sh`, `scripts/install-macos.sh`, `scripts/lib/common.sh`, `shell/common.sh`, `tests/test-install.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/verification.md` (give installer steps that locate the same tool one shared lookup)
- **Class:** [Installer steps disagree on tool lookup](classes.md#installer-steps-disagree-on-tool-lookup)

## Symptom

On fresh Ubuntu the installer stopped after installing uv. Python setup reported that uv was missing.

## Cause

Installation accepted an executable on PATH or in the install directory. The next step searched only PATH. The fixture for that step put uv on PATH itself, hiding the mismatch until a fresh install ran both steps.

## Fix

The two steps now use the same executable lookup, shared with fnm. Both platforms require a regular executable because a directory can also pass an execute-permission test. The shell loader skips directories too. Fixtures exercise first use without a profile reload, including relative search and install paths. Bash searches for a file with `type -P` so both paths can use the same regular-file check. This works before a profile reload without changing which unrelated programs the installer runs.
