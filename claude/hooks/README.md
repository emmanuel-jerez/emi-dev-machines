# Claude Code guard hooks

Deterministic `PreToolUse` guards for the `Bash` tool. The installer copies them
to `~/.claude/hooks/` but does **not** enable them, because a hook in
`~/.claude/settings.json` runs for every repository on the machine.

Each guard reads the hook payload on stdin, exits `0` to allow the call, and
exits `2` to block it and feed its stderr message back to Claude.

- `git-guard.mjs` blocks hook bypasses (`--no-verify`, `-n`), commits made on
  `main`, and pushes that would land on `origin/main` — including the implicit
  `git push` from a `main` checkout, `cd`/`git -C` into a `main` checkout, and
  `git checkout main && git commit` chained in one call. It also blocks
  commands that discard uncommitted work (`reset --hard`, path `checkout`,
  working-tree `restore`, `clean -f` without `-n`) and force-pushes other than
  `--force-with-lease`. Tokens are stripped of surrounding quotes, so
  `bash -c 'git reset --hard'`, `sh -c`, and `eval` wrappers are inspected like
  the bare command; the seeded permission deny rules miss those forms.

`bws-guard.mjs`, which keeps Bitwarden Secrets Manager output out of the
transcript, moved to the bws-agent project. That project's installer copies it
to `~/.claude/hooks/` as well, and its README documents enabling it.

The client-neutral `npm-guard.mjs` from the repository's `hooks/` directory is
copied here too. Unlike the git guard, the settings seed enables it; see the
README's pnpm section.

Both are backstops, not security boundaries, and each may over-block.
`git-guard.mjs` matches tokens, so exotic quoting can evade it, and because it
strips quotes it over-blocks shell text that merely mentions a guarded command,
such as `echo 'git reset --hard'` or `grep 'git clean -fd' docs`. `npm-guard.mjs` reads commands with a quote-aware shell lexer; `eval`,
variables, or a script written to disk can evade it, and it may over-block
heredoc lines or anything after a wrapper such as `sudo` or `xargs`.
Over-blocking is the accepted failure direction.

## Enabling

Add the guard to a project's `.claude/settings.json` (recommended, scoped) or
to `~/.claude/settings.json` (machine-wide):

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

A project that keeps its own copies under `.claude/hooks/` should point at
`$CLAUDE_PROJECT_DIR` instead, so the guards travel with the repository.

This repository points at its own `claude/hooks/git-guard.mjs` the same way:
its checked-in `.claude/settings.json` runs it through `$CLAUDE_PROJECT_DIR`,
plus the
`.claude/hooks/` check hooks that run `./scripts/check.sh` when a session starts
and before Claude finishes. `docs/reference.md` describes them.

## Tests

```sh
node --test claude/hooks/*.test.mjs hooks/*.test.mjs .claude/hooks/*.test.mjs
```

The tests spawn each hook as a subprocess and need only Node.js, `git`, and
bash. `./scripts/check.sh` runs them when Node.js is available.
