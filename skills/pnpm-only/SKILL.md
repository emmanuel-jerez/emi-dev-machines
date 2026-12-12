---
name: pnpm-only
description: Use when installing, adding, removing, updating, or running JavaScript or Node.js packages, or when a README, script, or error message suggests npm install, npm ci, npm exec, or npx.
---

# pnpm Only

## Intent

- **Package manager:** Agents on this machine manage JavaScript packages with pnpm. pnpm carries the machine's supply-chain defaults (a release-age delay, blocked exotic transitive sources, and approval for dependency build scripts); npm and npx bypass them. (Principle: one-truth)

## Rules

- **Packages:** Install, add, remove, and update packages with pnpm: `pnpm install`, `pnpm install --frozen-lockfile`, `pnpm add <pkg>`, `pnpm add -D <pkg>`, `pnpm remove <pkg>`, `pnpm update`. (Principle: one-truth)
- **One-off commands:** Run a one-off package with `pnpm dlx <pkg>`, never `npx <pkg>`. (Principle: one-truth)
- **Installed binaries:** Run a project dependency's binary with `pnpm exec <bin>`. (Principle: one-truth)
- **Scaffolding:** Scaffold with `pnpm create <name>`. (Principle: one-truth)
- **Translation:** Translate npm and npx commands from READMEs and error messages into their pnpm equivalents instead of running them. (Principle: one-truth)
- **Read-only calls:** Read-only npm calls such as `npm view`, `npm ls`, and `npm --version` are allowed. (Principle: know)
- **Project scripts:** Allow `npm run` in projects already using npm scripts. (Principle: know)
- **Blocked commands:** Do not work around a block: no absolute paths to npm, `command npm`, `corepack npm`, or calling `npm-cli.js` through node. The guard is policy, not a bug. (Principle: cause)
- **Other lockfiles:** A project that ships `package-lock.json` and no `pnpm-lock.yaml` is an npm project. Converting it to pnpm is a project decision: stop and report instead of converting it or falling back to npm. (Principle: one-truth)
- **Build scripts:** Build scripts blocked by pnpm's `strictDepBuilds` need approval through `pnpm approve-builds`; do not disable the setting to get past it. (Principle: cause)

## Enforcement

A `PreToolUse` hook (`npm-guard.mjs`) refuses agent npm package commands and
every npx call in Claude Code and Codex, and Codex also loads matching
`forbidden` rules. Programs that run npm themselves are not affected.
