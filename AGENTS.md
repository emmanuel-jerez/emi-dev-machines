# AGENTS.md — emi-dev-machines entrypoint

All agents start here. `CLAUDE.md` imports this file with `@AGENTS.md` and adds Claude-only workflows.

## Required Context

1. Apply the repository-local skill at
   `.agents/skills/emi-dev-machines/SKILL.md`.
2. Follow [Decision And Bug Records](#decision-and-bug-records) for lookup and read the relevant topics below.
3. Use `README.md` for setup and `docs/reference.md` for the full installer contract.

## Where the rules live

Keep shared policy in the [global instructions](agents/config/AGENTS.md) and their topics, installed procedures in `skills/`, repository-wide rules here and task rules below (D0054). Keep incident history, choices and rejected options in the records. The local skill routes workflows. See [Verification](#verification) for the checks and who uses the result.

| Read | Before changing or using |
|---|---|
| [Git](.agents/skills/emi-dev-machines/rules/git.md) | Branches, worktrees, Git hooks, commits, pushes, GitHub pull requests |
| [Security and environment](.agents/skills/emi-dev-machines/rules/security-env.md) | BWS, credentials, privileged commands, remote artifacts, packages, global configuration |
| [Documentation](.agents/skills/emi-dev-machines/rules/docs.md) | README, setup notes, skills, workflows, seeds, examples, command-line behavior |
| [Verification](.agents/skills/emi-dev-machines/rules/verification.md) | Scripts, installers, checks and tests |

## Glossary

- **Bootstrap** means this repository and the machine setup it installs.
- **Seed** means the tracked starting content for an installed configuration or instruction file.
- **Topic** means a guide loaded for the files or task it covers.
- **Full install** includes machine setup. A **skills-only update** refreshes the shared skills and their bundled code.

## Safety Defaults

- Follow [Installer watch](.agents/skills/emi-dev-machines/rules/verification.md#installer-watch) for the container-only exception (D0045).
- Never read, print, commit, or pass `BWS_ACCESS_TOKEN` as a command argument,
  and never read, print, or commit secret values or BWS environment files. Use
  the documented BWS environment workflow and only trusted, bounded child
  commands.
- Never pipe downloads into a shell, another interpreter or `sudo`. Choose the
  source, pin the version and check integrity. Extend pinning exceptions
  only at the owner's request.
  One allowed exception is Homebrew on macOS: it self-updates on first use,
  so no artifact can be pinned or checksummed, and its official installer is the
  only supported path. Download that installer to a file and run it
  non-interactively -- never pipe it -- and gate the step on Homebrew's absence (D0002).
  A second exception is Node on both platforms: fnm, the owner's chosen Node
  manager, installs the newest Node 26 and does not checksum the archive it
  downloads. Verify fnm itself, by checksum on Ubuntu and through Homebrew on
  macOS, and document the gap rather than hiding it (D0032, D0033).
  Separately, Go follows the latest stable release instead of a pinned version,
  at the owner's request; `rules/security-env.md` says how it is verified (D0005).
- **User configuration:** Back up user files before replacement or leave them intact and document manual migration, unless the user explicitly requests replacement.
- Do not reintroduce Cursor assets. Cursor is not supported by this bootstrap (D0001).
- Keep skills in `skills/` client-neutral and installed to every supported
  client. Only genuinely client-specific assets, such as Claude Code hooks and
  settings, belong in a client directory.
- The imported engineering skills listed in `docs/reference.md` stay as upstream wrote
  them, even where they use client-specific wording, apart from the edits the
  reference names. Resolve overlaps through the shared constitution's
  [Specificity](agents/config/AGENTS.md#constitution) rule (D0051).
- Do not enable agent hooks in user-global configuration. Ship them disabled and
  document the per-project opt-in. The exceptions are `hooks/npm-guard.mjs` and
  `hooks/git-guard.mjs`, which the Claude Code settings seed and the Codex hooks
  seed enable because they only refuse commands. Nothing in the seeds may deny
  pushes to `main` outright: the owner exempts single clones from the Git
  guard's `main` rules (D0035). Keep pnpm enforcement scoped
  to agents and interactive shells; never put an npm blocker on `PATH`, where it
  breaks programs that run npm themselves. This repository's own checked-in
  `.claude/settings.json` is a per-project opt-in, not user-global
  configuration.
- This bootstrap supports Ubuntu and macOS. Keep platform-neutral installer
  logic in `scripts/lib/common.sh` and put only genuinely platform-specific work
  in the platform entrypoint. Do not duplicate shared behavior per platform.
  Shared shell code that puts one platform's install location on `PATH` must
  guard it to that platform, so it cannot shadow the other platform's tools (B0003).
- Follow [Portability](.agents/skills/emi-dev-machines/rules/verification.md#portability) for installed and sourced code (B0026).
- Do not add a macOS step that takes over machine-wide Apple settings such as
  Software Update policy. Verify and document those instead.
- Follow [Git and pull-request rules](.agents/skills/emi-dev-machines/rules/git.md#git-and-pull-request-rules) for protected branches, hooks and rebasing.
- Keep the shared and Claude-only instructions separate as "Repository Layout For Agents" describes.

## Repository Layout For Agents

- `skills/` - client-neutral skills installed to both `~/.codex/skills` and
  `~/.claude/skills`.
- `hooks/` holds both clients' guards. See `claude/hooks/README.md` for setup and [Project Hooks](docs/reference.md#project-hooks) for the local Git guard, session checks in `hooks/project/` and pre-commit.
- The Bitwarden Secrets Manager workflow is not in this repository. The
  bws-agent project owns it, and `install_bws_agent` in `scripts/lib/common.sh`
  runs that project's installer.
- gh-agent, the GitHub CLI agents use, is a separate project too. A new machine
  installs bws-agent and gh-agent from zips before it clones this repository;
  the README's install section owns that order.
- `claude/config/settings.json` and `claude/config/settings.macos.json` set Claude defaults (D0034). See [Claude Code](docs/reference.md#claude-code) for merging and backups.
- The shared seed `agents/config/AGENTS.md` and its topics install under `~/.agents/`. `~/.codex/AGENTS.md` links to the shared instructions. `claude/config/CLAUDE.md` imports them first and adds Claude-only workflows. For refresh, symlinks and backups see [Codex CLI](docs/reference.md#codex-cli).
- `codex/rules/` - Codex execpolicy rules installed to `~/.codex/rules`.
- `scripts/lib/common.sh` - platform-neutral installer functions shared by
  `scripts/install.sh` (Ubuntu) and `scripts/install-macos.sh` (macOS).
- `shell/common.sh` - shell commands shared by `shell/bashrc.custom` and
  `shell/zshrc.custom`.

## Decision And Bug Records

This repository keeps `docs/decisions/` and `docs/bugs/` as the shared seed's "Decision and bug records"
rule and the `records` skill describe; `.agents/records.json` sets the layout.

- Before the first edit, run `node skills/records/scripts/agent-records.mjs <files>`
  and read what it names. Use that in-tree tool for all record commands here,
  since an installed copy can predate this checkout (D0030, D0043).
- Rules here and in `.agents/skills/emi-dev-machines/rules/` cite their
  records as the `records` skill's "When to write a record" section says.
- Files the installer copies onto a machine, such as the seeds, `skills/`,
  `hooks/*.mjs`, and `shell/`, never cite a record ID, because the records do
  not travel with them. The `records` skill is the exception: its IDs are
  format examples (D0027).

## Verification

Follow [Watch it work](skills/git-proceed/SKILL.md#watch-it-work)
(D0043). For `watch`, the user is the owner on a freshly installed or reinstalled machine, or the agent running a tool. Follow "Safety Defaults" for installer verification.

Run `./scripts/check.sh` for repository changes. For the tracked pre-commit hook see [Project Hooks](docs/reference.md#project-hooks) (D0054, D0053). Update the README and `docs/reference.md` whenever
installation behavior, safety defaults, or managed commands change.
