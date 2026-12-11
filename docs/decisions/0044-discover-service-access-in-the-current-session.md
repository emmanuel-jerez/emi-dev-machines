# 0044. Discover service access in the current session

- **Status:** Proposed (not yet confirmed by the owner)
- **Date:** 2026-12-11
- **Decided by:** the implementer, not yet confirmed by the owner
- **Where:** PR #37, [Connected services](../../agents/config/AGENTS.md#connected-services)
- **Area:** `agents/config/AGENTS.md`

## Context

The same installed instructions run in clients with different tools. They ruled out Google Calendar even in sessions where agents could find it.

## Decision

Describe which services to look for. Discover tools in the current session and distinguish a connector being listed from authorization to use it.

## Rejected alternatives

- Refresh the per-client table. Even a current observation cannot establish access on another machine or account.

## Revisit when

The clients expose a shared inventory that reports access for the active account.
