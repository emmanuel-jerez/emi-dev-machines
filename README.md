# Emi Dev Machines

One repository that turns a fresh Ubuntu VM or Mac into a ready, consistent
developer machine for working with AI coding agents.

## Why this exists

Setting up a new machine by hand is slow and never comes out the same twice.
That matters more when coding agents (Claude Code and Codex) do much of the
work: each machine needs the same tools, the same agent skills and
instructions, and the same safety guardrails, or the agents behave differently
from one machine to the next.

This repository writes that setup down once. Running it on a new machine gives
you the same environment every time, and running it again on an existing
machine brings it up to date without overwriting your own changes.

## What it sets up

- **Developer tools**: Node.js (the newest Node 26 through fnm on both
  platforms, moved forward on every run), pnpm, the latest stable Go, jq, uv
  with Python 3.14, and the Claude Code and Codex CLIs. Python setup can use
  a newly installed uv before you reload the shell. Downloads are pinned to
  a version, or for Go to its signing key, and checked before they are
  installed, except Node itself: fnm downloads it without checking a checksum
  (fnm itself is checked, by checksum on Ubuntu and by Homebrew on macOS).
  nvm is no longer installed; the reference explains how to move a Mac off it.
- **Shared agent skills and instructions**: one set of skills in `skills/` and
  one set of global instructions, installed for both Claude Code and Codex, so
  both agents build and review tools for ordinary mistakes and follow the same workflows (git, pull requests, docs, testing,
  code review). The shared constitution applies to each project and skill.
  It makes checking the result and reporting what happened part of delivery.
  Run the full installer to pick it up on an existing machine. For frontend
  changes, agents [check the layout and use the controls in the running app](docs/reference.md#maintaining-bootstrap-changes).
  The shared instructions point to separate guides for database
  tests, service access, writing and checks in `~/.agents/`. Pull request work runs through the `git-proceed` workflow by
  default unless you say otherwise. When you ask for Git Proceed or for pull requests
  across a plan, you only need to ask once for the agreed work. On GitHub, agents send pull requests to an
  integration branch, merge them there, and fix their own conflicts, so you
  squash-merge one integration pull request into `main` when you are ready.
  Agents wait for your go-ahead before
  starting a coding task you did not directly ask for. Approval covers project
  dependencies. Agents ask before adding or removing plugins or machine-wide
  software. Full test suites take
  turns on a machine, through the `suite-slot` command. Where a repository
  keeps records, they record its decisions and non-obvious bugs, and they
  use `agent-records` to read current rules and find project and shared guides. Agents address recurring
  causes in the design, retire redundant checks and report what they saw
  working and what they could not verify.
- **Guardrails**: Claude Code sessions start in auto mode on macOS and in
  bypass-permissions mode on Ubuntu. Agents use pnpm instead of npm, Claude
  Code is denied common reads of secret files and `~/.ssh`, along with git
  commands that discard
  uncommitted work or force-push, and pnpm waits before installing newly
  published packages. These rules are a backstop, not a sandbox: an
  interpreter or wrapped command can still get past them, so real secrets
  belong in Bitwarden. Agents and `git pull` rebase instead of merging, and a
  rebased branch is pushed with a lease. In every repository, a Git guard for
  Claude Code and Codex blocks commits and pushes to `main`, destructive Git
  commands, and force-pushes without a lease; you can exempt a clone from the
  `main` rules. This repository also configures a verification hook that reports
  newly failing repository checks before the agent finishes.
- **Secrets and GitHub access without stored credentials**: secrets live in
  Bitwarden Secrets Manager. Two companion projects handle them:
  - **bws-agent** installs the `bws` CLI and runs commands with secrets
    injected.
  - **gh-agent** gives git and agents GitHub access using a token fetched from
    Bitwarden, so the machine needs no SSH key or saved GitHub login.
- **Shell conveniences**: `git-sync` for branch cleanup and update commands
  such as `codex-update` and `machine-update`.
- **Safe re-runs**: the installer backs up any file it changes and leaves your
  own configuration alone.

Ubuntu and macOS get the same result. They differ only where the operating
system requires it, for example apt versus Homebrew, or bash versus zsh.

## Install On A New Machine

This repository, bws-agent, and gh-agent are private. A new machine has no
GitHub access yet, so bws-agent and gh-agent arrive as downloaded zips first.
Once gh-agent works, git can clone everything.

### Before you start

- A computer with a browser signed in to GitHub, to download the bws-agent
  and gh-agent zips, and a way to copy files to the new machine, such as
  `scp`.
- gh-agent's project and machine account in Bitwarden Secrets Manager, set up
  as gh-agent's README describes, plus an access token for this machine.
- **macOS only**: the Xcode Command Line Tools (`xcode-select --install`), and
  Homebrew from its official `.pkg`
  (<https://github.com/Homebrew/brew/releases/latest>) followed by
  `brew install go`.

### 1. Install the prerequisites

Paste the contents of the prerequisites script into a terminal:
[`scripts/prerequisites.sh`](scripts/prerequisites.sh) on Ubuntu, or
[`scripts/prerequisites-macos.sh`](scripts/prerequisites-macos.sh) on macOS. On
Ubuntu it installs `git`, `curl`, `unzip`, `nano`, and the latest Go from
go.dev, then prints the `export PATH` line that puts Go on `PATH` for step 3.
On macOS it checks
that the Command Line Tools are present.

### 2. Install bws-agent

Download bws-agent as a zip from GitHub (Code, then Download ZIP), copy it to
the machine, and run its installer:

```sh
mkdir -p ~/projects
unzip bws-agent-main.zip -d ~/projects
mv ~/projects/bws-agent-main ~/projects/bws-agent
~/projects/bws-agent/scripts/install.sh
export PATH="$HOME/.local/bin:$PATH"
```

### 3. Install gh-agent

Save this machine's Bitwarden access token for gh-agent:

```sh
install -m 600 /dev/null ~/.config/bws/gh-agent.env
nano ~/.config/bws/gh-agent.env   # export BWS_ACCESS_TOKEN=...
```

Download gh-agent as a zip the same way, then build it and connect it to git:

```sh
mkdir -p ~/tools
unzip gh-agent-main.zip -d ~/tools
mv ~/tools/gh-agent-main ~/tools/gh-agent
~/tools/gh-agent/install.sh
gh-agent auth status
gh-agent auth setup-git
```

On Ubuntu, run `export PATH="/usr/local/go/bin:$PATH"` first, as the
prerequisites script prints, so the build finds Go. `gh-agent auth status`
should name your GitHub account. The first build downloads Go modules, so allow
network access.

### 4. Clone the repositories

```sh
git clone https://github.com/emmanuel-jerez/emi-dev-machines.git ~/projects/emi-dev-machines
cd ~/projects/emi-dev-machines

rm -rf ~/projects/bws-agent ~/tools/gh-agent
git clone https://github.com/emmanuel-jerez/bws-agent.git ~/projects/bws-agent
git clone https://github.com/emmanuel-jerez/gh-agent.git ~/tools/gh-agent
rm bws-agent-main.zip gh-agent-main.zip
```

The zips are replaced by clones so all three projects update with `git pull`.

### 5. Check the repository

This only validates the files and never changes the machine:

```sh
./scripts/check.sh
```

To check this repository automatically before committing, follow
[Project Hooks](docs/reference.md#project-hooks) once per clone.

For installer development, the separate [Ubuntu watch](docs/reference.md#step-5-validate-the-checkout)
runs the installer in a disposable Docker container.

### 6. Run the installer

```sh
./scripts/install.sh         # Ubuntu
./scripts/install-macos.sh   # macOS
```

Run it again any time to update the machine. Existing machines need a full
install (not `--skills-only`) to apply managed configuration updates such as
restoring Codex skill descriptions. To refresh only the agent skills without
changing configuration, add `--skills-only`.

### 7. Reload the shell and sign in

```sh
source ~/.bashrc   # Ubuntu
source ~/.zshrc    # macOS
```

Then sign in to each agent CLI:

```sh
claude
codex
```

In Codex, use `/hooks` to review and trust the npm and Git guards; until then
Codex runs without them. For sessions in this repository, trust the project and
use `/hooks` for its own Git guard and verification hooks too.

The Git guard keeps agents off `main` in every repository. To let them commit
and push there in one clone, such as a hobby project, run this in it yourself:

```sh
git config --local agents.allowMain true
```

### 8. Add project secrets (optional)

To give a project access to its own secrets, add its Bitwarden access token as
`~/.config/bws/<account>.env` and map the project's directory in
`~/.config/bws/directories`. bws-agent's README describes the details.

## Updating

| Command | What it updates |
| --- | --- |
| `git pull && ./scripts/install.sh` (or `install-macos.sh`) | This setup, including managed Codex and Claude defaults (verbosity and Codex skill descriptions) |
| `claude update`, `codex-update` | The agent CLIs |
| `pnpm-update` | pnpm |
| `uv self update` (Ubuntu), `brew upgrade uv` (macOS) | uv |
| `machine-update` | Ubuntu system packages |
| `git -C ~/tools/gh-agent pull && ~/tools/gh-agent/install.sh` | gh-agent |

## More detail

[docs/reference.md](docs/reference.md) has the full reference: everything each
installer changes, the managed Claude Code and Codex settings, the guardrails
and their limits, the imported engineering skills, how to verify the install,
and recovery steps for older machines.

Agents working in this repository start from [AGENTS.md](AGENTS.md).
