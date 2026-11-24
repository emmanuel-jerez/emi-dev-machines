# 0017. Accept over-blocking in the destructive git guards

- **Status:** Active
- **Date:** 2026-11-13
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #9; `.agents/skills/emi-dev-machines/rules/security-env.md`,
  the rule on writing git deny rules as `git *<command>*<flag>`, and
  `docs/reference.md`'s "Matching anywhere over-blocks" list
- **Area:** `claude/config/settings.json`, `hooks/git-guard.mjs`

## Context

The seeded git deny rules and `git-guard` both match command text. Matching
broad enough to catch every spelling of a destructive command also catches
harmless ones. `git-guard` already treated over-blocking as the accepted
failure direction; PR #9 extended that to the deny rules.

## Decision

Where matching must choose, block. The deny rules match a flag anywhere after
the subcommand, so they also deny `git clean -n` with an `f` after any dashed
argument, `git restore --staged .`, branch or path names that contain a
guarded subcommand such as `feat/checkout-ui`, and commit messages that
mention these commands; write such a message to a file and use
`git commit -F <file>`. `git-guard` strips quotes, so it blocks
`echo 'git reset --hard'`, and it allows `restore` only with `--staged` and
`clean` only with `-n`. One gap stays open on purpose: the deny rules let
`git restore <file>` and `git checkout <file>` without `--` run.

## Rejected alternatives

- **One deny rule per flag position:** it missed forms twice in review; see the
  bug record on positional git deny rules from the same pull request.
- **A deny rule broad enough to catch `git restore <file>` and
  `git checkout <file>`:** it would also block `git restore --staged` and
  ordinary branch switches.

## Revisit when

The over-blocking proves too costly in practice, for example in Shopify
repositories with `checkout` in branch or folder names.
