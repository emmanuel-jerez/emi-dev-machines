# AGENTS.md — emi-dev-machines entrypoint

All agents start here. `CLAUDE.md` imports this file with `@AGENTS.md` and adds Claude-only workflows.

## Required Context

- **Local skill:** Apply [emi-dev-machines](.agents/skills/emi-dev-machines/SKILL.md) and follow [Decision And Bug Records](#decision-and-bug-records) for lookup. (Principle: know)
- **Installer contract:** Use `README.md` for setup and `docs/reference.md` for full behavior. (Principle: one-truth)

## Where the rules live

- **Ownership:** Keep shared policy in the [global instructions](agents/config/AGENTS.md) and topics, installed procedures in `skills/`, repository-wide rules here, task rules below, workflow routing in the local skill and history, choices and rejected options in records (D0054). (Principle: one-truth)
- **Topic selection:** Read the relevant rows before working on a topic. (Principle: know)

| Read | Before changing or using |
|---|---|
| [Git](.agents/skills/emi-dev-machines/rules/git.md) | Branches, worktrees, Git hooks, commits, pushes, GitHub pull requests |
| [Security and environment](.agents/skills/emi-dev-machines/rules/security-env.md) | BWS, credentials, privileged commands, remote artifacts, packages, global configuration |
| [Documentation](.agents/skills/emi-dev-machines/rules/docs.md) | README, setup notes, skills, workflows, seeds, examples, command-line behavior |
| [Verification](.agents/skills/emi-dev-machines/rules/verification.md) | Scripts, installers, checks and tests |

## Glossary

| Term | Meaning |
|---|---|
| Bootstrap | This repository and the machine setup it installs |
| Seed | Tracked starting content for a configuration or instruction file |
| Topic | Guide loaded for the files or task it covers |
| Full install | Includes machine setup |
| Skills-only update | Refreshes shared skills and their bundled code |

## Safety Defaults

- **Installer verification:** Never test installers or prerequisites scripts on the host because they change machine settings. Follow [Installer watch](.agents/skills/emi-dev-machines/rules/verification.md#installer-watch) for the disposable container (D0045). (Principle: watch)
- **Secrets:** Use the documented BWS environment workflow and only trusted, bounded child commands. Never read, print, commit or pass `BWS_ACCESS_TOKEN` as a command argument. Never read, print or commit secret values or BWS environment files. (Principle: cause)
- **Downloads:** Choose the source, pin the version and check integrity. Never pipe downloads to a shell, interpreter or `sudo`. Extend pinning exceptions only at the owner's request. See "Homebrew", "Node" and "Go" below. (Principle: cause)
- **Homebrew:** On macOS only when Homebrew is absent, download its official installer to a file and run it non-interactively. This is the only supported route. It self-updates on first use so it cannot be pinned or checksummed (D0002). (Principle: cause)
- **Node:** Use the owner's chosen fnm on both platforms for the newest Node 26. Verify fnm by checksum on Ubuntu and through Homebrew on macOS. Document that fnm does not checksum the Node archive (D0032, D0033). (Principle: true)
- **Go:** Follow the latest stable release at the owner's request. See [Security and environment](.agents/skills/emi-dev-machines/rules/security-env.md) for verification (D0005). (Principle: know)
- **User configuration:** Back up user files before replacement or leave them intact and document manual migration, unless the user explicitly requests replacement. (Principle: cause)
- **Cursor:** Keep unsupported Cursor assets out of the bootstrap (D0001). (Principle: less)
- **Shared skills:** Keep `skills/` client-neutral and install to all supported clients. Reserve client directories for client-specific assets such as hooks and settings. See "Imported skills" for the exception. (Principle: one-truth)
- **Imported skills:** Keep the imported engineering skills as upstream wrote them, including client-specific wording, apart from the edits in [Imported Engineering Skills](docs/reference.md#imported-engineering-skills). Follow [Specificity](agents/config/AGENTS.md#constitution) for overlaps (D0051). (Principle: one-truth)
- **Agent hooks:** Ship disabled globally and document per-project opt-in, as in this repository's `.claude/settings.json`. Only `hooks/npm-guard.mjs` and `hooks/git-guard.mjs` are enabled in both clients' global seeds because they only refuse commands (D0035). (Principle: cause)
- **Push policy:** Never deny pushes to `main` outright in a seed because the owner exempts individual clones from the Git guard's `main` rules (D0035). (Principle: cause)
- **pnpm:** Limit enforcement to agents and interactive shells. Never put an npm blocker on `PATH` because it breaks programs that run npm themselves. (Principle: cause)
- **Platform boundaries:** Keep shared Ubuntu and macOS installer code in `scripts/lib/common.sh`. Put only platform differences in the entrypoints to avoid duplicate behavior. (Principle: one-truth)
- **Shared PATH:** Guard each platform-specific entry to its platform. Check what that directory holds and displaces on the other platform, and test with both managers loaded (B0003, B0008). (Principle: cause)
- **Portable shell:** Follow [Portability](.agents/skills/emi-dev-machines/rules/verification.md#portability) for installed and sourced code (B0026). (Principle: cause)
- **Apple settings:** Verify and document machine-wide settings such as Software Update policy. Leave control to the owner. (Principle: cause)
- **Git:** Follow [Git and pull-request rules](.agents/skills/emi-dev-machines/rules/git.md) for protected branches, hooks and rebasing. (Principle: one-truth)
- **Instruction scope:** Keep shared and Claude-only instructions separate as "Repository Layout For Agents" describes. (Principle: one-truth)

## Repository Layout For Agents

| Path or project | Responsibility |
|---|---|
| `skills/` | Installed in `~/.codex/skills` and `~/.claude/skills` |
| `hooks/` | Both clients' guards. Setup in `claude/hooks/README.md`. [Project Hooks](docs/reference.md#project-hooks) covers the local Git guard, session checks in `hooks/project/` and pre-commit |
| bws-agent and gh-agent | Separate projects for BWS and GitHub. [README](README.md) installs both from zips before cloning. `install_bws_agent` in `scripts/lib/common.sh` runs bws-agent's installer |
| `claude/config/settings.json` and `claude/config/settings.macos.json` | [Claude Code](docs/reference.md#claude-code) defaults, merging and backups (D0034) |
| `agents/config/` | Shared instructions and topics under `~/.agents/`. `~/.codex/AGENTS.md` links to the shared entry. `claude/config/CLAUDE.md` imports it first and adds Claude-only workflows. [Codex CLI](docs/reference.md#codex-cli) explains upgrades and backups |
| `codex/rules/` | Codex execpolicy under `~/.codex/rules` |
| `scripts/lib/common.sh` | Shared functions for `scripts/install.sh` (Ubuntu) and `scripts/install-macos.sh` (macOS) |
| `shell/common.sh` | Shared commands for `shell/bashrc.custom` and `shell/zshrc.custom` |

## Decision And Bug Records

- **Local lookup:** Before editing, run `node skills/records/scripts/agent-records.mjs <files>` and read what it names. Use the in-tree tool for every records command because installed copies can lag (D0030, D0043). (Principle: know)
- **Records:** Follow the shared "Decision and bug records" rule for `docs/decisions/` and `docs/bugs/`. See `.agents/records.json` for layout. (Principle: true)
- **Citations:** Cite records here and in the project rules per the `records` skill's "When to write a record". (Principle: one-truth)
- **Installed files:** Omit record IDs because records do not travel with the files. The `records` skill's format examples are the exception (D0027). (Principle: one-truth)

## Verification

- **Watch:** Follow [Watch it work](skills/git-proceed/SKILL.md#watch-it-work) (D0043, D0067) for the owner on a freshly installed or reinstalled machine, or the agent running a tool. For installers see "Safety Defaults". (Principle: watch)
- **Checks:** Run `./scripts/check.sh` for repository changes. See [Project Hooks](docs/reference.md#project-hooks) for pre-commit (D0054, D0053). (Principle: true)
- **User docs:** Update README and `docs/reference.md` when installation behavior, safety defaults or managed commands change. (Principle: one-truth)
