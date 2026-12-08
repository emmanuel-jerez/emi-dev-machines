# Git and pull-request rules

- **Applies to:** `.github/`, `bin/git-proceed`, `bin/integration-branch`, `skills/git-proceed/`, `skills/github-pr/`, `skills/mr-pr-description/`, `hooks/git-guard.mjs`

- Use an isolated task worktree for implementation work.
- Never commit directly on `main`, push to `origin/main`, or bypass hooks. The
  seeds enable `git-guard` for both clients in every repository, and only the
  owner exempts a clone from its `main` rules (D0035).
- Rebase and push rebased branches as the shared seed's "Rebase, never merge",
  "When to rebase", and "Pushing rewritten history" rules describe. Never
  force-push `main`.
- Preserve unrelated work and use non-destructive Git inspection before cleanup.
- Run pull-request work through `git-proceed`, as the shared seed's "Default
  for PR work" rule describes (D0024).
- This repository is on GitHub. Open, update, and read pull requests with
  gh-agent, as the `github-pr` skill describes. Its pull requests follow the
  shared seed's "Integration branches" (D0038, D0040).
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

- Inspect the branch diff and commits before drafting, and use a concise title
  that covers the full reviewer-relevant scope.
- Write for the owner, who manages agents, is not a developer, and never opens
  the diff, as the `mr-pr-description` skill's "Who reads it" describes.
  Describe what a machine or user now experiences in plain language; do not
  narrate the diff file-by-file, list changed functions, or restate code.
- Use the headings, order, and closing lines of the shared
  `mr-pr-description` template unless the user explicitly requests another
  format. `.github/pull_request_template.md` is this repository's copy of that
  template with bootstrap-specific prompts, and `./scripts/check.sh` fails if
  its headings drift from the skill's. Each heading is a question; answer it in
  plain sentences.
- Always include `## The short version` and `## How we know it works`. Use the
  other headings only when they have something to say, and omit them rather
  than padding.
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
- End the description with `Before merge:` and `After merge:` lines, after
  the `Integration branch:` line that the `mr-pr-description` skill names. Each lists
  only work a person must do beyond normal review and merge, or says
  `No additional action required.`
- If new commits change scope, behavior, risk, or verification, update the
  title and description with `gh-agent pr edit`.
- Pass descriptions through a trusted file such as `/tmp/pr-description.md`,
  never through the checked-in `.github/pull_request_template.md`.

## Merge handoff

Follow the shared `git-proceed` merge handoff: the final response always states
`Before merge:` and `After merge:`. For this repository, check for dependent
pull requests, manual validation, BWS or configuration changes, and whether
existing machines need to re-run an installer. Keep any material merge-time
action in the description as well.

Agents merge this repository's pull requests only into the integration
branch, after the pull-request review iterator and its staleness cleanup have
both finished and the checks this guidance requires have passed. A pull
request into `main`, including the integration pull request, waits for a
human with its `Before merge:` and `After merge:` lines. The staleness
cleanup's commits need no new review.
