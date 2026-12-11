# Git and pull-request rules

- **Applies to:** `.github/`, `bin/git-proceed`, `bin/integration-branch`, `skills/git-proceed/`, `skills/github-pr/`, `skills/mr-pr-description/`, `hooks/git-guard.mjs`

- Follow the `git-proceed` skill's "Ground Rules" for isolation and hooks.
- **Protected branches:** Never commit directly on `main` or push to `origin/main`, even in a clone the owner exempted from the Git guard (D0035).
- Follow the shared seed's "Rebase, never merge", "When to rebase" and "Pushing rewritten history" for updates.
- Preserve unrelated work and use non-destructive Git inspection before cleanup.
- Follow the shared seed’s "Default for PR work" rule (D0024).
- Follow the `github-pr` skill's "Safe Workflow" for GitHub and the shared seed's "Integration branches" for the base (D0038, D0040).
- A tool that retries a push re-reads the remote ref after a rejection: only a
  ref that changed means another writer won and a retry is right. Report any
  other refusal, such as a branch rule, with git's own error and stop, rather
  than retrying it as a race. Before reporting a change as lost or raced,
  check that it is really missing, such as whether its commit is reachable
  from what merged, and report only that case. A step that repairs shared
  state, such as moving stranded pull requests, runs on every call that can
  see the damage, skips what is already repaired, and keeps going past one
  failed item, so a later call finishes what an interrupted one started.
  Define the repaired state, check each part of it before doing that part,
  and do the part that makes an item look repaired last, so a half-done
  item still looks broken to the next call.

## Pull-request descriptions

Copy `.github/pull_request_template.md` to a draft outside the repository, such
as `/tmp/pr-description.md`, fill it in there, and follow the shared
`mr-pr-description` skill. Never edit the checked-in template to write a
description. The description is the record for everyone who will not read the
diff.

- Follow the `git-proceed` skill's "Workflow" and "PR Record" and the
  `mr-pr-description` skill's "Target Format". `./scripts/check.sh` verifies
  that the repository template's headings match that format.
- Under `## What's different now`, cover the bootstrap concerns the change
  touches: what a fresh machine gets, what happens on an existing machine
  (migration, backups, and user-owned configuration left alone), which platform
  is affected (Ubuntu, macOS, or shared code that affects both), and any
  security-relevant trade-off in privilege, BWS or credential handling, remote
  artifact provenance, or destructive-command scope. Say plainly when the
  change affects no machine state.
- Keep code-level names to the minimum the owner needs, most often a command
  under `## How we know it works` or in a `Before merge:` or `After merge:`
  step. Facts only a later agent needs go under `## Technical details`.
- Use `## How we know it works` task-list checkboxes only for commands that
  actually ran and meaningful manual checks, and name any skipped check. Record
  the fresh independent review outcome from `workflows/mr-review-loop.md`,
  including the rounds, redesigns, and reviews it took, the guidance lessons
  it recorded, and any persistent concern, and link any break-out
  pull requests under `## What was broken out`,
  or state that review is pending and why a reviewer runner was unavailable.
- Use the `github-pr` skill's "Safe Workflow" to publish edits.

## Merge handoff

Follow the `git-proceed` skill's "Merge Handoff" and "Integration Branch".
Account for dependent pull requests, manual checks, BWS and configuration
changes, including any full installer run existing machines need.

Merge here only into the integration branch, after the
[pull-request review iterator](../workflows/mr-review-loop.md) and
its staleness cleanup finish and all required checks pass. Cleanup
commits need no new review.
