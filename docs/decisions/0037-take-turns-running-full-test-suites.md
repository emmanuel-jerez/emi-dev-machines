# 0037. Take turns running full test suites on a machine

- **Status:** Proposed
- **Date:** 2026-12-01
- **Decided by:** the owner (one full suite at a time on a machine); the lock, its place and its fallback are the implementer's, not yet confirmed by the owner
- **Where:** PR #25; `bin/suite-slot`; `agents/config/AGENTS.md`, "Full test suites"; `docs/reference.md`, "Full Test Suites"
- **Area:** `bin/suite-slot`, `scripts/check.sh`, `hooks/project/`, `agents/config/AGENTS.md`, `skills/git-proceed/SKILL.md`

## Context

Several agents work on one machine at once, and each ran whole test suites: builders, reviewers, commit hooks. Suites competing for cores failed sound tests and slowed everyone down.

## Decision

`suite-slot <command>` waits for one machine-wide lock, then becomes the command. The kernel frees the lock when that process, and any that inherited the lock from it, has ended, so there is no stale lock to clear. A suite started by the holder does not wait for itself: it carries the holder's token, which counts only while the lock is held, and it opens the lock on a second descriptor so it does not drop the one it inherited. Projects put it in the scripts their hooks and agents already run; `./scripts/check.sh` takes it itself. The shared instructions cover what a script cannot: reviewers read a result rather than run the suite again, and focused tests need no slot.

The lock is under `/tmp` because Codex's sandbox can write there and not to the home directory. Where the lock cannot be used, the command runs without it and says so: losing a turn costs time, while refusing to test would cost the check.

## Rejected alternatives

- **A wrapper that stays running beside the command:** it has to forward signals, and one killed outright leaves the suite running without the slot.
- **Waiting in the kernel's queue, with a second process to report progress:** first come, first served, but a waiter that is killed leaves the second process holding its output, which hung a caller that reads to the end. Waiters try five times a second instead.
- **A lock file holding a process ID:** a killed holder leaves it behind.
- **Finding the holder among a call's parent processes:** it would also work where the environment is stripped, but process IDs mean different things in different sandboxes.
- **macOS's `lockf`, or a tool to install:** perl's `flock` ships with macOS and makes the same system call as Linux's `flock`.
- **A hook that refuses a direct test command:** kept back until agents are seen to bypass the scripts.
- **Several slots, or a limit on workers:** one suite already uses the cores it can, and the owner asked for one.

## Revisit when

Agents wait long enough to time out, or run suites outside the slot.
