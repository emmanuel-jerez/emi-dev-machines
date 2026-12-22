<!-- Copy this file to a draft outside the repository and edit the copy. In the
copy, keep The short version, How we know it works, and the closing Before
merge: and After merge: lines, plus Technical details with its Request: line; a
pull request into an integration branch also keeps an Integration branch: line
just above Before merge:. Keep the sections in this order and delete any
other section that has nothing substantive to say. The headings match the shared
mr-pr-description template, and ./scripts/check.sh enforces it. Write every
section above Technical details for the owner, who manages agents and is not a
developer: plain words, no commit hashes or code names they need not act on.
Write Before merge: and After merge: steps the owner can follow: a command to
copy and paste with what it does, or "ask an agent to ...". -->

## The short version

Two or three sentences: what changed for the machines or people using this
bootstrap, why, and the one thing to take away.

## What prompted it

The problem, request, or gap that made this worth doing, as it was experienced
on a machine or in a workflow.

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

- [ ] What you saw when you tried the change and what remains unverified
- [ ] What the repository checks proved for this change
  (`./scripts/check.sh`)
- [ ] What a fresh independent review found, or why a reviewer was
  unavailable

## What to watch

Anything deliberately left undone, still uncertain, or worth checking after
this ships.

## What was broken out

Only when the review iterator narrowed this pull request: each break-out pull
request, what moved to it, why, and the order they merge in.

## What needs your decision

The choices the owner makes, each with a recommendation and what happens with
either answer, including judgment calls an agent made for the owner to confirm.

## Technical details

<details>
<summary>For developers and agents</summary>

Facts a later agent needs and the owner does not, such as the commit that was
tested.

</details>

Before merge: No additional action required.

After merge: No additional action required.
