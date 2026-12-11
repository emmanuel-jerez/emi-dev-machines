---
name: git-proceed
description: "Use by default for all pull request work, opening a PR or updating an open one, unless the user explicitly opts out. Also use when the user invokes git-proceed, requests complete branch-to-PR delivery, or asks for bounded commit or push steps that still need isolated-worktree, verification, and hook-safety rules without authorizing unrequested publication."
---

# Git Proceed

Run a complete, language-agnostic repository change flow from branch/worktree
setup through PR creation, review, and either a merge into the integration
branch or a merge-ready handoff.

## Activation

When the user explicitly says `git-proceed` — as `$git-proceed`, `/git-proceed`,
or plain prose — treat that as a request to run this workflow, even if this skill
was not listed in the session's available skills. Start by inspecting repository
state. Once the shared instructions' "Approval before coding" rule is met,
prepare an isolated task worktree before making implementation edits.

Also run this workflow, without being asked by name, for all PR work, as the
shared instructions' "Default for PR work" rule describes. For Git work that
rule leaves out, apply the relevant preparation, verification, commit, and push
rules but stop there. Do not infer permission to create a PR, launch review, or perform
other external actions the user did not request. Agents merge only as the
shared instructions' "Merging pull requests" rule allows; step 15 covers the
handoff.

Before step 3 creates a branch or worktree, apply the shared instructions'
"Approval before coding" rule. Steps 1 and 2 are read-only and need no
approval.

If `git-proceed` is on `PATH` in `~/.local/bin`, it is only a discovery shim for
this skill. Do not treat it as an autonomous implementation command.

If the user gives no task beyond `git-proceed`, infer the task from the current
branch name, dirty files, and recent conversation when possible, then apply
the shared instructions' "Approval before coding" rule to it. If the task
cannot be inferred safely, ask one concise clarification question after the
repository-state inspection. Do not continue implementation in the primary clone
just because the request was terse.

## Ground Rules

- Follow the repo's `AGENTS.md` and local project instructions first.
- Keep the workflow language- and framework-agnostic; choose verification from
  the project itself.
- Do not use `git commit --no-verify`, `git commit -n`, or any equivalent that
  bypasses hooks.
- Preserve unrelated user changes.
- Do all implementation work in an isolated task worktree unless the current
  checkout is already a suitable task worktree.
- A primary clone with a normal project path, even on a task-named branch, is
  not automatically a suitable task worktree. Prefer creating a sibling worktree
  from the primary clone unless `git worktree list` shows the current checkout
  is already an isolated task worktree.
- After creating or entering a task worktree, make dependencies ready before any
  verification, hook, script, or commit step. Fresh Git worktrees do not include
  generated dependency directories such as `node_modules`, so inspect the
  project manifest and lockfile, then run the project-native frozen/safe install
  command when dependencies are missing or local package executables are
  unavailable.
- Delegate host-specific PR details to the relevant skill or repo docs:
  - GitHub PR creation: use the `github-pr` skill.

## Scope Contract

A PR contains the requested outcome and the work that outcome makes
necessary. It is not a container for every worthwhile improvement found along
the way.

- Before adding adjacent work, ask whether removing it would still leave the
  requested outcome complete. If yes, record it as a follow-up instead.
- Add guards or assertions when they are needed to deliver or prove the
  requested behavior, not merely because the branch makes them convenient.
- Write tests as the `tdd` skill describes: only at seams chosen up front, one
  red-green slice at a time. Refactoring belongs to review, not to the
  implementation loop.
- Keep an unrelated repository or tooling repair as small and separate as
  practical when it outlives the requested change.
- Apply the same boundary to reviewer suggestions. A useful idea can be real
  without belonging in the current PR.
- The lesson an audit or review fix records under the shared
  `Lessons from audits and reviews` instructions is part of that fix, not
  adjacent work, and so are the guardrail and record a non-obvious bug gets
  under the shared `Decision and bug records` instructions.

When the task comes from a saved plan, treat unverified implementation details
as leads. Confirm paths, APIs, names, assumptions, and external behavior against
the current repository and authoritative documentation before relying on them.
Correct stale plan facts instead of bending the implementation to match them.

## Parallel Work

The shared instructions' "Full test suites" section applies to every check and
review in this workflow.

Run independent work in parallel by default when it is safe, within the
runner's concurrency limits. Two steps are independent when neither needs the
other's output and neither writes anything the other reads or writes, such as
files, caches, ports, databases, or Git state.

- Safe to run in parallel:
  - read-only inspection after `git fetch` finishes, such as the step 1 queries
    for worktrees, remotes, dirty files, open PRs, and remote branches
  - reading code, docs, and plans while dependencies install
  - verification commands that write nothing another command uses, such as a
    lint check and a type check run without `--fix`; run commands that share
    caches, build output, ports, or databases in sequence
  - independent reviewers of the same source tip, such as the `code-review`
    skill's Standards and Spec reviews
- Keep in order:
  - edits, formatters, code generators, and anything else that writes to the
    task worktree
  - Git operations that change the index, refs, or a worktree, including refs
    that worktrees of one repository share
  - the publication chain, steps 7 through 16: each review round still waits
    for the previous round's fixes, commit, and push
  - writes to external services
  - any step that needs an earlier step's result
- Implement the change in one sequence. Do not split the implementation across
  parallel agents or worktrees unless the user asks for it.
- When it is unclear whether steps are independent, or the runner cannot run
  steps in parallel, run them in sequence.
- Collect every parallel result before acting on any of them. A failed parallel
  check fails its step exactly as a sequential one would.

## Watch it work

Run the project checks and exercise the change as its user meets it, including
a relevant failure. For a tool, use it as the agent or person running it
would. Report what you saw, what remains unverified and what you traded.
Never count an unwatched result as verified.

## Workflow

1. Inspect repository state:
   - current path, branch, worktree list, remotes, and dirty files
   - default base branch and forge host
   - on GitHub, with `gh-agent` installed, the `Rulesets` line of
     `gh-agent status`. When it reports none, report `UNPROTECTED MAIN` in the
     branch/worktree update: GitHub shows nothing that would stop an agent's
     push to the default branch
   - open PRs and remote branches that match the requested objective or
     selected plan item, not only the current branch; reuse a matching source
     branch and update its existing PR instead of creating a duplicate
2. Derive the branch name from the task:
   - format: `<type>/<kebab-case-slug>`
   - common types: `feat`, `fix`, `docs`, `chore`, `refactor`, `test`
3. Prepare the task worktree from the primary clone:
   - run `git fetch`
   - choose a sibling path outside the primary checkout, for example
     `../<repo-name>-<branch-slug>`
   - new branch: `git worktree add <path> -b <branch-name> <base-ref>`; the
     base is the integration branch when Integration Branch applies
   - existing branch: `git worktree add <path> <branch-name>`
   - `cd` into the worktree before implementation
   - if the primary checkout has dirty files needed for the task, move them
     intentionally into the task worktree with a safe method such as a patch,
     stash, or file copy, preserving unrelated user changes
4. Make the task worktree dependency-ready:
   - inspect package/project manifests, lockfiles, and repo instructions for the
     required package manager and install command
   - if dependencies are missing, or if local package executables needed by
     scripts/hooks cannot run, install them with the repo's frozen/safe command
     before implementation verification or commits
   - examples: `pnpm install --frozen-lockfile`, `yarn install --immutable`,
     `bundle install`, `cargo fetch`, or the project-specific equivalent
   - agents do not run npm installs or npx; a project with only
     `package-lock.json` follows the `pnpm-only` skill: stop and report rather
     than falling back to `npm ci`
   - do not bypass hooks just because dependencies were missing; fix dependency
     readiness first, then let hooks run normally
5. Implement the requested change using the repo's existing patterns and the
   Scope Contract above. Record useful out-of-scope work instead of growing the
   branch.
   - before the first edit, look up the libraries, frameworks, and tools the
     change uses as the shared "Software documentation lookups" rule
     describes
   - put the sources the `find-docs` skill's "Before writing code" section
     asks you to name under the PR description's `## What to watch`
6. Follow [Watch it work](#watch-it-work) before review, using the
   repository's verification workflow for the changed behavior.
7. If the work implements an item from a saved execution plan, update the plan
   after implementation and verification but before publication:
   - record verified facts and mark the delivered item complete
   - identify the next remaining item without starting it
   - keep post-merge or human-owned work as explicit follow-up state
   - follow the repository's convention for updating, archiving, or deleting a
     completed plan; do not invent a lifecycle when the repo defines none
8. Stabilize the intended change before committing:
   - inspect the working diff and existing branch commits for scope, accidental
     files, secrets, generated artifacts, migrations, and user-facing
     documentation
   - finish deterministic validation and capture the commands actually run
   - load and follow `mr-pr-description`, then draft the complete PR
     title and description from the stable diff
   - prepare the smallest coherent publication batch; do not create
     approval-only, review-request, or review-result commits
9. Make logical commits:
   - group related changes into atomic commits
   - stage only the files for each commit
   - use present-tense commit messages
   - let hooks run
10. Re-check the committed publication after hooks and before the first push:
    - confirm the worktree is clean or intentionally account for every remaining
      change
    - inspect the committed diff and ensure the recorded verification still
      applies to the exact source tip being published
11. Push with upstream tracking:
   - `git push -u origin HEAD`
12. Create or update the PR:
   - load and follow `mr-pr-description` before drafting the title or
     description (see PR Record), whichever forge path you use
   - follow the relevant forge skill and repository authentication guidance
   - when credentials come from Bitwarden Secrets Manager, read and follow the
     `bws-env` skill rather than reproducing an incomplete credential command
     here
   - GitHub: use the `github-pr` skill, which runs `gh-agent pr create` and
     `gh-agent pr edit`; do not use `gh` or a GitHub token directly
   - derive the title from the complete final description, so it covers the
     full reader-relevant scope rather than only the latest change
   - include summary and verification in the description
   - into an integration branch, follow Integration Branch for the base and
     the description's closing line
   - if commits change the scope of an existing PR, sync both the title and
     description
13. Finish any unavoidable post-creation self-link or provenance update in one
    coherent batch. Start independent review only after the source tip and
    PR description are stable.
14. Run the repository's post-PR review loop when it has one:
    - look for a review-loop workflow in the repo's agent guidance, for example
      `.agents/skills/*/workflows/mr-review-loop.md`
    - follow that workflow's reviews, issue fixes, redesigns, narrowings,
      limits, and closing staleness cleanup in full
    - with no such workflow, run a fresh independent review with the
      `code-review` skill, fix only its issues, verify, commit, push, update
      the description when scope changed, and review again as Review
      Boundaries describes
    - record each issue fix's lesson as the shared
      `Lessons from audits and reviews` instructions describe, plus anything
      the repository's workflow adds
    - stop when a review reports no issues, the workflow's limits end the loop,
      or the current runner cannot launch independent reviewers
15. Merge the PR, or leave it ready to merge:
    - hand off only after step 14 has fully finished, including any closing
      cleanup that commits after the last review
    - first run every pre-merge check the repository's agent guidance requires
      that the agent can run, such as `gh-agent pr checks`; record a check
      that fails or cannot run in `Before merge:`
    - if the PR is a draft and the work is complete, mark it ready with
      `gh-agent pr ready`
    - merge only after those checks pass, and only as the shared
      instructions' "Merging pull requests" rule allows; a pull request into
      an integration branch merges as Integration Branch describes
16. Clean up the temporary worktree:
    - only after the PR exists, the review loop finished or stopped at one
      of its limits, and the step 15 handoff is ready
    - remove it from the primary clone, not from inside the worktree path
    - use `git worktree remove <path>`
    - use `git worktree remove --force <path>` only when intentionally dropping
      uncommitted work in that worktree
    - optionally run `git worktree prune` if anything was removed manually
17. Hand the PR back with explicit `Before merge:` and `After merge:`
    instructions as described below.

## Integration Branch

The shared instructions' "Integration branches" rule decides when this
applies. The `integration-branch` command does the steps every agent must do
the same way; where it is not on `PATH`, run
`node <skills folder>/git-proceed/scripts/integration-branch.mjs` from the
installed skill. A repository whose guidance names its own integration
process uses that instead.

- **Step 3:** run `integration-branch ensure`, which prints the active
  integration branch and its pull request, creating both when none is open,
  and cut the task branch from `origin/<integration branch>`. Exit code 4
  means the flow does not apply here; use the default branch. Exit code 3
  means gh-agent refused to move a stranded pull request: use the printed
  branch, and report the refusal in the handoff rather than working around
  it. Exit code 6
  means the integration pull request conflicts with the default branch: run
  `integration-branch sync` first, which rebases it.
- **Step 12:** open the pull request with `--base <integration branch>`, and
  put the line `Integration branch: <integration branch>` just above
  `Before merge:` in its description. If GitHub moves the pull request to the
  default branch, `ensure` uses that line to move it back.
- **Step 15:** decide when to merge from everything you can see, such as the
  pull request's checks, the local checks, the review result, how risky the
  change is, and the repository's conventions. When CI does not run for pull
  requests into `integration/*`, run the full local checks and record that
  with `integration-branch note`. Move pull requests stacked on this one onto
  the integration branch with `gh-agent pr edit <number> --base <integration
  branch>`, then run `integration-branch merge <number>`. Then run
  `integration-branch summary "<title>" "<short version>"`: a title and two
  or three sentences that cover every change merged into the integration
  branch so far, written as the `mr-pr-description` skill's "Who reads it"
  describes.
  - Exit code 1 with a conflict, or a pull request left on an old base:
    rebase as Conflicts With the Base Branch describes, then merge again.
  - Exit code 5: the person merged the integration pull request first, and
    this change is not in it. Run `integration-branch ensure`
    and carry the commit the error names to the new integration branch in a
    new pull request through this workflow.
  - Exit code 6 after merging: the integration pull request conflicts with
    the default branch; run `integration-branch sync`.
  - After merging, read the integration pull request's checks that `merge`
    prints. If this merge turned them red, fix it forward in a new pull
    request before ending, or record the failure with
    `integration-branch note`.
- **End state:** a task ends merged into the integration branch, or handed
  back with its reason on its own pull request and in an
  `integration-branch note`. Never leave it open without one. A task whose
  review loop ended with an unresolved concern is handed back, not merged.
- **The integration pull request:** `integration-branch` writes its title and
  description, and summaries and notes reach it only through
  `integration-branch summary` and `integration-branch note`;
  never edit them by hand. A person merges it, never an agent.
- **Handoff:** for a task merged into the integration branch, say so first,
  write `Before merge: None: merged by the agent.`, and link the integration
  pull request the person merges into the default branch.

## PR Record

The title and description are the durable explanation for the reader the
`mr-pr-description` skill's "Who reads it" names.

- Let the repository's required template or description skill define the exact
  headings and format. You must load and follow the `mr-pr-description`
  skill before drafting or updating any title or description; this bootstrap
  installs it.
- Make the title cover the complete reader-relevant scope, not merely the
  latest commit.
- Describe the requested outcome, why it matters, what is observably different,
  who or what is affected, and the relevant failure behavior or limits.
- Describe behavior and decisions rather than narrating files, symbols, or
  commit history.
- Put the evidence from [Watch it work](#watch-it-work) under
  `## How we know it works` in the pull request description.
- Record material risks, migrations, configuration changes, manual rollout
  steps, deferred work, and judgment calls where the reader will see them.
- Name the agent guidance added or changed under the shared
  `Lessons from audits and reviews` instructions.
- Explain material scope decisions and corrections to stale plan assumptions so
  the reader can tell why adjacent work is deliberately absent.

## Review Boundaries

Independent review uses the `code-review` skill, with the PR base branch as
the fixed point, the spec found by that skill's own lookup order, and the
repository's agent guidance as standards sources. The PR description is the
implementer's account of the change, not the spec. A repository review
workflow can add inputs and safety limits but does not replace that skill's
review.

- Treat only issues as actionable: a bug, a complete contradiction, or a
  failure of a requirement, including a request carried out only partly.
  Apart from stale documentation, handled below, record everything else,
  including baseline smells, as a note in the PR description rather than
  acting on it.
- Defer documentation that still describes pre-change behavior until review
  ends, then clean it up once against the final state. Stale text that breaks
  a check, script, or test is a bug; fix it at once.
- A finding whose fix would undo an earlier fix, or reverse a recorded
  decision, is an unclear requirement: record both readings in the PR
  description and do not change the text again.
- Do not stop for human input. When a finding requires a product,
  architecture, scope, or risk-acceptance decision, make it with the
  repository's conflict policy, preferring least privilege and recoverable
  behavior, and record the decision and why in the PR description.
- Fix the underlying bounded concern class, record its lesson in the same
  commit as the shared `Lessons from audits and reviews` instructions describe,
  verify it, commit, push, update the PR record when needed, and use a
  fresh reviewer for the new source tip.
- Follow repository-specific iteration and convergence limits. If none exist,
  stop rather than repeatedly patching the same mechanism or materially growing
  the PR beyond its objective.

## Existing PR Follow-ups

If the branch already has an open PR, treat any additional
requested work on that branch as an update to the existing PR.

After implementing, verifying, committing, and pushing follow-up changes:

- Re-read the existing PR title and description.
- Update the description when the new commits change scope, behavior,
  verification, risks, screenshots, migration notes, or user-facing details.
- Re-check the title against the full revised description and update it when it
  no longer encompasses the complete scope.
- Preserve useful existing description content; revise it instead of replacing it
  blindly.
- Add or update the verification/test plan to include commands run for the
  follow-up changes.
- Do not create a second PR for the same branch unless the user explicitly
  asks for one.
- Mention in the final response whether the existing PR description was
  updated or why no description update was needed.

### Conflicts With the Base Branch

When the PR cannot merge because it conflicts with its base, usually because
another PR merged first, follow the shared instructions' "When to rebase" and
"Pushing rewritten history" rules. This workflow adds:

1. Rebase in a task worktree for the source branch, with
   `integration-branch rebase` when the base is an integration branch. If
   step 16 already removed it, recreate it from the primary clone with
   `git worktree add <path> <branch-name>`, as in step 3.
2. Rerun step 6's verification before the push.
3. The rebase produces a new source tip, so run step 14's review on it and
   update the PR record when resolving conflicts changed behavior.

## Merge Handoff

Whenever this workflow creates or updates a PR, the final response must tell
the user what a person still needs to do, and say so first when the agent
merged the PR itself. Always include both labels:

- `Before merge:` Actions required in addition to normal review and merge,
  `No additional action required.`, or, when the agent merged the PR,
  `None: merged by the agent.`
- `After merge:` Actions required after merge, or
  `No additional action required.`

Derive the handoff from the complete change and repository workflow. Check for
dependent PRs, approvals, manual validation or pipeline jobs, configuration
or secret changes, migrations, deployment sequencing, monitoring, cleanup, and
follow-up work. Separate required actions from optional suggestions, state who
owns conditional actions, and do not present automatic CI or deployment as
user work. Put material merge-time or post-merge actions in the PR
description too.

## User Updates

Keep the user informed at the decision points: branch/worktree choice,
verification result, commit grouping, push result, PR URL, pre-merge check
results, and cleanup result. The final update also reports
the review rounds, redesigns, and reviews, reviewer-driven fixes, delegated
follow-ups, decisions made under the conflict policy, the guidance lessons
recorded, unclear requirements, any persistent concern, what the staleness
cleanup changed, and the Merge Handoff.
