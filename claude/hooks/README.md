# Claude Code guard hooks

The installer copies both `PreToolUse` guards for the `Bash` tool to
`~/.claude/hooks/`, and the settings seed enables both in every repository.

Each guard reads the hook payload on stdin, exits `0` to allow the call, and
exits `2` to block it and feed its stderr message back to Claude.

- `git-guard.mjs` blocks hook bypasses (`--no-verify`, `-n`), commits made on
  `main`, and pushes that would land on `origin/main` — including the implicit
  `git push` from a `main` checkout, a plain push from a branch that tracks
  `origin/main`, a push of every branch (`--all`, `--mirror`, or a wildcard),
  `cd`/`git -C` into a `main` checkout, and `git checkout main && git commit`
  chained in one call. It also blocks
  commands that discard uncommitted work (`reset --hard`, path `checkout`,
  working-tree `restore`, `clean -f` without `-n`) and force-pushes other than
  `--force-with-lease`. Tokens are stripped of surrounding quotes, so
  `bash -c 'git reset --hard'`, `sh -c`, and `eval` wrappers are inspected like
  the bare command; the seeded permission deny rules miss those forms.
  The owner can exempt a clone from its rules on `main`; see "Exempting a
  clone".

`bws-guard.mjs`, which keeps Bitwarden Secrets Manager output out of the
transcript, moved to the bws-agent project. That project's installer copies it
to `~/.claude/hooks/` as well, and its README documents enabling it.

The `npm-guard.mjs` script keeps agent package commands on pnpm.

Both are backstops, not security boundaries, and each may over-block.
`git-guard.mjs` matches tokens, so exotic quoting can evade it, and because it
strips quotes it over-blocks shell text that merely mentions a guarded command,
such as `echo 'git reset --hard'` or `grep 'git clean -fd' docs`. `npm-guard.mjs` reads commands with a quote-aware shell lexer; `eval`,
variables, or a script written to disk can evade it, and it may over-block
heredoc lines or anything after a wrapper such as `sudo` or `xargs`.
Over-blocking is the accepted failure direction.

## Exempting a clone

Where agents may work on `main`, the owner runs this in the clone, from their
own terminal:

```sh
git config --local agents.allowMain true
```

It covers the clone's worktrees and both clients, is not committed, and is
undone with `--unset`. The guard then allows a plain `git commit` on `main` and
a plain `git push` to one of the clone's remotes, when it is
sure the command runs in that clone: in the session's directory, with
`git -C /absolute/path` (or `~/path`), or after `cd /absolute/path &&` in a chain joined only
by `&&` and `|`. The list of what it accepts is short on purpose, because a wrong
guess would let a command act on another clone:

- before the exempt command, only common programs and Git commands, whose own
  effects it does not see; a push that names no remote must not go anywhere but
  the clone's own remotes, and nothing before it may change its upstream;
- no configured push refspec, mirror, or recursive push to submodules, which can
  force, delete, or reach another repository;
- quotes, named variables in double quotes, heredocs with a quoted delimiter
  that their text does not contain (including `"$(cat <<'EOF' ...)"` for a
  message), and redirections to
  `/dev/null` or between output streams;
- for a commit, file names and options such as `-a`, `-m`, `-F`, `-s`, and
  `--amend`; for a push, options such as `-u`, `--tags`, and `--dry-run`.

Anything else falls back to the usual rules: wrappers such as `bash -c`,
subshells, other substitutions, comments, `&`, `set -e`, and other redirections.
The exemption never covers a hook bypass, any kind of force-push, or deleting
the remote's `main`, and discarding uncommitted work stays refused. The guard
also refuses commands that name `agents.allowMain`, except simple ones that read
or remove it, search for it, or commit text about it. It sees only shell
commands, not scripts or the file tools.

## Enabling

The seed adds this to `~/.claude/settings.json`:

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

A project that keeps its own copies under `.claude/hooks/` points at
`$CLAUDE_PROJECT_DIR` in its own `.claude/settings.json` instead, so the guards
travel with the repository; both copies then run.

This repository points at its own `hooks/git-guard.mjs` that way:
its checked-in `.claude/settings.json` runs it through `$CLAUDE_PROJECT_DIR`,
plus the `hooks/project/` check hooks that run `./scripts/check.sh` when a
session starts and before Claude finishes. `docs/reference.md` describes them.

## Tests

```sh
node --test hooks/*.test.mjs hooks/project/*.test.mjs
```

The tests spawn each hook as a subprocess and need only Node.js, `git`, and
bash. `./scripts/check.sh` runs them when Node.js is available.
