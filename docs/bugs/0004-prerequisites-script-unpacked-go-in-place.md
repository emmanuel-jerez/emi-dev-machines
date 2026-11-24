# 0004. The prerequisites script unpacked Go straight into place

- **Found:** 2026-11-11, in PR #2 (review)
- **Fixed in:** PR #2
- **Area:** `scripts/prerequisites.sh`
- **Rule:** `.agents/skills/emi-dev-machines/rules/security-env.md` (a pasted prerequisites copy keeps the installer's staging, cleanup trap, and verification)

## Symptom

An interrupted or failed run of the Ubuntu prerequisites script could leave a partial Go toolchain in `/usr/local/go`. A rerun of the script then leaves it alone, because it skips Go whenever `/usr/local/go` exists.

## Cause

The prerequisites script is pasted into a terminal before the repository exists, so it repeats installer logic instead of sourcing it. Its copy of the Go install unpacked the archive directly into `/usr/local/go`, while the installer's copy staged it beside the destination first. The two copies had drifted on the one step that makes the install safe to interrupt.

## Fix

The prerequisites script now unpacks into a staging directory beside `/usr/local/go` and moves it into place, with the same signature and version checks as the installer. The script stays self-contained rather than sourcing shared code, because it must run before the repository is cloned.

## How to avoid it

A pasted, self-contained copy of an install step must keep the same staging, cleanup trap, and verification as the installer's version; review the copies together.
