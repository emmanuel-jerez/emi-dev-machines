# Emi Dev Machines Reference

The detailed contract for what the bootstrap installs and changes. The
[README](../README.md) gives the overview and the short setup steps; this file
holds every installer behavior, managed setting, and recovery note behind them.

This repo stores shared agent skills for Codex and Claude Code and reusable
shell commands. The Bitwarden Secrets Manager workflow (the `bws` CLI,
`bws-secret-run`, the bws guard hook, and the `bws-env` skill) lives in the
separate bws-agent project, which the installers run. See
[BWS Agent](#bws-agent). GitHub access goes through gh-agent, another separate
project, whose token also lives in Bitwarden Secrets Manager. A new machine
installs bws-agent and gh-agent from downloaded zips before it clones this
repository; see [Install On A New Machine](#install-on-a-new-machine).

Both platforms install the same skills, hooks, config seeds, shell commands,
and `~/.local/bin` wrappers. They differ only where
the operating system forces a difference:

| Concern | Ubuntu | macOS |
| --- | --- | --- |
| Prerequisites | [`scripts/prerequisites.sh`](../scripts/prerequisites.sh) | [`scripts/prerequisites-macos.sh`](../scripts/prerequisites-macos.sh) |
| Installer | [`scripts/install.sh`](../scripts/install.sh) | [`scripts/install-macos.sh`](../scripts/install-macos.sh) |
| Packages | apt (including jq and Python 3) | Homebrew (installed if missing) + Go, jq, uv, and fnm |
| Go | latest stable from go.dev in `/usr/local/go`, signature-checked, replaced when a newer release ships | Homebrew `go`, upgraded on every run |
| Node.js | fnm, pinned by checksum; newest Node 26 | Homebrew `fnm`; newest Node 26 |
| uv | uv's installer, pinned by checksum | Homebrew `uv` |
| Python | system `python3` from apt, plus uv-managed 3.14 | uv-managed 3.14 |
| Login shell | bash, `~/.bashrc` and `~/.profile` | zsh, `~/.zshrc` |
| OS security updates | `unattended-upgrades`, configured | left to the user, documented only |
| Claude Code permission mode | bypass permissions | auto |

Each installer refuses to run on the other platform, so running the wrong one
prints a pointer instead of invoking the wrong package manager.

## Contents

- `AGENTS.md`, `CLAUDE.md`, and `.agents/skills/emi-dev-machines/`:
  repository-local agent guidance for bootstrap safety, documentation,
  verification, and GitHub pull requests. `AGENTS.md` is the primary guidance
  for every agent; `CLAUDE.md` imports it with `@AGENTS.md` and adds only
  Claude Code-specific notes.
- `docs/agents/issue-tracker.md`: how the imported `code-review` skill reads
  this repository's pull requests.
- `skills/`: client-neutral agent skills copied into both `~/.codex/skills` and
  `~/.claude/skills`, including guidance for current documentation lookup, git
  workflows, pull request descriptions, GitHub pull requests through gh-agent,
  documentation maintenance, test-value audits (`test-audit`), decision and
  bug records with the guardrails that stop a bug returning (`records`, see
  [Decision And Bug Records](#decision-and-bug-records)), pnpm-only
  package management, Slack message and canvas formatting
  (`slack-formatting`), Slack Block Kit layouts for messages, modals, and Home
  tabs (`slack-block-kit`), and the imported engineering skills described in
  [Imported Engineering Skills](#imported-engineering-skills).
- `hooks/npm-guard.mjs`: client-neutral `PreToolUse` guard that keeps Claude
  Code and Codex agents on pnpm. The config seeds enable it. See
  [pnpm Only](#pnpm-only).
- `hooks/git-guard.mjs`: the Git guard shared by both clients. The config seeds
  enable it in every repository. See [Git Guard](#git-guard).
- `.claude/settings.json` and `.codex/hooks.json`: this repository's opt-in to
  its own copy of the Git guard and the shared check scripts under `hooks/project/`. See
  [Project Hooks](#project-hooks).
- `codex/rules/pnpm-only.rules`: Codex execpolicy rules that forbid npm package
  commands and npx for Codex agents.
- `claude/config/settings.json`: seed for `~/.claude/settings.json`, installed
  when missing and merged on every full install, with backups for changes.
- `claude/config/settings.macos.json`: the macOS overlay merged over that seed,
  which sets auto permission mode (see [Claude Code](#claude-code)).
- `agents/config/AGENTS.md`: seed for `~/.agents/AGENTS.md`, the global
  instructions every agent shares. Its topic files live alongside it.
  Codex reads it through a
  `~/.codex/AGENTS.md` symlink and Claude Code imports it.
- `claude/config/CLAUDE.md`: seed for `~/.claude/CLAUDE.md`, which imports
  `~/.agents/AGENTS.md` first and then adds only Claude Code workflows.
- Both instruction seeds are installed on a fresh machine and refreshed on every
  full installer run. A differing file is backed up next to it as
  `AGENTS.md.backup-<timestamp>` or `CLAUDE.md.backup-<timestamp>` before
  replacement, with a notice naming the backup; identical files and symlinks
  are left alone.
- `shell/common.sh`: shell commands shared by bash and zsh, including
  `git-sync`, the interactive `npm` function, and the managed `PATH` order. Both per-shell files source it so the
  two cannot drift.
- `shell/bashrc.custom`: bash entrypoint for the custom command block, sourced
  from `~/.bashrc`.
- `shell/zshrc.custom`: zsh entrypoint for the same commands, sourced from
  `~/.zshrc`. This is the macOS default.
- `shell/profile.custom`: POSIX sh login-shell snippet, sourced from
  `~/.profile` on Ubuntu, that puts fnm's default Node on `PATH` for login
  shells that never load the interactive block.
- `bin/git-proceed`: discovery shim for the `git-proceed` skill.
- `bin/agent-records`: runs the `records` skill's tool from the installed skill
  (see [Decision And Bug Records](#decision-and-bug-records)).
- `bin/integration-branch`: runs the `git-proceed` skill's integration branch
  tool from the installed skill (see [Integration Branches](#integration-branches)).
- `bin/suite-slot`: runs a full test suite when no other is running on the
  machine (see [Full Test Suites](#full-test-suites)).
- `bin/codex-update`, `bin/pnpm-update`, and `bin/machine-update`: explicit
  update commands
  installed into `~/.local/bin`
  (see Terminal Update Commands).
- `scripts/prerequisites.sh`: Ubuntu first-boot helper for base apt packages,
  including the `git`, `curl`, and `unzip` that bws-agent and gh-agent need
  before this repository is cloned, plus the latest Go from go.dev, which
  builds gh-agent. GitHub access comes from gh-agent, so no
  SSH key is needed.
- `scripts/prerequisites-macos.sh`: the macOS equivalent. It verifies the Xcode
  Command Line Tools and reports whether Homebrew is installed. Neither script installs
  the `bws` CLI or creates the BWS env file; bws-agent's installer does.
- `scripts/install.sh`: safe installer for a new Ubuntu machine.
- `scripts/install-macos.sh`: safe installer for a macOS machine.
- `scripts/lib/common.sh`: the platform-neutral installer functions both
  installers source, so shared behavior is written once.
- `scripts/check.sh`: non-privileged validation for repository assets and
  installer defaults, including this repository's records check, run from the
  in-tree tool, and a check that no installed file cites a record ID. It runs
  locally on Ubuntu, macOS, and Alpine; there is no CI.
- `docs/decisions/`, `docs/bugs/`, and `.agents/records.json`: this
  repository's own decision and bug records and their layout (see
  [Decision And Bug Records](#decision-and-bug-records)).

Bundled Codex system skills from `~/.codex/skills/.system` are intentionally not
included.

## Maintaining Bootstrap Changes

Agents run all pull request work through the shared `git-proceed` skill by
default, without the user naming it: opening a pull request and updating an
open one, including new commits, review fixes, rebases, and title or
description changes. Pushing to a branch that already has an open pull
request counts as updating it. Only an explicit instruction for that task opts
out. A request that stops short of a pull request, such as committing and
pushing on a branch without one, keeps the skill's bounded steps and never
opens one. The skill treats delivery
as a bounded branch-to-PR workflow: isolate the work, keep one requested outcome per review unit, verify
saved-plan assumptions, watch the changed behavior as its user would, report
verification gaps, stabilize the branch and description before review,
classify reviewer feedback without growing scope, record the lesson each review
fix teaches in the repository's agent guidance (and, for a non-obvious bug, its
guardrail and bug record, as [Decision And Bug Records](#decision-and-bug-records)
describes), and finish with explicit
`Before merge:` and `After merge:` instructions. It runs independent reads,
checks, and reviews in parallel by default, and keeps edits, Git writes,
external writes, and the publication chain in order. Agents merge a pull request
only with `gh-agent pr merge`, which refuses each repository's default branch
and the other bases `gh-agent policy` lists under "Never a merge base", so
every pull request into one of those waits for a human. Merging into another
base, such as a stacked pull request's base, is the agent's call when its task
needs it. Agents never let a merge make a merge commit: they never pass
`--method merge`, and a pull request in a repository that allows only merge
commits waits for a human. On GitHub, pull requests go to an integration
branch by default, as [Integration Branches](#integration-branches) describes.
Before handing a pull request over, the agent runs every pre-merge check the
repository's agent guidance requires, such as verifying the merge result, and
reports any check that fails or cannot run. Repository-local Git,
description, and review workflows supply forge-specific formats and safety
limits.

The companion `mr-pr-description` and `github-pr` skills turn the
stable branch into a record for the person who manages agents and merges
their work, who is assumed not to be a developer: plain language above an
optional, collapsed `## Technical details` section, a
`## What needs your decision` section for the choices that person makes, and
`Before merge:` and `After merge:` steps they can follow. A repository's own
pull request rules or template win over that audience and format, and a
repository without one gets this bootstrap's own pull request template, so
every machine produces the same headings and closing `Before merge:` and
`After merge:` lines. `./scripts/check.sh` fails if
`.github/pull_request_template.md` and the skill's template drift apart. Titles
cover the complete scope, descriptions explain observable outcomes and limits,
verification claims match commands that actually ran, and follow-up commits
update an existing pull request instead of creating or overwriting one blindly.
`git-proceed` and `github-pr` require loading and following
`mr-pr-description` before drafting or updating titles or descriptions. Its
pre-publish self-check covers required headings and their order, the closing
`Before merge:` and `After merge:` lines, verification checkboxes,
behavior-focused content, attribution, and title scope. These client-neutral files are installed
byte-for-byte into both Codex and Claude Code; installer tests fail if either
client misses or alters one.

For a pull request that changes an installer, a privilege or credential
boundary, machine-wide configuration, reusable agent guidance, or the checks
that protect those areas, follow the repository's pull request review iterator.
When the current agent runner can launch internal reviewers, it repeats fresh,
independent, read-only reviews, each running the imported `code-review` skill
against the target branch with the originating request as the spec, until the
newest review reports no issues. An issue is a bug, a complete contradiction,
or a failure of a requirement, including a request carried out only partly.
Documentation that still describes behavior from before the pull request is
stale and waits for the staleness cleanup. Everything else is a note, recorded
in the description and never acted on. The loop never stops to ask the
maintainer anything. Decisions a finding needs are made with the repository's
conflict policy and kept in a decision log the reviewers also see; a decision
the `records` skill counts also gets a decision record where the repository
keeps records. Each issue
fix and redesign also records its lesson in the repository's agent guidance:
the rule and, unless it is self-evident, why the accepted fix won over the
alternatives. A non-obvious bug also gets its guardrail, and its incident goes
in a bug record where the repository keeps records. The lesson moves or goes
with its fix when the pull request is narrowed or the design is replaced, and later reviews read that guidance as
standards. An issue that keeps coming back is handled automatically:

- A finding whose fix would undo an earlier fix is an unclear requirement: the
  agent records both readings in the description and does not change the text
  again.
- When two consecutive reviews report the same issue, the agent redesigns and
  reviews the new design from a fresh count: with the `codebase-design`
  skill's design-it-twice pattern for code, or by rewriting the passage a
  different way for documentation and guidance. Each design gets at most 5
  reviews; a design whose 5th review still reports an issue is redesigned the
  same way.
- When the issue survives 3 redesigns, the agent narrows the pull request: it
  moves the part the issue belongs to onto its own branch and draft pull
  request, fixes whatever left would break without it, links it under
  `## What was broken out`, and starts the narrowed pull request over with
  fresh review and redesign counts.
- After 3 narrowings, an issue that still survives ends the loop and is
  written into the description as a persistent concern, with its most likely
  cause.
- However the loop ends, a staleness cleanup runs once on the final state and
  on each break-out: a fresh reviewer finds documentation that still describes
  behavior as it was before the pull request, and the agent updates it, with
  at most three sweeps in all. Stale documentation found during review waits
  for this cleanup, unless it breaks a check or script. The loop also skips any
  step in a skill it runs that would stop for the user.

The iterator never opens user-visible reviewer tasks unless the user asks for
them. If the runner is unavailable, the pull request remains review pending
and the maintainer must report that fact instead of claiming a review.

## Imported Engineering Skills

Seven skills in `skills/` are imported from the `skills/engineering` directory
of [mattpocock/skills](https://github.com/mattpocock/skills), at commit
`c55ee46`:

- `code-review`: two-axis review of a diff since a fixed point, Standards and
  Spec, run as parallel sub-agents.
- `codebase-design`: shared vocabulary for designing deep modules, seams, and
  adapters.
- `diagnosing-bugs`: a feedback-loop-first diagnosis discipline for hard bugs
  and performance regressions.
- `improve-codebase-architecture`: user-invoked scan for deepening
  opportunities, presented as an HTML report in the OS temp directory, then
  worked through for the top recommendation.
- `prototype`: throwaway prototypes that answer a logic or UI design question.
- `research`: background research against primary sources, captured as a cited
  Markdown file.
- `tdd`: test-driven development in vertical red-green slices at seams chosen
  up front.

They stay as upstream wrote them, even where they use client-specific wording,
apart from four kinds of edit:

- References to skills this bootstrap does not ship are removed:
  `setup-matt-pocock-skills` from `code-review`, and `grilling` and
  `domain-modeling` from `improve-codebase-architecture`.
- GitLab references are removed, since this bootstrap uses GitHub only:
  `code-review`'s GitLab `!67` issue-reference example.
- Steps that ask the user something, wait on their input, make them do
  something, or interrupt them are removed, so every imported skill runs
  without stopping for the user once its work has started. Starting a coding
  task the user did not directly ask for still waits for their go-ahead, as
  the exception after the next list describes. Where such a step made a
  decision, the agent now makes it: `code-review` defaults its fixed point to the merge-base with
  the default branch, `tdd` writes its seams down instead of confirming them,
  design-it-twice chooses its own design, `improve-codebase-architecture` works
  through its top recommendation, `prototype` judges its own walkthroughs and
  variants, and `diagnosing-bugs` drops its human-in-the-loop script and
  reports what it would need instead of asking for it.
- `research` finds software sources through `find-docs`'s source order:
  first-party docs first, Context7 only as a last resort.

Where an imported skill covers the same task as a bootstrap skill or rule, the
imported skill wins, and the bootstrap guidance defers to it:

- Pull request review, in both `git-proceed` and the repository's review
  iterator, runs `code-review`. Its Standards and Spec report replaces the
  earlier bootstrap-specific review checklist. The iterator fixes only issues,
  with `diagnosing-bugs` and `tdd`, and redesigns code with `codebase-design`'s
  design-it-twice pattern.
- Tests written during `git-proceed` follow `tdd`. The bootstrap's
  `test-audit` skill adds a value check and an audit workflow for existing
  tests, and defers to `tdd` wherever both describe how to write a test.
- `docs-maintenance` steps aside for the artifacts `research`,
  `improve-codebase-architecture`, and `prototype` define, and for the
  decision and bug records the bootstrap's `records` skill writes.

The one exception is the shared instructions' "Approval before coding" rule.
It applies before any imported skill starts a coding task. For example, when
you report a bug without asking for a fix, `diagnosing-bugs` waits for your
go-ahead before it writes its first failing test.

The bootstrap's own `find-docs` skill stays the inline documentation lookup.
It reads the vendor's first-party sources directly: the official docs site
(its `llms.txt` or Markdown copy when one exists), the project's repository at
the release in use, including changelogs and migration guides, and the
installed package's bundled docs, source, and `--help` output. Web search only
locates the vendor's own pages, and third-party write-ups are leads, never
sources. Context7 is a last-resort fallback for when first-party docs cannot
be found or reached, and `research` uses the same order. A question that needs
a lasting, cited write-up goes to `research` rather than `find-docs`.

First-party docs come first at the owner's request. Context7 is a third-party
index: it can lag behind a vendor's newest release and ranks snippets that may
mix versions, while the vendor's own docs and repository at the pinned release
are the source of truth. Context7 stays as a fallback so a lookup still has a
current source when a docs site is down or blocked; training data is never
that fallback.

The shared instruction seed, `agents/config/AGENTS.md`, backs this up with a
"Software documentation lookups" rule that every agent loads at session start:
any software engineering question or query, including conceptual overviews and
comparisons, starts with `find-docs` and the vendor's first-party docs, never
training data. The
rule lives in the always-loaded seed as well as the skill description because
agents skipped the skill when a question read as conceptual rather than as an
API lookup; a skill description alone only helps when the agent decides it
applies (D0022, B0017).

The same rule covers writing, changing, scaffolding, configuring, migrating,
debugging, and reviewing code, not only answering questions. Agents scoped by
the question-only wording built features against a framework version newer
than their training data with no lookup at all, relying on installed type
definitions, scaffolder output, and lint errors until the code passed. Those
artifacts show what compiles, not what the docs recommend (B0018). `find-docs` has a
"Before writing code" section: read the project's own context and the exact
version in its lockfile, look up each API and pattern the change uses before
the first edit, look up again when a tool error is unexpected, and name the
sources in the final report. The seed rule points at that section by name
rather than repeating it, and `git-proceed` points its implementation step at
the seed rule and asks for the sources in the pull request description.
First-party docs stay first and training data stays excluded; local type
definitions and tool output are evidence rather than a substitute for the
vendor's docs.

Do not otherwise edit an imported skill to reconcile it with local guidance. To
refresh them, copy the upstream directories over the local ones, reapply the
four kinds of edit above, and run `scripts/check.sh`: it fails if an imported
skill still uses a known wording for a removed skill or user step. That list is
best-effort, so a reviewer still reads new upstream text.

`docs/agents/issue-tracker.md` tells `code-review` how to read this
repository's pull requests when it looks for a change's spec. The skills'
other file references, such as `CONTEXT.md` and ADRs, are files the skills
create or read in the project they run in.

## Install On A New Machine

A new machine gets its GitHub access before it gets this repository. This
repository, bws-agent, and gh-agent are private GitHub repositories, and the
only GitHub credential a machine keeps is gh-agent's token, which lives in
Bitwarden Secrets Manager. bws-agent and gh-agent therefore arrive as downloaded
zips, and git clones everything once gh-agent works:

1. The prerequisites script installs base packages.
2. bws-agent, installed from a zip, provides the `bws` CLI and
   `~/.config/bws`.
3. gh-agent, installed from a zip and given its BWS access token, becomes git's
   credential for `https://github.com`.
4. git clones this repository, and bws-agent and gh-agent again, so all three
   can be updated with `git pull`.
5. This repository's installer installs and refreshes the repo-managed tools,
   skills, shell commands, and config templates.

Before starting, have:

- a browser signed in to GitHub with access to bws-agent and gh-agent, to
  download their zips, and a way to copy files to the machine, such as `scp`;
- gh-agent's project and machine account in Bitwarden Secrets Manager, set up
  as gh-agent's README describes, and an access token for this machine. Its
  GitHub token must be able to read this repository, bws-agent, and gh-agent.

The per-project BWS accounts that `bws-secret-run` uses are added after the
installer has run. The installer itself needs no token.

macOS additionally needs the Xcode Command Line Tools, a one-time GUI install
that this bootstrap verifies but does not perform, and Homebrew before Step 3,
which builds gh-agent with Go. See
[macOS Manual Prerequisites](#macos-manual-prerequisites).

### Step 1: Prerequisites

On Ubuntu, copy and paste the contents of
[`scripts/prerequisites.sh`](../scripts/prerequisites.sh) into Bash. On macOS use
[`scripts/prerequisites-macos.sh`](../scripts/prerequisites-macos.sh), which can be
pasted into the default zsh as well as Bash. Either script executes immediately
when pasted and runs in a subshell, so it does not leave strict shell options
enabled in the current terminal.

If the file is already on the machine, run it directly. On Ubuntu:

```sh
./scripts/prerequisites.sh
```

On macOS:

```sh
./scripts/prerequisites-macos.sh
```

Both helpers print the next steps. Ubuntu installs base apt packages: `git`,
`nano`, the `curl` and `unzip` that bws-agent's installer needs, and `gnupg`
when `gpg` is missing. It then installs the latest stable Go into
`/usr/local/go`, which builds gh-agent, verified as [Go](#go) describes, unless
a `go` is already on `PATH` or `/usr/local/go` exists. It prints the
`export PATH="/usr/local/go/bin:$PATH"` line to run before Step 3. macOS already ships `curl`, `unzip`, and
`nano`, and the Command Line Tools provide `git`, so it installs no packages.
No SSH key is needed: GitHub access comes from gh-agent in Step 3.

### Step 2: Install bws-agent from a zip

On a computer signed in to GitHub, download bws-agent as a zip (Code, then
Download ZIP) and copy it to the machine. Unpack it where this bootstrap's
installer looks for it, and run its installer:

```sh
mkdir -p ~/projects
unzip bws-agent-main.zip -d ~/projects
mv ~/projects/bws-agent-main ~/projects/bws-agent
~/projects/bws-agent/scripts/install.sh
```

It installs the pinned `bws` CLI, creates `~/.config/bws`, and installs
`bws-secret-run`, the bws guard, and the `bws-env` skill; bws-agent's README
describes each. On Ubuntu `bws` goes to `/usr/local/bin` with `sudo`; on macOS it
goes to `~/.local/bin`, which a fresh shell does not have on `PATH` yet:

```sh
export PATH="$HOME/.local/bin:$PATH"
```

`bws-secret-run` needs Node.js, which Step 6 installs. On Ubuntu it runs once
the shell is reloaded in Step 7, since Node comes from fnm. Nothing before then
uses it. See [BWS Agent](#bws-agent) for how the installer runs bws-agent later.

### Step 3: Install gh-agent from a zip

Store this machine's access token for gh-agent's BWS machine account:

```sh
install -m 600 /dev/null ~/.config/bws/gh-agent.env
nano ~/.config/bws/gh-agent.env   # export BWS_ACCESS_TOKEN=...
```

Download gh-agent as a zip the same way, copy it to the machine, then build and
install it:

```sh
mkdir -p ~/tools
unzip gh-agent-main.zip -d ~/tools
mv ~/tools/gh-agent-main ~/tools/gh-agent
export PATH="/usr/local/go/bin:$PATH"   # Ubuntu: the Go from Step 1
~/tools/gh-agent/install.sh
export PATH="$HOME/.local/bin:$PATH"
gh-agent auth status
gh-agent auth setup-git
```

The build needs the Go version named in gh-agent's `go.mod`. The latest stable
Go that Step 1 installs satisfies it. A machine that already had an older Go,
which Step 1 leaves alone, downloads the required toolchain on the first build
through Go's default `GOTOOLCHAIN=auto`. Either way the build downloads Go
modules, so allow network access. On macOS, install Go first with `brew install go`; the
macOS installer would install it later anyway.

`gh-agent auth status` should name your GitHub account and say the token comes
from Bitwarden Secrets Manager. `gh-agent auth setup-git` makes git ask gh-agent
for that token whenever it talks to `https://github.com`. See
[gh-agent](#gh-agent).

### Step 4: Clone the repositories

Clone this repository over HTTPS from its GitHub repository:

```sh
git clone https://github.com/emmanuel-jerez/emi-dev-machines.git ~/projects/emi-dev-machines
cd ~/projects/emi-dev-machines
```

Then replace the unpacked zips with clones, so bws-agent and gh-agent can be
updated with `git pull`, and delete the zips:

```sh
rm -rf ~/projects/bws-agent ~/tools/gh-agent
git clone https://github.com/emmanuel-jerez/bws-agent.git ~/projects/bws-agent
git clone https://github.com/emmanuel-jerez/gh-agent.git ~/tools/gh-agent
rm bws-agent-main.zip gh-agent-main.zip
```

### Step 5: Validate the checkout

Review the checkout and validate the bootstrap source without changing the
machine. This command is the same on every platform and never installs anything:

```sh
./scripts/check.sh
```

For installer development, follow [Installer watch](../.agents/skills/emi-dev-machines/rules/verification.md#installer-watch).
Run `./scripts/watch-install.sh` with a local Docker Engine on `/var/run/docker.sock`, network access and
a trusted `~/projects/bws-agent` checkout. The script captures both commit
IDs before setup and copies those exact revisions into a disposable Ubuntu 24.04 container. It mounts no host directories
and passes no credentials. It downloads real packages and removes the container
on exit. The Ubuntu user has passwordless sudo inside that container only.

The watch checks a fresh install, compares user and system files and
backups after a second run, then checks that user settings survive a third run. It starts a
new login shell after each run. It cannot verify macOS, other architectures,
systemd timers, interactive sudo or steps that need account tokens.

### Step 6: Install

On Ubuntu:

```sh
./scripts/install.sh
```

On macOS:

```sh
./scripts/install-macos.sh
```

To refresh only the shared Codex and Claude skills on an existing machine,
without changing packages, package-manager policy, configuration, hooks,
commands, or shell integration, use the platform's installer with
`--skills-only`:

```sh
# Ubuntu
./scripts/install.sh --skills-only

# macOS
./scripts/install-macos.sh --skills-only
```

Use a full install to update shared instructions for all tasks. A skills-only
refresh on an older machine supplies the verification rule for pull request
work, but leaves the older global instructions in place.

The narrow mode validates the repository and then refreshes every package under
`skills/` in both `~/.codex/skills` and `~/.claude/skills`. It does not refresh
the `bws-env` skill, which bws-agent owns; run that project's
`scripts/install.sh --skills-only` for it. Changed installed
packages are backed up under `~/.codex/skills-backup` and
`~/.claude/skills-backup`; unrelated installed skills are left alone.

Both installers:

- report the current account using `id -un` when `USER` is unset or empty;
- install pnpm's standalone executable into `$PNPM_HOME` if absent, from a
  pinned release archive checked against a SHA-256 pin, and remove the Corepack
  pnpm shims earlier releases put in `~/.local/bin`; see
  [Standalone pnpm](#standalone-pnpm);
- configure user-level pnpm supply-chain hardening defaults that delay newly
  published dependency versions, block exotic transitive dependency sources,
  and fail on unapproved dependency build scripts, in the global config file
  pnpm reports with `pnpm config get globalconfig`; see
  [pnpm Supply-Chain Hardening](#pnpm-supply-chain-hardening);
- install the newest Node.js 26 through fnm on every run and point fnm's
  `default` alias at it, replacing any earlier default; see
  [Node Versions](#node-versions);
- set `git config --global pull.rebase true` so `git pull` rebases local
  commits instead of creating a merge commit; a `pull.rebase` value already in
  the global Git config is left alone with a notice;
- install the OpenAI Codex CLI (`codex`) with pnpm, under those hardening
  defaults, unless pnpm's global bin directory already has it; it never uses
  npm or `sudo` (see [Codex CLI](#codex-cli));
- install the native Claude Code CLI (`claude`) if absent, using the pinned
  release and integrity checks described below;
- install the latest stable Go, and update it on every run (see [Go](#go)),
  which rebuilds gh-agent when it is updated (see [gh-agent](#gh-agent));
- install uv if it is absent (see [Python And uv](#python-and-uv)) and run
  `uv python install 3.14`, which leaves an installed 3.14 alone; the
  uv-managed Python is not made the default `python3`;
- remove the `~/.local/bin/npm` wrapper earlier releases installed, but only
  when it is an unmodified copy; a changed copy is left in place with a notice;
- create `~/.agents`, `~/.codex/skills`, `~/.codex/hooks`, `~/.codex/rules`,
  `~/.claude/skills`, `~/.claude/hooks`, `~/.local/bin`, and
  `~/.config/emi-dev-machines`;
- create `~/.codex/config.toml` if it is missing, with medium reasoning,
  on-request approvals, workspace-write sandboxing without network access, a
  three-agent concurrency limit, fast mode opted out, low output verbosity, and
  memory disabled; on reinstall, re-apply only verbosity and memory settings
  for supported TOML syntax, preserving other user keys and backing up changed
  files (see [Codex CLI](#codex-cli));
- create `~/.codex/hooks.json` if it is missing, enabling the npm and Git guards
  for Codex, or add a missing Git guard to an existing file after backing it up,
  and install `~/.codex/hooks/npm-guard.mjs`, `~/.codex/hooks/git-guard.mjs`,
  and `~/.codex/rules/pnpm-only.rules`;
- create `~/.claude/settings.json` if it is missing, with sessions starting in
  bypass-permissions mode (full machine access, no prompts) on Ubuntu and in
  auto mode on macOS (see [Claude Code](#claude-code)), an inspection
  command allowlist, deny rules for env and secret files, `.envrc`, `~/.ssh/`,
  git commands that discard uncommitted work or force-push, and agent npm and
  npx package commands, the npm and Git guards as its only enabled hooks, automatic
  memory and background memory consolidation disabled, and concise output; on
  reinstall, merge the seed into existing settings, preserving user-only keys
  and backing up changed files;
- install `~/.agents/AGENTS.md` on a fresh machine and refresh it from the seed
  on every full installer run, together with its topic files. Together they cover
  running independent work in parallel by default; the
  required `mr-pr-description` skill and no attribution footer for pull request
  descriptions; fetching origin and fast-forwarding the default branch before
  starting work in a Git repository; rebasing instead of merging, including
  rebasing a branch that conflicts with its base, the default branch or the
  integration branch, and pushing it with
  `--force-with-lease --force-if-includes`; merging pull requests only with
  `gh-agent pr merge`, only into bases it allows and never by merge commit,
  leaving pull requests into protected bases for a human; sending pull
  requests to an integration branch by default and keeping it current without
  asking; deleting the Python
  environments an agent
  created once it no longer needs them or the work is complete, while keeping
  environments it did not create or the user asked to keep; when writing or
  setting up database tests, running them in parallel against a local,
  throwaway database, with a run against the hosted database kept as a
  pre-merge check where behavior depends on it; looking up current
  documentation with `find-docs`, from the vendor's first-party docs with
  Context7 as a last resort, before answering any software
  engineering question, including conceptual overviews and comparisons, and
  before writing or changing code that uses a library, framework, or tool;
  recording what each audit or
  review fix teaches, and why the accepted fix won, in the
  repository's agent guidance; and the tools
  inventory (connected services, local service tools, Codex local tools, how to
  check availability, and confirming before any write to an external service
  except a merge the merging rule allows and integration branch upkeep); back up a differing file next
  to it as `AGENTS.md.backup-<timestamp>` before replacement, leaving identical
  files and symlinks alone;
- make `~/.codex/AGENTS.md` a symlink to `~/.agents/AGENTS.md`, so Codex reads
  the shared instructions; back up a regular file there as
  `AGENTS.md.backup-<timestamp>` before replacing it with the link, and leave
  any existing symlink alone (see [Codex CLI](#codex-cli));
- install `~/.claude/CLAUDE.md` the same way as `~/.agents/AGENTS.md`,
  importing `~/.agents/AGENTS.md` first and then adding the Claude Code-only
  workflow: monitoring updates about every 5 minutes with cleanup when
  monitoring ends; back up a differing file as `CLAUDE.md.backup-<timestamp>`;
- copy every skill in `skills/` into both `~/.codex/skills` and
  `~/.claude/skills`;
- copy the shared Git and npm guards into `~/.claude/hooks`, where the settings
  seed enables both;
- warn when Node, the Git guard, or the hook that runs it is
  missing for either client;
- run bws-agent's installer, which installs the pinned `bws` CLI, creates the
  private `~/.config/bws` directory, installs `bws-secret-run` and its helper
  into `~/.local/bin`, copies the bws guard hook into `~/.claude/hooks` without
  enabling it, installs the `bws-env` skill, and removes the `project-devctl`
  earlier releases installed; see [BWS Agent](#bws-agent);
- install a `git-proceed` discovery shim into `~/.local/bin/git-proceed`;
- install `agent-records` into `~/.local/bin/agent-records`, which runs the
  tool that ships with the installed `records` skill;
- install `integration-branch` into `~/.local/bin/integration-branch`, which
  runs the tool that ships with the installed `git-proceed` skill;
- install `suite-slot` into `~/.local/bin/suite-slot`;
- copy `shell/common.sh`, `shell/bashrc.custom`, `shell/zshrc.custom`, and
  `shell/profile.custom` into
  `~/.config/emi-dev-machines`;
- migrate a machine set up before the project was renamed from
  machine-bootstrap: the old `# machine-bootstrap custom commands` source block
  in `~/.bashrc` or `~/.zshrc` is replaced in place with the
  `emi-dev-machines` block, after a timestamped backup of the rc file, and the
  installer prints the backup path. A start marker without its end marker is
  left unchanged with a warning. The old `~/.config/machine-bootstrap`
  directory is reported but never removed, since it may hold your edits;
- load fnm in shells that load the managed rc block, on either platform, when
  fnm's data directory (`$FNM_DIR`, else `$XDG_DATA_HOME/fnm`, else
  `~/.local/share/fnm`) or Homebrew's bin holds an executable `fnm`, and put
  fnm's Node ahead of Homebrew's and of an nvm Node your own rc still loads.
  The block no longer loads nvm;
- prepend `~/.local/bin`, `$PNPM_HOME/bin`, and `$PNPM_HOME` to `PATH` so
  bootstrap commands, the standalone pnpm, and pnpm global package binaries
  take precedence;
- define an `npm` shell function in shells that load the managed rc block
  (normally interactive shells) that refuses hand-typed
  `npm install`, `npm i`, `npm add`, `npm ci`, and `npm update`;
- back up existing overwritten files with a timestamped suffix, and back up
  replaced skill directories into `~/.codex/skills-backup` and
  `~/.claude/skills-backup` so a backup copy is never loaded as a duplicate
  skill.

The Ubuntu installer also:

- updates the apt package index and installs only the required packages,
  including `jq` and the system Python packages `python3`,
  `python3-dev`, `python3-pip`, `python3-venv`, and `python-is-python3`; it
  does not perform a full system upgrade;
- installs the latest stable Go into `/usr/local/go` from go.dev, replacing
  an older toolchain there, and verifies the archive's signature first; see
  [Go](#go);
- installs uv 0.13.7 into `~/.local/bin` when no `uv` is on `PATH` or there,
  by downloading uv's official installer to a file, verifying it against the
  checked-in SHA-256, and running it with `UV_NO_MODIFY_PATH=1` so it does not
  edit rc files; the installer verifies the uv archive it downloads and writes
  the receipt `uv self update` needs;
- installs `unattended-upgrades`;
- enables unattended Ubuntu security updates for post-bootstrap maintenance,
  limited to the Noble security pocket with automatic reboots disabled;
- installs fnm 1.39.0 into `~/.local/share/fnm` (`$XDG_DATA_HOME/fnm` when
  `XDG_DATA_HOME` is set, or `$FNM_DIR`) when no `fnm`
  is on `PATH` or there, by downloading its release zip for x64 or arm64 and
  verifying it against the checked-in SHA-256 before unpacking; this step
  needs no `sudo` and edits no rc file;
- links `/usr/local/bin/claude` to `~/.local/bin/claude` with `sudo`, so
  `claude` runs in the shell that ran the installer; see
  [Claude Code](#claude-code);
- appends a guarded source block to `~/.bashrc` if it is missing, and another
  to `~/.profile` that puts fnm's default Node on `PATH` for login shells that
  skip the interactive part of `~/.bashrc`, such as the ones editors and
  remote launchers start. Both rc files are backed up first. bash reads
  `~/.bash_profile` or `~/.bash_login` instead of `~/.profile` when either
  exists, so on such a machine the login-shell block does not run.

The macOS installer also:

- verifies the Xcode Command Line Tools are present and stops with instructions
  if they are missing, since they provide the `git` used to clone this repo;
- installs Homebrew when it is missing, by downloading Homebrew's official
  installer to a file and running it non-interactively (never piping it into a
  shell); this step is privileged and may prompt once for the sudo password;
- installs the Go toolchain with Homebrew when its formula is missing, and runs
  `brew upgrade go` otherwise, unless the formula is pinned with `brew pin go`;
- installs `jq` with Homebrew when its formula is not already installed;
- installs `uv` with Homebrew when the formula is absent and no executable
  `uv` is on `PATH` or in `~/.local/bin`;
- installs `fnm` with Homebrew when no executable `fnm` is on `PATH` or in
  fnm's data directory and the formula is absent; it no longer installs nvm and
  never removes an existing `~/.nvm` (see [Node Versions](#node-versions));
- merges `claude/config/settings.macos.json` over the settings seed after Node
  is installed, so sessions start in auto mode (see [Claude Code](#claude-code));
- appends a guarded source block to `~/.zshrc`, and to `~/.bashrc` only when a
  `~/.bashrc` already exists;
- leaves macOS Software Update settings untouched. See
  [macOS Security Updates](#macos-security-updates).

### Step 7: Reload and verify

Reload the shell after installation so the managed `PATH` order, `git-sync`,
and the other shell commands load. On Ubuntu, `claude` already runs before the
reload, while `node` and `npm` come from fnm and need it, and so does `codex`,
which comes from pnpm's global bin directory and runs `node`. The agent
guard hooks run `node` too, so reload before relying on it. Reload on
Ubuntu:

```sh
source ~/.bashrc
```

On macOS:

```sh
source ~/.zshrc
```

Verify the runtime tools:

```sh
node -v
go version
jq --version
npm -v
pnpm -v
bws --version
gh-agent auth status
codex --version
uv --version
uv python list --only-installed
```

On Ubuntu, `python3 --version` should report the system Python 3.12 and
`python` should run the same interpreter.

`type npm` should report a shell function; `npm -v` still reaches the real npm.
On both platforms `node -v` should report the newest 26.x release fnm
installed. The managed shell block runs `fnm env` (see
[Node Versions](#node-versions)) and then moves fnm's per-shell bin ahead of
other Node directories, such as fnm's `default` alias bin, Homebrew's bin, and
an nvm Node your own rc loads, so `fnm use` takes effect and a `node` formula
that Homebrew installs as a dependency of another formula (for example
`shopify-cli`) does not replace fnm's Node. `~/.local/bin` and
`$PNPM_HOME/bin` stay first, so the bootstrap's commands and the standalone
pnpm win over the copies inside the active Node version.

Verify the pnpm security defaults:

```sh
pnpm config get minimumReleaseAge
pnpm config get minimumReleaseAgeStrict
pnpm config get blockExoticSubdeps
pnpm config get strictDepBuilds
```

Verify that `git pull` rebases:

```sh
git config --global --get pull.rebase
```

On Ubuntu, verify unattended security updates:

```sh
systemctl is-enabled apt-daily-upgrade.timer
```

```sh
apt-config dump | grep -E 'APT::Periodic::(Update-Package-Lists|Unattended-Upgrade)|Unattended-Upgrade::(Allowed-Origins|Automatic-Reboot)'
```

## Manual Setup After Install

Some machine state cannot be safely automated because it requires browser
login, a GUI installer, or project-specific remote URLs.

### macOS Manual Prerequisites

The Xcode Command Line Tools are required and deliberately not automated. They
provide `git`, which is needed to clone this repo at all, and installing them
opens a GUI installer that cannot be driven safely from a script. The installer
checks for them and stops with this instruction when they are missing:

```sh
xcode-select --install
```

Step 3 builds gh-agent with Go before this repository is cloned, so on a new
Mac install Homebrew from its official `.pkg`
(<https://github.com/Homebrew/brew/releases/latest>) and run `brew install go`
first. The installer then leaves Homebrew alone and upgrades Go on every run,
unless you pinned it with `brew pin go`.

The installer still installs Homebrew when it is missing. Homebrew has no
version-pinned, signed artifact that stays valid — it updates itself the first
time it runs — so its official installer is the only supported path. The
installer downloads that script to a file and runs it non-interactively rather
than piping it into a shell, and gates the whole step on Homebrew being absent.
Installing Homebrew is privileged, so the run may prompt once for the sudo
password. The managed shell block then adds Homebrew to `PATH` for future
shells, so `brew` and the `go` toolchain it installs stay available. If you ever
need it on `PATH` in a shell that predates the install, run:

```sh
eval "$(/opt/homebrew/bin/brew shellenv)"
```

### macOS Security Updates

The Ubuntu installer enables `unattended-upgrades` for the security pocket. The
macOS installer deliberately configures nothing equivalent: Software Update
policy is owned by the user or by an MDM profile, and a bootstrap script should
not quietly take it over.

Set it in System Settings > General > Software Update > Automatic Updates.
Enabling "Install Security Responses and system files" is the closest match to
the Ubuntu policy, because it takes security patches and XProtect data without
installing macOS version upgrades.

Confirm the current settings without changing them:

```sh
defaults read /Library/Preferences/com.apple.SoftwareUpdate
```

### Node Versions

Both platforms manage Node with fnm instead of a system package, so a developer
can switch versions per project and global packages need no `sudo`. Ubuntu
installs fnm from its checksum-pinned release zip; macOS installs it with
Homebrew, fnm's supported install there. An fnm already on `PATH` or in fnm's
data directory is never replaced.

Every full installer run installs the newest Node.js 26 release
(`fnm install 26`) and points fnm's `default` alias at the newest installed
Node 26 (`fnm default 26`). That replaces any earlier default, including one you
chose, so re-running the installer is how a machine moves to a newer Node 26.
It does not pin any project. The Node major line is `NODE_MAJOR` in
`scripts/lib/common.sh`.

The managed shell block runs `fnm env --use-on-cd` on every new shell when
fnm's data directory (`$FNM_DIR`, else `$XDG_DATA_HOME/fnm`, else
`~/.local/share/fnm`) or Homebrew's bin holds `fnm`, so the shell starts on the
default Node and switches on `cd` into a directory with a `.node-version`,
`.nvmrc`, or `package.json`. An fnm installed anywhere else is used by the
installer but not loaded by the managed block; load it from your own rc.
Switch by hand as usual:

```sh
fnm install 24
```

```sh
fnm use 24
```

Switching the active version does not bypass the pnpm guards: the interactive
`npm` function and the agent npm guard both apply to whichever npm is active.
Codex is installed with pnpm, outside every Node version, so switching or
uninstalling a Node leaves it in place; it runs with whichever `node` is active
(see [Codex CLI](#codex-cli)).

Trade-offs:

- fnm downloads Node from nodejs.org over HTTPS but does not check the
  archive's checksum. nvm, which macOS used before, did check it, and apt
  checked NodeSource's signature on Ubuntu. fnm itself is verified, by
  checksum on Ubuntu and by Homebrew on macOS.
- On Ubuntu, Node is reachable in interactive shells, through the `~/.bashrc`
  block, in login shells, through the `~/.profile` block, and in programs they
  start. The agent guard hooks depend on that, since they run `node`.
  Nothing is installed at `/usr/bin/node`, so cron jobs, system services,
  `sudo`, and a plain non-login `ssh host command` do not see it, and an agent
  started from one of those runs its hooks without Node, so the npm and Git
  guards do not apply.
- macOS adds no login-shell block for Node. fnm's Node is on `PATH` only in
  shells that load `~/.zshrc`, which Terminal's login shells do, and in
  programs they start. An agent started outside one, for example by an app
  launched from the Dock, runs its hooks without Node, so the npm and Git
  guards do not apply there.

#### Moving a Mac from nvm to fnm

Earlier releases installed nvm and Node 24 on macOS. The installer no longer
installs or loads nvm, and it never deletes `~/.nvm` or edits your own rc
lines, because both are yours. After a full install, fnm's Node wins in new
shells, but a `~/.zshrc` that still loads nvm keeps two managers running, and
an nvm hook that runs `nvm use` on `cd` puts nvm's Node back in front after
each `cd`. fnm reads `.nvmrc` files itself, so nothing is lost by removing nvm:

1. List the global packages you installed into nvm's Node versions, and
   reinstall the ones you still use with `pnpm add -g`:

   ```sh
   ls ~/.nvm/versions/node/*/lib/node_modules
   ```

2. Back up `~/.zshrc`, then delete the lines that set `NVM_DIR`, source
   `nvm.sh` or nvm's `bash_completion`, and any nvm `chpwd` hook such as
   `load-nvmrc`.
3. Remove nvm and its Node versions:

   ```sh
   rm -rf ~/.nvm
   ```

4. Open a new shell and check that `command -v node` points into fnm's
   directories and `node -v` reports a 26.x release.

A machine set up by an earlier Ubuntu release keeps its NodeSource `nodejs`
package, its apt source, and the Codex package installed with `sudo npm`; the
installer no longer manages them and does not remove them. fnm's Node wins in
new shells, and the installer adds its own Codex with pnpm, which comes ahead
of the old one on `PATH`. To remove the old copies:

```sh
sudo npm uninstall --global @openai/codex
sudo apt remove nodejs
sudo rm /etc/apt/sources.list.d/nodesource.sources /usr/share/keyrings/nodesource.gpg
```

### BWS Agent

The Bitwarden Secrets Manager workflow is not part of this repository. The
bws-agent project owns the pinned `bws` CLI install, the `~/.config/bws`
directory, `bws-secret-run`, the Claude Code bws guard, and the `bws-env`
skill. Its README is the contract for all of them, including how accounts are
added and how humans and agents run BWS-backed commands.

Each full install runs bws-agent's `scripts/install.sh` from a checkout chosen
in this order:

1. the directory named by `BWS_AGENT_DIR`, when that variable is set;
2. a fresh clone of `BWS_AGENT_REPO` at exactly `BWS_AGENT_COMMIT`, when
   `scripts/lib/common.sh` sets them;
3. `~/projects/bws-agent`.

bws-agent has a GitHub repository, but `BWS_AGENT_REPO` and `BWS_AGENT_COMMIT`
are still empty, so the installer uses the local checkout, which
[Step 4](#step-4-clone-the-repositories) makes a git clone. A local checkout is
not pinned: the installer runs whatever that directory holds. Set both values
together; a pinned clone goes over HTTPS
through gh-agent's git credential helper. A missing checkout or a failing
bws-agent installer stops the full install.

The installer creates no BWS account. gh-agent's account file is added in
[Step 3](#step-3-install-gh-agent-from-a-zip). After the first install, add each
project account's access token as `~/.config/bws/<account>.env` and map its directory
in `~/.config/bws/directories`, as bws-agent's README describes under
"Accounts". `bws-secret-run` refuses every directory until then. A machine set
up by an earlier release keeps its `~/.config/bws/project.env`; give it a map
with the one line `project /` to keep using that account everywhere.

Then check that `bws` itself runs:

```sh
bws --version
```

On macOS, bws-agent puts `bws` in `~/.local/bin`. The managed shell block adds
that directory to `PATH` after a shell reload.

### gh-agent

gh-agent is the GitHub CLI agents use on this machine, and the machine's only
GitHub credential. It is a separate project, installed by hand in
[Step 3](#step-3-install-gh-agent-from-a-zip) because it is what gives git access
to the private repositories, this one included. This bootstrap neither installs
nor updates it. gh-agent's README is the contract for its setup, token
permissions, policy, and the guardrails it adds to repositories.

This bootstrap relies on three things:

- `~/.config/bws/gh-agent.env` holds the access token of gh-agent's BWS machine
  account. gh-agent reads it itself and fetches its GitHub token on every run,
  from any directory, so it needs no line in `~/.config/bws/directories` and no
  `bws-secret-run`. The Claude Code settings seed denies reads of
  `~/.config/bws/**` as a backstop; interpreters and wrapped commands can still
  read the file, as [Claude Code](#claude-code) explains, so the token's
  protection is that agents never need to read it.
- `gh-agent auth setup-git` makes git ask gh-agent for the token whenever it
  talks to `https://github.com`. Cloning and pulling this repository, bws-agent,
  and gh-agent depend on it, so the token needs Contents read access to all
  three.
- Agents open and update GitHub pull requests with gh-agent through the
  `github-pr` skill. The `gh` CLI is not installed.

To update gh-agent, pull its checkout and rebuild:

```sh
git -C ~/tools/gh-agent pull
~/tools/gh-agent/install.sh
```

### Go

Both installers keep Go on the latest stable release, which also builds
gh-agent.

On Ubuntu, Go comes from go.dev, not apt. Every run of `scripts/install.sh`
reads the latest stable version from `https://go.dev/VERSION?m=text` and, when
`/usr/local/go` holds an older release or nothing, downloads that release's
archive from `https://dl.google.com/go/`. No version or archive checksum is
checked in, because the version follows go.dev. What is checked in is the
signer: the installer verifies the archive's detached `.asc` signature with
Google's Linux package signing key, and accepts it only when the signing key's
primary fingerprint is `EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796`
(`GO_SIGNING_KEY_FINGERPRINT` in `scripts/install.sh`). It also checks that the
archive holds the announced version. It unpacks the archive next to
`/usr/local/go` with `sudo`, swaps it in, and deletes the previous toolchain;
a failed download or verification leaves the previous toolchain in place.

The Ubuntu installer leaves `/usr/local/go` alone when it is a symlink or holds
a newer release, such as a release candidate, and stops with an error when it
exists but is not a Go toolchain. An interrupted swap puts the previous
toolchain back. On Linux, the managed shell block puts `/usr/local/go/bin`
ahead of `/usr/bin` whenever that directory exists, so an older apt
`golang-go` cannot shadow it. On macOS it does not, so a go.dev `.pkg` left in
`/usr/local/go` cannot shadow Homebrew's Go. Earlier releases
of this bootstrap installed `golang-go`; the installer leaves that package in
place, and `sudo apt remove golang-go` removes it. `machine-update` upgrades
apt packages only, so rerun `scripts/install.sh` to pick up a new Go release.

On macOS, Homebrew's `go` formula is the latest release. The installer installs
it when missing and runs `brew upgrade go` on every later run. A formula pinned
with `brew pin go` keeps its version.

### Python And uv

uv manages Python versions and project environments on both platforms. Both
installers run `uv python install 3.14`; uv verifies the download against
checksums built into uv. The uv-managed Python is not the default `python3`, so
select it per project with `uv python pin 3.14`, a `.python-version` file, or
`uv run --python 3.14`.

Ubuntu installs uv with uv's own installer, pinned to one release by the
installer script's checksum (`UV_VERSION` and `UV_INSTALLER_SHA256` in
`scripts/install.sh`; bump them together). Ubuntu also keeps the system
`python3` from apt, with `pip`, `venv`, development headers, and the `python`
command, because Ubuntu tools and other system packages expect it.

macOS installs uv from Homebrew instead. uv's installer does not check the
binary's Apple code signature, and the bootstrap requires that check for
downloaded macOS binaries. Homebrew verifies its own bottles, as it does for Go
and jq. macOS deliberately installs no Homebrew `python`: the uv-managed
Python covers development, and the Command Line Tools keep `/usr/bin/python3`
for system use.

Both installers use an executable `uv` on `PATH` first, then look in
`~/.local/bin`. Python setup uses the same lookup, so a fresh install works
before the first shell reload. Update a standalone uv with
`uv self update` and a Homebrew uv with `brew upgrade uv`.

### Codex CLI

Both installers install the `codex` command with pnpm, into pnpm's global bin
directory (`$PNPM_HOME/bin`), by running the same command as `codex-update`:

```sh
pnpm --config.minimum-release-age=0 add -g @openai/codex@latest
```

They run it from `/`, so no project's `packageManager` field or pnpm settings
apply, and only after the [pnpm supply-chain hardening](#pnpm-supply-chain-hardening)
defaults are written. The release-age override lifts the 7-day delay for this
one install, as it does for `codex-update`, so a Codex release under a week old
is not refused. Codex ships no install scripts, so `strictDepBuilds` lets it
through without an approval. An executable `codex` already in pnpm's global
bin directory is kept, because `codex-update` moves it forward. A `codex`
elsewhere on `PATH` does not count, so the installer adds the pnpm copy, which
the managed shell block puts ahead of it.

Because it lives outside every Node version, Codex stays installed when you
switch Node with fnm, when a project's `.nvmrc` or `.node-version`
switches it for you, and when you uninstall a Node. Its launcher is a Node
script, so it runs with whichever `node` is active and needs one on `PATH`.

Earlier releases installed Codex with npm inside the default Node, fnm's on
Ubuntu and nvm's on macOS, where it disappeared whenever another Node was
active. The installer leaves that copy alone. To remove it, run this with that
Node active, which is the default one unless you changed it:

```sh
npm uninstall --global @openai/codex
```

Authentication is interactive and remains a manual step:

```sh
codex
```

Follow the login prompts in the CLI.

If `~/.codex/config.toml` is missing, the installer seeds these Codex defaults:

```toml
model_reasoning_effort = "medium"
model_verbosity = "low"
approval_policy = "on-request"
sandbox_mode = "workspace-write"

[features]
memories = false

[agents]
max_concurrent_threads_per_session = 3

[sandbox_workspace_write]
network_access = false

[notice]
fast_default_opt_out = true
```

On every full install on Ubuntu and macOS, existing regular Codex config files
have only `model_verbosity = "low"` and `[features]`'s `memories = false`
re-applied. The top-level dotted form `features.memories` is updated in place
when present. Other keys, including the model, approval policy, and sandbox
mode, remain user-owned. Changed files are backed up next to the original as
`config.toml.backup-<timestamp>` and retain their file mode. Unchanged files,
symlinks (including dangling ones), and non-regular files are left alone.
Review other defaults manually if an existing config needs to adopt them.

The Codex config editor is conservative: it warns with the file path and leaves
the entire file untouched, without a backup, if it contains triple-quote
delimiters (`"""` or `'''`), quoted forms of `model_verbosity`, `features`, or
`memories`, or a `model_verbosity` assignment whose value is not a simple
single-line basic or literal string. These quote checks also apply to comments
and other string content. Only a plain `[features]` table or a root-level
`features.memories = true|false` assignment is supported; other `features`
dotted keys, inline tables, and subtable or array-table headers also trigger
the skip. Apply the two managed settings manually in these files.

Reinstalling re-applies the managed memory and concise-output values for both
Codex (when its syntax is supported) and Claude Code. If you re-enable memory or
change the managed output style, the next full install resets those values,
with a backup. A `--skills-only` refresh does not change these settings.

Every full install also writes `~/.agents/AGENTS.md`, the global instructions
every agent on the machine shares. It is installed with mode 644 on a fresh
machine and refreshed from `agents/config/AGENTS.md` on every full installer
run. A differing file is backed up next to it as
`AGENTS.md.backup-<timestamp>`, and the installer prints the backup path.
Identical files create no backup, and symlinks, including dangling ones, are
left alone. To keep custom shared instructions across full installer runs,
keep them in a separate file and make `~/.agents/AGENTS.md` a symlink to it.

Full installs refresh the shared topics in `agents/config/` under `~/.agents/`
with the same backup and symlink behavior. The entry file points to
`database-tests.md` for database fixtures and `tools.md` for service access.
Run a full install to get the topic files. A skills-only refresh leaves them
alone.

Codex reads global instructions only from `~/.codex/AGENTS.md` and cannot
import another file, so the installer makes that path a symlink to
`~/.agents/AGENTS.md`. Claude Code imports the same file, so both clients read
one copy. On a machine that already has a regular `~/.codex/AGENTS.md`, the
installer backs it up next to it as `AGENTS.md.backup-<timestamp>`, prints the
backup path, and replaces it with the link. An existing symlink, live or
dangling, is left alone, and if it points anywhere else the installer prints
where, because Codex then does not read the shared file. Codex prefers a
non-empty `~/.codex/AGENTS.override.md` over `AGENTS.md`, so the installer
warns while that file exists. The link is always written under `~/.codex`, so
with a custom `CODEX_HOME` Codex does not read the shared file.

The shared instructions keep every agent from starting a coding task the user
did not directly ask for. A direct request to make a change, such as "fix X",
is the approval, and so is "proceed with this" after a change was discussed;
the agent does not ask again. Otherwise, for example after a question, a
problem report, a review, an investigation, or a task the agent worked out
itself from a branch name or dirty files, the agent says what it would change, where, and how it would verify
it, then waits for the user's go-ahead. Until then it does only read-only work:
no edits, branches, worktrees, dependency installs, prototypes, or new tests.
It may bring the local default branch up to date, and create the temporary
script that the secret runner needs to run a read-only local service tool,
outside every project, deleting it afterwards.
This holds whether the task would run through `git-proceed` or through a
discovery, diagnosis, testing, or prototype workflow. An approval covers the
task to its end, including the fixes its review loop makes, and a subagent
works under the approval given to the session that launched it.

The shared instructions also tell every agent to run independent work, such as tool
calls, searches, builds, tests, and subagents, in parallel by default, and to
stay sequential only when one step needs another's result, when two tasks
would edit the same files or state, or when splitting the work would lower its
quality. They also require the `mr-pr-description` skill before writing or
updating pull request titles or descriptions and override any client's default PR
attribution footer, without changing commit-message trailers. Before starting a
task in a Git repository, every agent fetches origin and fast-forwards its
detected default branch, pulling when on that branch or updating it without
switching an existing task branch, worktree, or detached HEAD. This includes
Codex runs that Claude Code launches and Claude Code subagents. This
start-of-task update never forces: failures leave the branch unchanged and work continues on the current
state unless the user says otherwise. Agents integrate changes by rebasing,
never with merge commits, and pull with `--rebase`. When a branch conflicts
with the default branch, for example after another pull request merged first,
needs changes that landed there, or is rejected because its remote moved, the
agent rebases it onto `origin/<default>`, resolves the conflicts, reruns the
project's checks, and pushes with `git push --force-with-lease
--force-if-includes origin HEAD`. A branch whose base is an integration
branch is rebased onto that branch instead, as
[Integration Branches](#integration-branches) describes.
`--force-if-includes` matters because agents
fetch before every task: a lease alone would compare against the just-fetched
ref and could overwrite someone else's push. Plain `--force` and force-pushing
the default branch stay off limits, and a lease push that is still rejected
after one fetch, rebase, and retry is reported instead of forced. Humans still
merge pull requests into the default branch and the other bases gh-agent
protects. Missing origin or an undetectable default
branch skips the step. Under the seeded workspace-write sandbox, which has no
network access, Codex's fetch fails or asks for approval. A failed or declined
fetch is handled like any other fetch failure. Every agent also deletes each
Python environment it created, explicitly or as a side effect of tools such as
`uv sync`, `uv run`, Poetry, tox, or nox, once it no longer needs it and at the
latest before its final report. Environments that existed before the task, that
the user created, or that the user asked to keep stay in place, as do tool
caches, `uvx` and `uv run --with` environments, and `pipx` installs. The final
report names what the agent removed or kept. The `database-tests.md` topic
explains the following rules. Agents that write database tests,
or set up or change how a project runs them, point the tests at a database on
the local machine that the test run creates and deletes, so they need no
secrets and can run after every change. A project's existing local setup stays.
A new setup can bring its own database, such as PGlite in process or
PostgreSQL in a container, or use a PostgreSQL server installed on the
machine; PGlite serves only tests without concurrent connections. The
bootstrap does not install PostgreSQL. An agent installs it only from apt on
Ubuntu or Homebrew on macOS, after asking the user, preferring the production
major version when those packages provide it, and never adds a package
repository or signing key to get another version. Only a server started for
the run alone, such as a container or one initialized in a temporary
directory, may turn off `fsync`; on a server shared with other databases, the
run creates and drops its own database. Each test or test file gets its own
data so the runner can run them in parallel, and concurrent agents and
worktrees use separate databases. Where
behavior depends on the hosted database, a run against it stays as a pre-merge
check, using the one the repository names or reporting that it names none.
Agents add new tests to a project whose database tests run only remotely, and
move that setup to a local database only when the task covers test setup or
speed; otherwise they propose the move in their report. Any software
engineering question, including a conceptual overview or a comparison, starts
with the `find-docs` skill and a lookup of every library it names in the
vendor's first-party docs, with Context7 only as a last resort, never an answer
from training data. Code work does too: before the first edit,
agents read the project's context and the version it uses, look up each API
and pattern the change relies on, and treat passing type checks and lint as
proof the code compiles, not that it follows the docs. Their reports name the
sources the work relied on and flag anything built without a lookup. When an
agent fixes an audit or review finding, it updates the guidance to point to
the design that owns the decision, explains what still needs judgment and
retires obsolete instructions. Unless the reason is self-evident, it explains
why the fix won and what would justify reconsidering it. Lessons go in the repository's `AGENTS.md` or
the files it points to, with `CLAUDE.md` kept for Claude Code-only lessons and
a decision's rationale going into the repository's decision records when it
keeps them. A repository without agent guidance gets an `AGENTS.md`; a
third-party project gets the rule proposed in the report instead. One-off slips
such as typos are skipped, an existing rule is sharpened rather than repeated,
an audit that only reports proposes the rule with each finding, and the final
report and pull request description name the guidance that changed. Any
change that makes a decision or fixes a bug whose cause was not obvious, by
any route, also writes a decision or bug record in the same change and guards
the bug with the strongest guardrail that fits, as
[Decision And Bug Records](#decision-and-bug-records) describes; the incident
goes in the record, not the guidance. The entry file points to `tools.md` for service access. It keeps the local
command search and external write consent rules in view on every task.

The installer also seeds `~/.codex/hooks.json` when it is missing, adds a
missing Git guard to an existing one, and refreshes
`~/.codex/rules/pnpm-only.rules` on every run; see [Git Guard](#git-guard) and
[pnpm Only](#pnpm-only), including the one-time `/hooks` trust step.

### Integration Branches

By default, a pull request on GitHub goes to the repository's integration
branch instead of its default branch. Agents merge their own pull requests
there with `gh-agent pr merge`, rebase and resolve their own conflicts, and
the owner squash-merges only the integration pull request into the default
branch. Agents decide when to merge from what they can see, such as checks,
review results, risk, and the repository's conventions.

- **What it is:** an `integration/<YYYY-MM-DD>-<n>` branch with an open pull
  request into the default branch titled `Integration: ...`. Names never
  repeat: a new name skips every branch on GitHub and the branch of every
  integration pull request closed the same day. A new branch starts with one empty commit, because GitHub refuses a
  pull request with no commits.
- **The tool:** `integration-branch`, installed into `~/.local/bin`, runs the
  tool that ships with the installed `git-proceed` skill
  (`skills/git-proceed/scripts/integration-branch.mjs`). It uses `git` and
  `gh-agent`, keeps its state in comments on the integration pull request, and
  pushes only to `integration/` branches.
  - `find` prints the active branch and pull request. It is read-only, and the
    only command an agent runs before approval.
  - `ensure` finds it or creates it, and exits 6 when the integration pull
    request conflicts with the default branch, so the agent runs `sync`.
    Every call also moves task pull requests left on an earlier branch,
    including ones GitHub moved to the default branch when it deleted the
    merged branch, found by their base or the `Integration branch: <name>`
    line in their description. It exits 3 when gh-agent refuses to move one,
    after moving the rest.
  - `merge <number>` squash-merges a task, records it, rewrites the
    integration pull request's description, and prints its checks. It
    refuses a task aimed at another base, a draft, a conflict, and the
    integration pull request itself, and exits 5 when the owner merged the
    integration pull request while the task was merging, and 6 when the
    integration pull request now conflicts with the default branch.
  - `rebase` rebases the current task branch onto the integration branch,
    starting after the newest commit it shares with any integration branch,
    including merged ones, whose tips it fetches from GitHub's pull request
    refs, so a task left behind after a squash moves only its own commits.
  - `sync` rebases the integration branch onto the default branch when the
    default branch moved outside it, such as for a hotfix, records the old
    tip, and retries a rejected lease push once. A push GitHub refuses for
    any other reason, such as a branch rule, is reported with git's error.
  - `summary <title> <text>` sets the integration pull request's title,
    `Integration: <title>`, and its short version: what the whole bundle
    changes, written for the owner. The agent that merges a task runs it
    after `merge`, and the newest summary wins. Until one is set, the title
    is the first task's title plus a count of the others.
  - `note <text>` and `describe` keep the integration pull request's
    description current. It is generated, so hand edits are lost. It lists
    each task with its own short version, collects each task's
    `## What needs your decision` and `Before merge:` and `After merge:`
    lines, states the checks in plain words, and names the branch on an
    `Integration branch:` line.
- **When it is skipped:** the user asks for the default branch for a task, or
  the repository's guidance opts out. The tool itself exits 4 when the owner
  exempted the clone from the Git guard's `main` rules, gh-agent cannot write
  to the repository, or the repository does not allow squash merges.
- **Approval:** the upkeep, such as creating the branch, rebasing, moving pull
  requests, and rewriting the integration pull request, is part of any
  approved pull request task and needs no confirmation.
- **Limits:** leave GitHub's "Automatically delete head branches" setting as
  it is; agents handle either setting. If the default branch moves after every
  agent has finished, the integration pull request shows a conflict until the
  next agent task's `ensure` reports it and the agent runs `sync`. gh-agent checks a merge's base but cannot lock
  it, so a task merged at the moment the owner merges can still reach the
  default branch; gh-agent's README describes this limit.

### Full Test Suites

The shared instructions' "Full test suites" section keeps agents from running
whole test suites at the same time. `suite-slot <command> [args...]`, installed
into `~/.local/bin`, waits for the machine's one slot and then runs the command
in place of itself, so input, output, signals, and the exit status are the
command's own.

- Every project, worktree, and client of one user shares the slot: a lock in
  `/tmp/suite-slot-<user id>`, where Codex's sandbox can write too.
- The slot frees itself when the command ends, even if it is killed. A shell
  script passes the lock on to what it starts, so a process it leaves behind
  keeps the slot until it ends; Node-based commands such as `pnpm` do not.
- While waiting it says which directory holds the slot, every 30 seconds. It
  never prints another suite's command, which could hold secrets.
- A suite started by the slot's holder runs at once, so a project's scripts can
  nest, such as `verify` calling `test`. It recognises its holder by
  `SUITE_SLOT_TOKEN` and `SUITE_SLOT_FD`; a task runner that strips the
  environment must pass them on, or the inner suite waits for the outer one.
- It locks with `flock`, or with perl on macOS, which has no `flock` command.
  When it cannot use the lock or say who holds it, it says so and runs the
  command.

A project takes the slot by putting the command in its scripts, such as
`"test": "suite-slot vitest run"`, with a fallback where the command is missing,
such as a hosted build. This repository's `./scripts/check.sh` takes it itself. A
test runner started directly skips the slot.

### Decision And Bug Records

The shared instructions' "Decision and bug records" rule sends agents to the
`records` skill whenever a change makes a decision or fixes a bug whose cause
was not obvious from its symptom. A repository that keeps records has one file
per decision in `docs/decisions/` (context, the choice, rejected alternatives,
when to revisit) and one per such bug in `docs/bugs/` (symptom, cause and
fix). See the [records skill](../skills/records/SKILL.md#choose-the-strongest-guardrail)
for how agents address a cause, choose a check and retire redundant rules.
[Bug classes](bugs/classes.md) describe the protections shared by recurring
bugs and their limits.

`agent-records`, installed into `~/.local/bin`, runs the tool that ships in the
skill at `scripts/agent-records.mjs`, from the Claude Code copy first and the
Codex copy otherwise. It needs Node.js and no packages.

| Command | Behavior |
| --- | --- |
| `agent-records <paths>` | Lists topic files, decisions and bug records, including their Rule and Class pointers and any older lesson. Paths resolve where typed. |
| `agent-records check` | Checks record structure, paths, class guards, links, cited IDs, topic routing, generated indexes and any entry file budget. A description of a guard does not prove coverage. |
| `agent-records index` | Writes the generated index tables and bug-class lists. |
| `agent-records new bug\|decision <title>` | Creates the next numbered record from its template. |
| `agent-records init` | Creates missing configuration, record folders, templates and the classes file. Existing files stay untouched. |

The [configuration guide](../skills/records/SKILL.md#wire-it-into-the-project)
lists the keys in `.agents/records.json`. On older projects, give each class an
`Its guard:` line and remove the retired `guards`, `guardRequirements`, topic
and bullet budgets. Remove calls to `agent-records staged` from hooks. The
old settings and hook call print migration notices. Update the repository's
own record templates too, since `new` uses them. Keep any older lesson until
its Rule points to guidance that covers it.

This repository keeps its own records, backfilled from its pull requests.
`./scripts/check.sh` runs the in-tree tool's check, and fails when a file the
installer copies onto a machine cites a record ID, because the records do not
travel with it.

A full installer run puts the command on `PATH`; a `--skills-only` run
refreshes the skill and its tool but not the command, so an existing machine
needs one full run first. The command is installed per machine, not vendored
into each project, so a project's CI, or a machine without this bootstrap,
does not have it. The skill
has projects skip the records check there with a message rather than fail on
the missing command.

Imported engineering skills that mention ADRs, such as
`improve-codebase-architecture`, still write them where they say
(`docs/adr/`), because imported skills win for the tasks they cover.

### Skill Backup Cleanup On An Upgraded Machine

Older versions of the installer backed a replaced skill up to
`~/.codex/skills/<name>.backup-<timestamp>`, inside the directory the client
scans. Those siblings are still loaded as duplicate skills with the same name as
the live one. The installer no longer creates them and does not delete
user-owned files, so remove any left over from an earlier install:

```sh
ls -d ~/.codex/skills/*.backup-* 2>/dev/null
```

Review that list, then delete the entries you no longer need. New backups go to
`~/.codex/skills-backup` and `~/.claude/skills-backup`, outside the scanned
roots.

### Claude Code

Both full installers (Ubuntu and macOS) install Claude Code 2.1.282 when
`claude` is absent from PATH and `~/.local/bin/claude`. The verified binary is a
regular file with mode 755 at `~/.local/share/claude/versions/2.1.282`, or
`$XDG_DATA_HOME/claude/versions/2.1.282` when `XDG_DATA_HOME` is set.
The launcher at `~/.local/bin/claude` is an absolute symlink to that file,
matching the native installer's layout so Claude Code's updater can replace it.
Existing installations are preserved; a directory, non-executable file, or
broken symlink at the launcher location stops installation rather than being
overwritten. An existing destination version file is also preserved with an
error. The binary is staged on the versions filesystem and verified before
publication, so a failed download, verification, or copy leaves neither a
partial version file nor a launcher blocking a retry. `--skills-only` does not
install it.

The installer runs as a child process and cannot add `~/.local/bin` to the
`PATH` of the shell that started it, so on Ubuntu every full install also
creates a root-owned symlink `/usr/local/bin/claude` pointing at
`~/.local/bin/claude`. `/usr/local/bin` is already on the default `PATH`, so
`claude` runs right after the installer finishes. The link
follows the launcher, so Claude Code's updater keeps it current. Re-runs leave
a correct link alone. An existing `/usr/local/bin/claude` of any other kind is
never replaced; the installer prints a notice and you reach Claude with
`source ~/.bashrc` or a new shell instead. The link makes a file in your home
directory runnable from a system path, including for root under `sudo`, so on
a machine shared with other accounts remove it with
`sudo rm /usr/local/bin/claude`. The macOS installer does not use `sudo` and
creates no link, so reload the shell there as Step 7 describes.

The native binaries come from Anthropic's
[release service](https://downloads.claude.ai/claude-code-releases/2.1.282/manifest.json)
for Linux and macOS on x64 and arm64. The bootstrap checks their SHA-256 hashes
against pins in `scripts/lib/common.sh` before installation. On macOS it also
verifies the Apple code signature and Anthropic Developer Team ID `Q6L2SF6YDW`.
The checked-in pin sets the initial version; `claude update` moves the machine forward afterwards. Updating the bootstrap pin requires
updating the version and all four hashes in `scripts/lib/common.sh` from a
verified release manifest. See Anthropic's
[binary integrity documentation](https://code.claude.com/docs/en/setup#binary-integrity-and-code-signing).

Machines set up by the earlier bootstrap may have a regular-file launcher at
`~/.local/bin/claude` instead of a symlink. The installer preserves that file
and does not migrate it. To move to the managed versions/symlink layout, move
the old launcher aside and rerun the platform installer.

For a missing launcher, run the platform installer. If the launcher was removed
by hand but its version file remains, the installer refuses that existing file:
remove the version file before reinstalling, or restore the symlink manually
(replace `2.1.282` with the retained version):

```sh
ln -s "${XDG_DATA_HOME:-$HOME/.local/share}/claude/versions/2.1.282" "$HOME/.local/bin/claude"
```

Relocate an unusable launcher first because installers preserve existing paths.
Run `claude` afterward to authenticate; bootstrap does not sign in for you.
It also manages these machine-level assets in `~/.claude`:

- `~/.claude/skills/`: the same skills installed for Codex, refreshed from
  `skills/` on every install.
- `~/.claude/hooks/`: the npm and Git guards, which the settings seed enables.
- `~/.claude/settings.json`: seeded with mode 600 when missing, with an
  inspection command allowlist, deny rules for `.env`, its private variants,
  and `.envrc`, `*.secret` and `*.token` files, `~/.config/bws/`, `~/.ssh/`,
  git commands that discard uncommitted work or force-push, and agent npm and
  npx package commands, and the npm and Git guard hooks. On Ubuntu the seed sets
  `permissions.defaultMode: "bypassPermissions"`, so every session starts with
  full machine access and no permission prompts instead of Claude Code's
  built-in auto mode, and `skipDangerousModePermissionPrompt: true`, so the
  one-time bypass-mode warning does not block the first session. Deny rules and
  the guard hooks still apply in this mode; allow rules have no effect.
  Claude Code refuses this mode when run as root or under `sudo`. On macOS the
  installer merges `claude/config/settings.macos.json` over the seed, which
  sets `permissions.defaultMode: "auto"` and
  `skipDangerousModePermissionPrompt: false`, so sessions start in auto mode
  and switching to bypass mode shows Claude Code's warning. The macOS merge
  needs node, so it runs after fnm's Node is installed. Every full install
  sets these keys again on both platforms, so to start in another mode, pass
  `--permission-mode` for that session or make `~/.claude/settings.json` a
  symlink, which the installer leaves alone. The seed also sets
  `autoMemoryEnabled: false`, `autoDreamEnabled: false` (background memory
  consolidation), and `outputStyle: "Concise"`. Concise requires Claude Code
  **2.1.237+**. The installer leaves an already-installed `claude` executable
  at its current version; update it manually if it is older. Every full install
  merges the seed into existing regular settings files using Node: objects merge
  recursively, seed scalar values win, and arrays retain existing entries and
  append seed entries not already present by JSON equality. User-only keys
  remain. Changed files are backed up as `settings.json.backup-<timestamp>`
  and written with mode 600. Semantically unchanged files are untouched and
  create no backup. Symlinks and non-regular files are left alone; invalid JSON,
  a non-object JSON document, or unavailable Node leaves the file unchanged
  with a warning. [pnpm Only](#pnpm-only) lists the npm settings.
- `~/.claude/CLAUDE.md`: installed with mode 644 on a fresh machine and
  refreshed from the seed on every full installer run. A differing file is
  backed up next to it as `CLAUDE.md.backup-<timestamp>` before replacement
  with mode 644, and the installer prints the backup path. Identical files
  create no backup. Symlinks, including dangling ones, are left alone. The seed
  starts with `@~/.agents/AGENTS.md`, so Claude Code loads the shared
  instructions described under [Codex CLI](#codex-cli) first, then adds only Claude
  Code workflow: status updates about every 5 minutes while monitoring long
  work. To keep custom instructions across full installer
  runs, keep them in a separate file and make `~/.claude/CLAUDE.md` a symlink to
  it.

Every path rule in the settings seed is anchored with `//` or `~/`. A single
leading slash would anchor the rule at the settings source — `~/.claude` for
user settings — so an unanchored rule would not apply inside projects at all.

The deny rules name specific private env filenames (`.env`, `.env.local`,
`.env.development`, `.env.production`, `.env.*.local`, `.env.staging`,
`.env.test`, and `.envrc`) rather than a broad `.env.*` glob, so committed
`.env.example` templates stay readable. A deny at user scope beats every allow
rule, including an allow for `.env.example`, and cannot be relaxed by a
project's own `.claude/settings.json`, which is why the list stays narrow.
Claude Code does not expand brace patterns such as `.env.{dev,preview}`, so
every name is listed separately; a name that is not listed, such as
`.env.preview`, stays readable.

The git rules deny `reset --hard`, path `checkout` (`checkout -- <path>`,
`checkout <ref> -- <path>`, and a `checkout` whose last argument is `.`),
working-tree `restore` (a last argument of `.`, or `--worktree` or `-W`
anywhere after `restore`),
`clean -f` and `--force`, and force-pushes through `--force`, `-f`, or a
`+refspec`. Each rule is written as `git *<command>*<flag>`, so it matches the
flag anywhere after the subcommand: `git -C <dir> …`, `git reset HEAD --hard`,
and `git clean build -f` are all denied. `git push --force-with-lease` and
`--force-if-includes` stay allowed because the shared instructions require them
after a rebase, and `git clean -n`, `git restore --staged <file>`, branch
creation and switching, and feature-branch pushes stay allowed. Pushes to
`main` are left to the [Git Guard](#git-guard), because no setting lifts a deny
rule and the owner can exempt a clone.

Matching anywhere over-blocks, which is the accepted direction:

- `git clean -n` is denied when an `f` appears anywhere after a dashed
  argument, such as `-nf`, `--exclude=foo`, or a path such as `config/`.
- A branch or path that contains a guarded subcommand's name can trigger a
  rule, such as `git diff feat/checkout-ui -- src/` or
  `git commit -m "clean up" -- file`.
- `git restore --staged .` and other commands whose last argument is `.` are
  denied even when they only touch the index.
- A `git commit -m` message, `git log --grep`, or `git stash push -m` that
  mentions one of these commands is denied; write such a message to a file
  and use `git commit -F <file>`.

`git restore <file>` and `git checkout <file>` without `--` still run, because
a rule broad enough to catch them would also block `git restore --staged` and
ordinary branch switches.

Know the boundary: deny rules are a backstop, not a containment boundary.
`Read` rules block the file tools and common shell readers that name the path
literally, such as `cat`, `head`, `grep`, `sed`, `awk`, `cp`, and `cat < .env`.
They do not see reads by interpreters (`node -e`, `python3 -c`), shell globs
(`cat .e?v`), `bash -c`, `eval`, command substitution, or `xargs`, and Bash
deny rules miss the same wrapped forms of git commands. A dependency or script
a command starts reads files without any check at all. Keep real secrets out of
files agents can reach: treat the `bws-env` skill and `bws-secret-run` as the
operative protection, and enable `bws-guard.mjs` in projects that use BWS
through an agent. bws-agent installs all three. `git-guard.mjs` catches the
shell-wrapped git commands.

The seed does not enable Claude Code's sandbox. On Linux it enforces only
concrete paths, not glob rules such as `//**/.env`, so it does not close the
interpreter gap above, and with filesystem isolation on, `pnpm add` fails with
a read-only store lock and piped `gh-agent` calls lose the BWS token that the
`~/.config/bws` deny rule hides. A project can opt in with concrete paths in
its own `.claude/settings.json`, which the OS enforces for every command and
child process:

```json
{
  "permissions": { "deny": ["Read(/.env)"] },
  "sandbox": {
    "enabled": true,
    "failIfUnavailable": true,
    "allowUnsandboxedCommands": false,
    "filesystem": { "denyRead": ["./.env.local"] }
  }
}
```

On Ubuntu the sandbox needs the `bubblewrap` and `socat` packages; without
them Claude Code warns and runs every command unsandboxed unless
`failIfUnavailable` is set. In bypass-permissions mode, keep
`allowUnsandboxedCommands: false`, and set `network.strictAllowlist: true`
when you restrict network hosts, because otherwise both retries outside the
sandbox and hosts off the allowlist go through without a prompt.

Skills are client-neutral on purpose. Keep them in `skills/` and let both
clients read the same text rather than maintaining per-client copies. The
imported engineering skills keep upstream's wording even where it is
client-specific, as [Imported Engineering Skills](#imported-engineering-skills)
describes; they still ship as one copy for both clients. The
`codex/skills` to `skills` rename is repository-internal: installed Codex skills
still land in `~/.codex/skills/<name>`, so existing machines see no path change.

The seeded `~/.claude/settings.json` allowlist is intentionally machine-wide.
Bypass-permissions mode ignores allow rules, so on Ubuntu the allowlist only
matters in a session started in another mode, such as with
`--permission-mode manual`; on macOS it applies to auto-mode sessions.
Entries are inspection commands, except that `git fetch origin` also refreshes
refs, including the fast-forward-only default-branch update the `AGENTS.md` seed
asks for, which Git refuses when it is not a fast-forward or the branch is
checked out in a worktree. The prefix rule also permits forced refspecs,
`--force`, and `--prune`. The allowlist permits named commands, unlike a hook, which executes
arbitrary code in whatever repository the session happens to be in. The npm and Git
guards are the only hooks the seed enables machine-wide, and they only refuse
commands.

### Git Guard

`hooks/git-guard.mjs` is a deterministic `PreToolUse` guard for the `Bash` tool.

It blocks hook bypasses (`--no-verify`, `-n`), commits on `main`, and pushes
that would land on `origin/main`, including the implicit `git push` from a
`main` checkout, a plain push from a branch that tracks it, and a push of every
branch. It also blocks commands that discard uncommitted work
(`reset --hard`, path `checkout`, working-tree `restore`, and `clean -f`
without `-n`) and force-pushes other than `--force-with-lease`. It strips
quotes from each token so it can inspect commands wrapped in `bash -c`,
`sh -c`, and `eval`.

The seeds enable the Git guard in every repository for both clients. The bws
guard, `bws-guard.mjs`, moved to the bws-agent project, whose installer copies it
to the same directory and whose README documents enabling it. On an existing
machine, a full install merges this entry into `~/.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "node \"$HOME/.claude/hooks/git-guard.mjs\""
          }
        ]
      }
    ]
  }
}
```

For Codex, it adds the same entry to `~/.codex/hooks.json`, with the matcher
`^Bash$` and the copy in `~/.codex/hooks`, unless the file already runs that
copy before shell commands. It goes last, so hooks you already trusted stay trusted. Codex
skips the new hook, with only a startup warning, until you trust it with
`/hooks`; user-level hooks then run in untrusted projects too. A Codex hooks
file that is a symlink, or that the installer cannot read as a JSON hooks file,
is left alone, as is any existing one when Node is unavailable; add the entry by hand.
Keep Codex current with `codex-update`: releases before about 0.170 tell a hook
the session's directory even when a command runs in another one.

To let agents work on `main` in one clone, such as a hobby or experimental
project, run this in it yourself:

```sh
git config --local agents.allowMain true
```

The setting covers that clone's worktrees, is not committed, and must be set
again in another clone, though a copy of the whole directory carries it; `git config --local --unset agents.allowMain` removes
it. It lifts only the rules on `main`, for a plain `git commit` or a plain
`git push` to one of the clone's remotes, when the guard is
sure the command runs in that clone. It never covers a hook bypass, any kind of
force-push, or deleting the remote's `main`, and discarding uncommitted work
stays refused. The guard refuses agent commands that name the setting, except
simple ones that read or remove it, search for it, or commit text about it. An agent set on granting itself the
exemption could still do it, such as through a script or the file tools: this
prevents accidents. `claude/hooks/README.md` lists what the exemption accepts.

A new repository has no exemption, so an agent cannot commit on its `main`
either; it uses a branch, or you exempt the clone.

A client runs commands unguarded when the guard cannot start, for example
without Node on `PATH`. Each full install warns when Node, the guard, or
the hook that runs it is missing, or when Claude Code's hooks are all disabled.

The guard is a backstop, not a security boundary: it can be evaded with exotic
quoting, variables that hold a refspec or directory, or aliases, and over-blocks shell text that merely mentions a guarded command, such
as `echo 'git reset --hard'` or a heredoc. Over-blocking is the accepted
failure direction. `claude/hooks/README.md` documents the details, and
`./scripts/check.sh` runs its tests when Node.js is available.

### Project Hooks

This repository opts in through `.claude/settings.json` for Claude Code and
`.codex/hooks.json` for Codex. Both configurations run the repository's copy
of `git-guard.mjs`, alongside the installed one, and the same check scripts for sessions opened here:

- A `SessionStart` hook records whether `./scripts/check.sh` passes before
  the agent changes anything.
- A `Stop` hook runs `./scripts/check.sh` when the agent tries to finish and
  the recorded baseline passed. A failure sends the agent back with the check
  output. On the third consecutive failure in the same stop sequence, the
  hook reports the failure and lets the turn end.

The check adds about 10 seconds, and any wait for the machine's slot (see
[Full Test Suites](#full-test-suites)), when a session starts and each time the agent
finishes a turn with a passing baseline. If that wait outlasts the client's hook
timeout, the check does not run that time; when that happens as a session starts,
no baseline is recorded and the check is off for that session. The hooks keep their per-session
state in `$TMPDIR`, or `/tmp` when it is unset. Resumed sessions keep their
original baseline. A session start prunes state files untouched for a week.
Claude Code asks you to trust the repository. In Codex, trust the project and
review its hooks with `/hooks`. Codex requires review again when a hook
definition changes. The configuration is checked into this repository and
takes effect without running the installer.

### Cursor

Cursor is not supported by this bootstrap. It provides no Cursor settings,
rules, or skills, and it deliberately leaves any existing user-owned Cursor
configuration untouched.

### pnpm Only

This machine uses pnpm for every package operation:

```sh
pnpm add <package>
pnpm install
pnpm dlx <package>
```

The pnpm policy is enforced where the caller is known, never on `PATH`:

| Who runs npm | What happens |
| --- | --- |
| You, typing in an interactive shell | The managed shell block defines an `npm` function that refuses `npm install`, `npm i`, `npm add`, `npm ci`, and `npm update` and points at pnpm. Other npm commands, and `npx`, pass through. `command npm install` bypasses the function deliberately. |
| A Claude Code or Codex agent | Wherever `node` is on the agent's `PATH` (see [Node Versions](#node-versions)), the `npm-guard.mjs` `PreToolUse` hook refuses every npm subcommand that installs, removes, updates, links, or runs packages (including `npm exec`, `npm init`, `npm create`, and `npm audit fix`) and every `npx` call, and tells the agent to use `pnpm dlx` or `pnpm exec`. Read-only calls such as `npm view` and `npm run` pass. Claude Code deny rules and Codex `forbidden` rules repeat the common cases, and the `pnpm-only` skill explains the policy to agents. |
| A program that runs npm itself | Nothing is blocked. T3 Code's remote launcher, node-gyp, and similar tools reach the real npm. |

Earlier releases installed an npm wrapper into `~/.local/bin`. Being first on
`PATH`, it refused npm for every program, which broke T3 Code's remote install,
while an agent could still bypass it with `/usr/bin/npm` or `npx`. The installer
now removes that wrapper when it is an unmodified copy. A changed copy is left
in place with a notice; delete it by hand once you no longer need it.

The hook reads the command with a small quote-aware shell lexer, so it finds
npm and npx wherever a command can start, including inside `if`, loops, `case`
arms, `$(...)`, and `bash -c`, while quoted text such as a commit message or a
grep pattern is not treated as a command. Like the bootstrap's other guards, it
is a backstop rather than a security boundary: `eval`, variables, or a script
written to disk can evade it, and it may over-block, for example heredoc lines
or anything after a wrapper such as `sudo` or `xargs`.

**Fresh machines** get everything enabled by the seeds. Codex additionally asks
you to trust a new user-level hook once: start `codex`, run `/hooks`, and trust
it. Until then Codex skips the hook, and the rules file still
applies.

**Existing Claude Code settings** gain the seed's permissions, including
bypass-permissions mode on Ubuntu or auto mode on macOS, and both guards on the
next full install, with a backup when changed. To adopt just the npm guard manually, merge these entries into
`~/.claude/settings.json`:

```json
{
  "permissions": {
    "deny": [
      "Bash(npm install:*)",
      "Bash(npm i:*)",
      "Bash(npm add:*)",
      "Bash(npm ci:*)",
      "Bash(npm update:*)",
      "Bash(npm uninstall:*)",
      "Bash(npm exec:*)",
      "Bash(npx:*)"
    ]
  },
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          {
            "type": "command",
            "command": "node \"$HOME/.claude/hooks/npm-guard.mjs\""
          }
        ]
      }
    ]
  }
}
```

**Existing Codex hooks** in `~/.codex/hooks.json` do not gain the npm guard. Add a
`PreToolUse` entry with matcher `^Bash$` and the command
`node "$HOME/.codex/hooks/npm-guard.mjs"` (the seed writes the absolute path),
then trust it with `/hooks`. The rules file needs no merge: Codex loads every
`*.rules` file in `~/.codex/rules`.

Check the Codex rules with:

```sh
codex execpolicy check --rules ~/.codex/rules/pnpm-only.rules -- npx create-vite
```

#### Standalone pnpm

Both installers install pnpm the way pnpm's own installer
(`get.pnpm.io/install.sh`) does, without piping it into a shell. They download
the `pnpm-<platform>-<arch>.tar.gz` archive for one pinned release from pnpm's
GitHub releases, check it against the SHA-256 pinned in `scripts/lib/common.sh`
for Linux and macOS on x64 and arm64, unpack it, and run its built-in
`pnpm pm setup --force --no-modify-path`. The result is a standalone executable
that does not need Node.js, installed in `$PNPM_HOME/bin`. `PNPM_HOME` defaults
to `~/.local/share/pnpm`, and the managed shell block adds `$PNPM_HOME/bin` to
`PATH`, so setup leaves rc files alone.

The pin only sets the first version. If `$PNPM_HOME/bin/pnpm` already exists,
the installers keep it and download nothing, so a rerun never moves pnpm back
to an older release; `pnpm-update` moves it forward. To bump the pin, change
`PNPM_STANDALONE_VERSION` and all four hashes together, using the SHA-256 each
asset shows on the release's GitHub page.

On macOS the checksum is the only check. The installers don't verify an Apple
code signature or Developer Team ID for pnpm, as they do for Claude Code,
because pnpm doesn't sign its macOS builds with a Developer ID. The arm64
binary has only an ad-hoc signature with no Team ID, and the x64 binary is
unsigned. `codesign` would therefore prove nothing the pinned SHA-256 doesn't.

Machines set up by an earlier release had pnpm from Corepack, with symlinks
named `pnpm` and `pnpx` in `~/.local/bin`, ahead of `$PNPM_HOME/bin` on `PATH`.
The installers remove each one while it is still Corepack's own symlink, and
`corepack enable pnpm` recreates them. Any other `~/.local/bin/pnpm` stays, and
the installer warns that it shadows the standalone pnpm. The `corepack` command
stays installed where the Node ships it, such as the nvm Node 24 an earlier
macOS release installed or NodeSource's Node 24 on an older Ubuntu machine.
fnm's Node 26 does not ship it.

Neither installer runs npm: both install Codex with pnpm (see
[Codex CLI](#codex-cli)).

### Terminal Update Commands

Both installers install these commands into `~/.local/bin`. They run only when
invoked; installing the wrappers does not run updates.

| Command | Behavior |
| --- | --- |
| `codex-update` | Runs `pnpm --config.minimum-release-age=0 add -g @openai/codex@latest` to update the pnpm-managed Codex CLI on Ubuntu or macOS. This invocation bypasses the release-age delay without changing the saved pnpm policy; the override key is kebab-case because pnpm CLI `--config.` flags use npmrc key names, and a camelCase key is silently ignored. |
| `pnpm-update` | Runs `pnpm --config.minimum-release-age=0 self-update` from `/` on Ubuntu or macOS, which moves the standalone pnpm to the latest release and never downgrades it. It runs outside any project because inside one with a `packageManager` field, `self-update` changes that field instead; projects with a `packageManager` pin keep their selected version. Like `codex-update`, it bypasses the release-age delay for this one invocation without changing the saved pnpm policy. pnpm must be on `PATH`. |
| `machine-update` | Runs `sudo apt update && sudo apt upgrade -y` on Ubuntu/Debian. It upgrades packages only if the index refresh succeeds, and automatically accepts upgrade prompts. Requires apt and sudo; macOS is unsupported. |

For existing machines, pull the merged changes and copy just these wrappers
without rerunning the full bootstrap. A machine whose pnpm still comes from
Corepack needs one platform installer run first, which switches it to the
[standalone pnpm](#standalone-pnpm): pnpm refuses `self-update` under Corepack,
so the new `pnpm-update` fails there.

```sh
mkdir -p ~/.local/bin
for name in codex-update pnpm-update machine-update; do
  if [ -e "$HOME/.local/bin/$name" ]; then
    cp -p "$HOME/.local/bin/$name" "$HOME/.local/bin/$name.backup-$(date +%Y%m%d%H%M%S)"
  fi
  install -m 755 "bin/$name" "$HOME/.local/bin/$name"
done
```

Run this from the repository root. The normal installers also refresh the
wrappers and back up changed existing copies.

Earlier releases also installed `claude-update`, `uv-update`, and `destroy`.
The installers no longer install or remove them, so copies on an existing
machine stay until you delete them from `~/.local/bin`. Update Claude Code with
`claude update`, and uv with `uv self update` or `brew upgrade uv`. Ensure `~/.local/bin` and the
pnpm global binary directory precede older Codex installations on `PATH`.

### pnpm Supply-Chain Hardening

The installer requires pnpm 11 or newer and writes these user-level defaults to
the global config file pnpm reports with `pnpm config get globalconfig`:
`~/Library/Preferences/pnpm/config.yaml` on macOS and
`~/.config/pnpm/config.yaml` on Linux, or the `config.yaml` that
`PNPM_CONFIG_HOME` or `XDG_CONFIG_HOME` points pnpm at:

```yaml
minimumReleaseAge: 10080
minimumReleaseAgeStrict: true
blockExoticSubdeps: true
strictDepBuilds: true
```

Earlier releases wrote the file to `~/.config/pnpm/config.yaml` on macOS too,
where pnpm never reads it, so the settings did not apply there. The installer
now leaves that file alone and prints a notice when it exists; move any
settings you added to it into the file above, then remove it.

`minimumReleaseAge: 10080` waits seven days before allowing newly published
package versions. Use `1440` minutes only for projects that need faster
dependency uptake.

For pnpm projects, commit matching policy in the root `pnpm-workspace.yaml` so
the repo documents and enforces its expected install behavior:

```yaml
minimumReleaseAge: 10080
minimumReleaseAgeStrict: true
blockExoticSubdeps: true
strictDepBuilds: true

allowBuilds:
  esbuild: true
  sharp: true
```

Review each repo's actual dependencies before approving build scripts. Run
`pnpm ignored-builds` to list dependencies with blocked build scripts, then run
`pnpm approve-builds` to approve or deny them. Commit the resulting
`pnpm-workspace.yaml` and `pnpm-lock.yaml`.

Do not enable this broad escape hatch in project config:

```yaml
dangerouslyAllowAllBuilds: true
```

CI should install from the committed lockfile:

```sh
pnpm install --frozen-lockfile
```

### Git Synchronization

`git-sync` fetches remote changes, pulls fast-forward changes only when the
current branch still has a remote branch, and deletes every local branch whose
remote branch was deleted, since that happens when its pull request is merged
or closed. If the pull or a deletion fails, it still finishes the cleanup and
then exits with an error:

```sh
git-sync
```

- A worktree that has one of those branches checked out is removed with it
  unless it has uncommitted or untracked changes; then the worktree and branch
  are kept and reported. Ignored files such as `node_modules` do not count as
  changes and are removed with the worktree. Worktrees are never force-removed.
- When the current checkout is on a remote-deleted branch and has no changes,
  `git-sync` switches it to the default branch first. If it cannot, for example
  in a linked worktree while the default branch is checked out in another, it
  keeps that branch and asks you to run `git-sync` from another checkout. Run
  from a linked worktree, it likewise keeps a remote-deleted branch that is
  checked out in the main worktree.
- Each deleted branch is labelled `merged`, `squash-merged` (its whole diff
  matches a commit on the default branch), or `unmerged`. Unmerged branches,
  such as those from closed pull requests, are deleted too. A task branch
  squash-merged into an integration branch is usually labelled `unmerged`,
  because the default branch gets one squash of the whole integration branch. Git prints each
  deleted branch's last commit, so `git branch <name> <sha>` restores one.
- `git-sync --prune` is accepted and behaves the same as `git-sync`.
