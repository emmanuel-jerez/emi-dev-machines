# 0020. List each secret file by name in the seeded Read deny rules

- **Status:** Active
- **Date:** 2026-11-13
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #9; `.agents/skills/emi-dev-machines/rules/security-env.md`,
  the rules that treat deny rules as a backstop and list each secret filename
  separately
- **Area:** `claude/config/settings.json`

## Context

An audit ran about 60 headless Claude Code sessions against fake secrets.
`.env.staging`, `.env.test`, and `.envrc` were not covered by the seeded deny
rules, and `node -e`, `python3 -c`, shell globs, and `bash -c` read a denied
`.env`. The docs had claimed the opposite gap, that deny rules miss a plain
`cat`, which was false.

## Decision

The seeded `Read` deny rules name each private file separately, such as
`.env`, `.env.local`, `.env.staging`, `.env.test`, `.envrc`, and `~/.ssh/**`. An
unlisted name, such as `.env.preview`, stays readable. Deny rules are a
backstop, never a boundary: do not document or rely on them as protecting a
secret. Real secrets go through bws-agent, and `docs/reference.md` keeps the
list of known gaps current when the rules change.

## Rejected alternatives

- **A broad `.env.*` deny with an allow for `.env.example`:** a user-scope deny
  beats every allow, so the committed template would be blocked too.
- **Brace patterns such as `.env.{dev,test}`:** Claude Code does not expand
  them, so such a rule matches nothing.

## Revisit when

Claude Code lets an allow rule override a user-scope deny, or expands brace
patterns in permission rules.
