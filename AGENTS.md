# AGENTS.md — emi-dev-machines entrypoint

This is the primary agent guidance for this repository and applies to every
agent. Claude Code loads it through the `@AGENTS.md` import in `CLAUDE.md`,
which adds only Claude-specific workflow notes.

## Required Context

1. Apply the repository-local skill at
   `.agents/skills/emi-dev-machines/SKILL.md`.
2. Read only the task-relevant rule files named by that skill.
3. Treat `README.md` (overview and setup steps) and `docs/reference.md` (full
   installer behavior) as the user-facing contract for bootstrap behavior.

## Safety Defaults

- This repository manages fresh-machine and user-global configuration. Do not
  run any installer or prerequisites script as a verification shortcut
  (`scripts/install.sh`, `scripts/install-macos.sh`, `scripts/prerequisites.sh`,
  `scripts/prerequisites-macos.sh`); they can change packages, system
  configuration, credentials, and the caller's home directory.
- Never read, print, commit, or pass `BWS_ACCESS_TOKEN` as a command argument,
  and never read, print, or commit secret values or BWS environment files. Use
  the documented BWS environment workflow and only trusted, bounded child
  commands.
- Do not pipe downloaded content into a shell, especially a privileged shell.
  Remote artifacts need an intentional source, version, and integrity check.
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
- Preserve user-owned configuration. Installer migrations must back up or leave
  existing files alone unless the user explicitly requests replacement.
- Do not reintroduce Cursor assets. Cursor is not supported by this bootstrap (D0001).
- Keep skills in `skills/` client-neutral and installed to every supported
  client. Only genuinely client-specific assets, such as Claude Code hooks and
  settings, belong in a client directory.
- The imported engineering skills listed in `docs/reference.md` stay as upstream wrote
  them, even where they use client-specific wording, apart from the edits the
  reference names. Where one covers the same task as a bootstrap skill or rule,
  the imported skill wins; do not edit it to match. The one exception is the
  shared seed's "Approval before coding" rule, which gates every imported
  skill before it starts a coding task (D0026).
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
- Installed and sourced code must stay portable across GNU, busybox, and BSD
  userland. `stat -c`, `sed -i`, `sha256sum`, and a multi-line `awk -v` value
  are not portable; use the `file_mode` helper, rewrite through a temporary
  file, use the platform's checksum tool, and pass multi-line awk input through
  `ENVIRON` (B0026).
- Do not add a macOS step that takes over machine-wide Apple settings such as
  Software Update policy. Verify and document those instead.
- Never commit directly on `main`, push to `origin/main`, force-push `main`, or
  bypass Git hooks. Rebase as the shared seed's "Rebase, never merge" rules
  describe.
- Keep the user-global instruction seeds split by audience.
  `agents/config/AGENTS.md` holds instructions every agent shares; it installs
  to `~/.agents/AGENTS.md`, which Codex reads through a `~/.codex/AGENTS.md`
  symlink and Claude Code imports. `claude/config/CLAUDE.md` holds only Claude
  Code workflows, such as monitoring updates.

## Repository Layout For Agents

- `skills/` - client-neutral skills installed to both `~/.codex/skills` and
  `~/.claude/skills`.
- `hooks/` - client-neutral `PreToolUse` guards for Claude Code and Codex, which
  the config seeds enable.
- `hooks/project/` - shared check hooks for this repository.
- `claude/hooks/README.md` - Claude Code setup instructions for the installed
  shared guards.
- `.claude/settings.json` and `.codex/hooks.json` - the project opt-ins to
  this checkout's `git-guard` and the shared `hooks/project/` checks for
  sessions opened here.
- The Bitwarden Secrets Manager workflow is not in this repository. The
  bws-agent project owns it, and `install_bws_agent` in `scripts/lib/common.sh`
  runs that project's installer.
- gh-agent, the GitHub CLI agents use, is a separate project too. A new machine
  installs bws-agent and gh-agent from zips before it clones this repository;
  the README's install section owns that order.
- `claude/config/settings.json` - seed for `~/.claude/settings.json`, installed
  when missing and merged on every full install. Managed values win, user-only
  keys remain, and changed files are backed up before writing with mode 600.
  On macOS, `claude/config/settings.macos.json` is merged over it and sets
  auto permission mode (D0034).
- `agents/config/AGENTS.md` - seed for `~/.agents/AGENTS.md`, the global
  instructions every agent shares.
- `claude/config/CLAUDE.md` - seed for `~/.claude/CLAUDE.md`, which imports
  `~/.agents/AGENTS.md` first and then adds the Claude-only workflows.
- Both instruction seeds are installed on a fresh machine and refreshed on every
  full installer run. A differing file is backed up next to it as
  `<name>.backup-<timestamp>` before replacement; identical files and symlinks
  are left alone.
- `~/.codex/AGENTS.md` is a symlink to `~/.agents/AGENTS.md`, because Codex
  reads only that path and cannot import another file. A regular file there is
  backed up and replaced by the link; any existing symlink is left alone.
- `codex/rules/` - Codex execpolicy rules installed to `~/.codex/rules`.
- `.agents/skills/emi-dev-machines/` - repository-local rules and workflows.
- `docs/decisions/` and `docs/bugs/` - this repository's decision and bug
  records; `.agents/records.json` sets their layout (see "Decision And Bug
  Records").
- `scripts/lib/common.sh` - platform-neutral installer functions shared by
  `scripts/install.sh` (Ubuntu) and `scripts/install-macos.sh` (macOS).
- `shell/common.sh` - shell commands shared by `shell/bashrc.custom` and
  `shell/zshrc.custom`.

## Decision And Bug Records

This repository keeps records as the shared seed's "Decision and bug records"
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

Follow "Watch it work" in the [shared seed](agents/config/AGENTS.md#working-results)
(D0043). The user is the owner on a fresh or existing machine, or the agent
running a tool. Use the isolated fixtures in the verification rules for
installer work. Name any behavior they cannot show.

Run `./scripts/check.sh` for repository changes. Update the README and `docs/reference.md` whenever
installation behavior, safety defaults, or managed commands change.
