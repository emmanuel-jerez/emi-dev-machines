# 0027. pnpm hardening went to a config file pnpm on macOS never reads

- **Found:** 2026-11-24, in PR #20 (the implementer, answering the owner's question about what the installer would do on their Mac)
- **Fixed in:** PR #20
- **Area:** `scripts/lib/common.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/security-env.md` (write a tool's user configuration where the tool reports reading it)
- **Guard:** `tests/test-install.sh`

## Symptom

On a Mac the installer reported pnpm's supply-chain settings (`minimumReleaseAge`, `minimumReleaseAgeStrict`, `blockExoticSubdeps`, `strictDepBuilds`) as configured, but pnpm ignored them: `pnpm config get minimumReleaseAge` printed `undefined`, so packages younger than a week installed without complaint.

## Cause

`configure_pnpm_security` wrote `${XDG_CONFIG_HOME:-$HOME/.config}/pnpm/config.yaml` on every platform. That is pnpm's global config file on Linux, and on macOS only when `XDG_CONFIG_HOME` is set. Without it, pnpm on macOS reads `~/Library/Preferences/pnpm/config.yaml`, and `PNPM_CONFIG_HOME` moves the file on either platform. The installer had built pnpm's path rule a second time, from the Linux default, and the copy was wrong for macOS.

## Fix

The step now asks pnpm for the file with `pnpm config get globalconfig`, run from `/` so no project applies, and stops if the answer is not an absolute path to a `config.yaml`. That removes the second copy of the path rule, so the installer cannot disagree with pnpm on any platform or variable: the strongest guardrail, making the bug impossible by design. A file left at `~/.config/pnpm/config.yaml` by earlier releases may hold user edits, so it is reported, not moved or removed. Branching on the platform instead would have restated pnpm's rule again and still missed `PNPM_CONFIG_HOME`. The test in `tests/test-install.sh` stands in a pnpm that reports a macOS-style path and fails, with the fix reverted, because nothing is written there.

## How to avoid it

Ask a tool where it reads its user configuration, such as `pnpm config get globalconfig`, instead of building the path from Linux or XDG defaults; macOS tools often read `~/Library/Preferences` or `~/Library/Application Support`.
