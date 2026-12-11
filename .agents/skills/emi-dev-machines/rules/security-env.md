# Security and environment rules

- **Applies to:** `scripts/`, `shell/`, `hooks/`, `bin/`, `skills/git-proceed/scripts/`, `skills/records/scripts/`, `codex/`, `agents/config/`, `claude/config/`, `.claude/settings.json`, `.codex/hooks.json`

- Follow [Safety Defaults](../../../../AGENTS.md#safety-defaults) for secrets. For secret-backed commands follow the `bws-env` skill's "Running a command that needs secrets" and "Why agents never call `bws` directly".
- The BWS workflow code lives in the bws-agent project: the `bws` CLI install,
  `bws-secret-run`, the bws guard hook, and the `bws-env` skill. Change them there. This repository only references
  bws-agent through `install_bws_agent` and must not carry copies.
- gh-agent, the GitHub CLI agents use, is also a separate project. A new machine
  installs it by hand, from a zip, before it can clone this repository, and
  this repository neither installs nor updates it. `docs/reference.md` and
  the `github-pr` skill document how it is used; change gh-agent itself in its own
  project, and never add a `gh` login or a GitHub token file here.
- Follow [Safety Defaults](../../../../AGENTS.md#safety-defaults) for downloads and pinning exceptions. Verify artifacts in a temporary location against a checked-in checksum or signer before installation. For Go, Ubuntu verifies the detached signature against the pinned fingerprint of Google's Linux package signing key (D0006). A checksum from the download site cannot replace it. Homebrew upgrades the formula on macOS (D0005).
- Treat package repositories and signing keys as security boundaries: document
  the source, scope it to the needed package, and verify the expected key before
  adding it. On macOS that includes verifying a downloaded binary's Apple code
  signature and expected Developer Team ID, not only its checksum. When the
  vendor ships no Developer ID signature (ad-hoc or unsigned, as pnpm does),
  keep the checksum pin and record the exception and its reason in
  `docs/reference.md` (D0007).
- Before documenting a removal command for a package, check whether a system
  package also owns it. NodeSource's Node.js package ships `corepack`, for
  example, so `npm uninstall -g corepack` would delete files dpkg owns (B0005).
- A third-party tool whose only supported install path pipes a script into a
  shell stays a documented manual prerequisite: verify it is present and stop
  with instructions rather than installing it. Homebrew is the exception, under
  `AGENTS.md`'s "Safety Defaults" (D0002).
- Prefer an unprivileged install location. macOS puts the managed wrappers,
  and through bws-agent `bws`, in `~/.local/bin`, so the macOS path needs no `sudo` at all; do not
  add privileged steps it does not need.
- Before replacing a system-wide install with a user-level one, such as a
  package at `/usr/bin` with a per-user version manager, find what ran it
  outside interactive shells: enabled agent hooks, editors, and remote
  launchers. Keep it reachable for them, or document that it no longer is
  (B0009, D0012).
- Replace an installed toolchain or binary by unpacking beside it and moving it
  into place, and restore the previous copy from every exit path, signals
  included (B0002). A privileged staging directory must be readable by the code that
  checks it (B0002). A pasted prerequisites copy of such an install keeps the same
  staging, cleanup trap, and verification steps as the installer (B0004).
- Follow "User configuration" in [Safety Defaults](../../../../AGENTS.md#safety-defaults) for existing files.
- Write a tool's user configuration where the tool reports reading it, such as
  `pnpm config get globalconfig`, not at a path built from Linux or XDG
  defaults: on macOS many tools read `~/Library/Preferences` or
  `~/Library/Application Support` instead (B0027).
- Commands that delete packages, branches, worktrees, or caches must make the
  destructive scope explicit and never fall back to force deletion. A branch
  may be force-deleted only when that is the command's documented scope, as
  `git-sync` does for branches whose remote branch is gone. Worktrees are never
  force-removed.
- Treat Claude Code permission deny rules as a backstop, never as a boundary.
  A `Read` rule stops the file tools and shell readers that name the path, but
  not interpreters, globs, `bash -c`, `eval`, or a dependency a command starts
  (D0020). Do not document or rely
  on deny rules as protecting a secret: real secrets go through bws-agent, and
  `docs/reference.md` keeps the list of known gaps current when rules change.
- List each secret filename in a seeded `Read` deny rule separately. A user-scope
  deny beats every allow, so a broad `.env.*` deny with an allow for
  `.env.example` blocks the template too, and Claude Code does not expand brace
  patterns such as `.env.{dev,test}`, so such a rule matches nothing.
- Write a seeded Bash deny rule for a git command as `git *<command>*<flag>`,
  so the flag matches anywhere after the subcommand, instead of listing
  positions. Prefix rules such as `git push --force:*` or `git reset --hard:*`
  miss `git -C <dir> push`, `git reset HEAD --hard`, and `git clean build -f`
  (B0014, D0017). Verify a changed rule
  list in a live headless session against a throwaway repository, with both
  commands that must be denied and everyday commands that must still run;
  reading the patterns is not enough.
- Keep Claude Code's sandbox out of the settings seed. On Linux it enforces only
  concrete paths, so it does not protect glob-named secrets, and filesystem
  isolation breaks `pnpm add` and gh-agent's BWS token lookup (D0019). Per-project
  opt-in with concrete paths, as `docs/reference.md` shows, is the supported use.
