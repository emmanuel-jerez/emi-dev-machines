# 0014. Set pull.rebase only when the user has not chosen a value

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #6; the `configure_git_rebase` comment in
  `scripts/lib/common.sh`, under the `AGENTS.md` safety default "Preserve
  user-owned configuration"
- **Area:** `scripts/lib/common.sh`

## Context

The rebase rule in the shared seed covers agents, but a plain `git pull` on a
bootstrapped machine still merged by default. The global Git config belongs to
the user.

## Decision

Both installers, through shared code, run
`git config --global pull.rebase true` only when `pull.rebase` is unset. A
value the user already set is left alone, and the installer prints a notice
saying so. No other Git setting changes. Only the literal `true` counts as
already rebasing, so a user value such as `merges` or `interactive` is kept
but still prints the notice; review noted this and it was not changed.

## Rejected alternatives

- **Override an explicit user value:** rejected to respect user-owned
  configuration, which the safety defaults require the installer to preserve.

## Revisit when

No planned revisit.
