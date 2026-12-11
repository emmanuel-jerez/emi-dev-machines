---
name: emi-dev-machines
description: Use when working in the emi-dev-machines repository. Loads its safety rules for machine setup, global configuration, reusable Codex and Claude Code assets, and GitHub pull requests.
---

# Emi Dev Machines

## Startup

When this repository is the active workspace:

1. Read `AGENTS.md`, the primary agent guidance. Claude Code loads it through
   the `@AGENTS.md` import in `CLAUDE.md`, which adds only Claude-specific notes.
2. Read only the relevant rule files below.
3. Prefer the repository's checked-in installer and documentation contracts over
   generic setup advice.
4. Treat every installer change as affecting a fresh machine and potentially an
   existing user's global configuration.
5. Note which platform a change affects. This bootstrap supports Ubuntu and
   macOS, and a change to shared code affects both.

## Platform Layout

- `scripts/lib/common.sh` holds every platform-neutral installer function and is
  sourced by both installers. Shared behavior changes here, once.
- `scripts/lib/common.sh` also installs Node on both platforms: the newest
  Node 26 from fnm, made fnm's default on every run.
- `scripts/install.sh` is the Ubuntu entrypoint (apt, fnm from its
  checksum-pinned release zip, unattended security upgrades, the latest Go from go.dev in
  `/usr/local/go`, uv's checksum-pinned installer, the `sudo` link from
  `/usr/local/bin/claude` to the user's Claude launcher, `~/.bashrc`, and a
  login-shell block in `~/.profile`).
- `scripts/install-macos.sh` is the macOS entrypoint (Homebrew, installed when
  missing, Homebrew packages including uv and fnm, the auto permission mode
  settings overlay, `~/.zshrc`).
- `scripts/prerequisites.sh` and `scripts/prerequisites-macos.sh` stay
  self-contained, including the small amount they repeat, because both are meant
  to be pasted into a terminal before this repository exists on the machine.
- `shell/common.sh` holds shell commands shared by `shell/bashrc.custom` and
  `shell/zshrc.custom`.

When a change belongs to only one platform, put it in that entrypoint. When it
belongs to both, put it in the shared file rather than editing two copies.

## Rule Loading

Each rules file starts with an `Applies to` line naming the files it covers,
which `agent-records` uses to route a lookup; a new rules file needs one too.
Read when relevant:

- `rules/git.md` for branches, worktrees, commits, pushes, or GitHub pull
  requests.
- `rules/security-env.md` for BWS, credentials, privileged commands, remote
  artifacts, package installation, or global configuration.
- `rules/docs.md` for README files, setup notes, skills, workflows, the
  instruction seeds, examples, or CLI behavior.
- `rules/verification.md` for shell scripts, installer changes, checks, or
  tests.

Use `workflows/durable-execution.md` for changes that span multiple pull
requests, materially alter host security, or need a durable resume point.

Use `workflows/agent-guidance-audit.md` when changing `AGENTS.md`, `CLAUDE.md`,
the instruction seeds and topics (`agents/config/`, `claude/config/CLAUDE.md`), or
`.agents/skills/`.

Use `workflows/mr-review-loop.md` after a GitHub pull request is created or
updated for a security- or bootstrap-affecting change. It defines the bounded
fresh-reviewer iterator when the current runner supports independent reviewers.

Use `workflows/system-mr-review.md` for each review. The implementation agent
runs the `code-review` skill from the implementation worktree once its `HEAD`
matches the fetched source branch tip, and that skill's read-only Standards and
Spec sub-agents are the independent reviewers.

## Conflict Policy

- User-owned machine state and direct user instructions beat installer
  convenience.
- Least privilege, explicit confirmation, and recoverable behavior beat
  automation that silently makes broad changes. The maintainer explicitly
  authorized the pull-request review iterator's automatic fixes, redesigns,
  narrowings, and decisions, and the iterator records each one, so it is
  neither unconfirmed nor silent. Agents merge only as the shared seed's
  "Merging pull requests" rule allows, and gh-agent refuses `main`, so a
  human merges every pull request into `main`, including the integration
  pull request that collects the rest (D0038, D0040).
- Bootstrap-specific policies beat analytics-app conventions that depend on
  application routes, data, or project-local allowlists.
- The imported engineering skills (`code-review`, `codebase-design`,
  `diagnosing-bugs`, `improve-codebase-architecture`, `prototype`, `research`,
  and `tdd`) beat bootstrap skills and rules for the tasks they cover, except
  the shared seed's "Approval before coding" rule. Pull
  request review runs `code-review` through `workflows/system-mr-review.md`.

## Verification

Before finishing:

1. Confirm the changed files follow the relevant rules.
2. Run `./scripts/check.sh`.
3. Verify README examples and pull-request guidance match the changed behavior.
