# 0005. Corepack removal advice would delete dpkg-owned files

- **Found:** 2026-11-11, in PR #3 (review)
- **Fixed in:** PR #3
- **Area:** `docs/reference.md`
- **Rule:** [Security and environment rules](../../.agents/skills/emi-dev-machines/rules/security-env.md) "Package ownership"

## Symptom

The draft docs for moving off Corepack advised `npm uninstall -g corepack`. On an Ubuntu machine with NodeSource's Node.js, running it would have deleted files the `nodejs` package installed.

## Cause

Corepack looks like a global npm package, but NodeSource's Node.js package ships it, so dpkg owns those files. An npm removal command deletes them behind the system package manager's back. Nothing in the symptom (a leftover `corepack` command) suggests that a system package owns it.

## Fix

The removal advice was dropped. The global `corepack` stays installed where the Node ships it, and the docs say so.

## How to avoid it

Check all package managers that may own the files before documenting how to remove them.
