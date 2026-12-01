<!-- Copy this file to a draft outside the repository and edit the copy. In the
copy, keep The short version, How we know it works, and the closing Before
merge: and After merge: lines. Keep the sections in this order and delete any
other section that has nothing substantive to say. The headings match the shared
mr-pr-description template, and ./scripts/check.sh enforces it. -->

## The short version

Two or three sentences: what changed for the machines or people using this
bootstrap, why, and the one thing to take away.

## What prompted it

The problem, request, or gap that made this worth doing, as it was experienced
on a machine or in a workflow.

## Decisions needing your nod

Only when the change rests on a decision the owner has not confirmed: each one
as a question, what was done meanwhile, and what changes if the answer is no.

## What's different now

What a fresh machine now gets, and what happens on an existing machine:
migration, backups, and user-owned configuration left alone. Name the affected
platform (Ubuntu, macOS, or shared code that affects both). State any
security-relevant trade-off in privilege, BWS or credential handling, remote
artifact provenance, or destructive-command scope. Say plainly when no machine
state changes.

## Who this affects

The machines, users, installed commands, or agent clients that meet this
change.

## Why this approach

The real alternative that was considered and why it lost.

## How we know it works

- [ ] `./scripts/check.sh` — and what passing it demonstrates
- [ ] Fresh independent review — tier and outcome, that the tier needs none, or
  why a reviewer runner was unavailable

## What to watch

Anything deliberately left undone, still uncertain, or worth checking after
this ships.

## What was broken out

Only when part of the work moved to a separate pull request: each one, what
moved to it, why, and the order they merge in.

## Where a reviewer should look

The one or two judgment calls that need a second opinion.

Before merge: No additional action required.

After merge: No additional action required.
