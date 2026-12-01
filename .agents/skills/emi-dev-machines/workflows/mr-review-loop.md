# Pull-request review iterator

Use this workflow after creating or updating a GitHub pull request that changes
an installer, privilege boundary, BWS or secret handling, machine-wide
configuration, reusable Codex guidance, or the validation that protects those
areas. These changes are in the `git-proceed` skill's critical tier; its
"Review Depth" section sets how many reviews they get. Other pull requests here
need only that skill's review.

## Goal and roles

Run reviews until one reports no issues or the limit ends the loop. The loop
never asks the user anything. An issue that comes back starts the one redesign,
and an issue still open at the end is a persistent concern (see Second review
and Persistent concerns). The
implementation agent owns all edits, verification, commits, pushes,
pull-request updates, and worktree cleanup. Each review follows
system-mr-review.md, which runs the shared `code-review` skill. The loop
follows every skill it runs, except that it skips any step in one that would
ask the user something, wait on them, make them do something, or interrupt
them.

## Issues and notes

Every finding is an issue, stale documentation, or a note.

- An **issue** is a bug (something that breaks or behaves wrongly), a complete
  contradiction (two instructions that cannot both be followed, or text that
  contradicts a requirement), or a failure of a requirement (something the spec
  or a documented repository rule requires that the change does not do).
- A request carried out only partly is a failure of a requirement, however
  small what is left.
- **Stale documentation** is text that still describes behavior as it was
  before this pull request changed it, including a leftover of something the
  user asked to remove. It is not an issue during review: the loop defers it to
  the Staleness cleanup, which fixes it. Stale text that breaks a check,
  script, or test is a bug, an issue fixed at once.
- A **note** is everything else: wording, style, baseline smells, partial or
  arguable readings, and suggestions.

Only issues are actionable. Notes are recorded under `## What to watch` and are
never fixed, redesigned, or counted toward recurrence by the loop.
Deferred stale documentation goes on a cleanup list in the decision log and
never counts toward recurrence or triggers a redesign.

## Decision log

Keep a decision log in a file outside the repository, next to the spec file
that system-mr-review.md describes, and give it to both reviewers. Headed as
the implementation agent's decisions, not the user's, it records every
decision the loop made under the conflict policy, every unclear requirement,
and every note it chose not to act on, each with its reason. A reviewer raises
a logged decision again only when the decision itself is an issue; disagreeing
with the trade-off is a note. The log never widens the spec: a decision cannot
make unrequested behavior requested.

## Lessons

Each issue fix and redesign records its lesson in the same commit, as the
shared `Lessons from audits and reviews` instructions describe. In this
repository:

- Put a repository-wide lesson in AGENTS.md, kept concise as
  agent-guidance-audit.md requires, and every other lesson in the rules file
  for its topic under .agents/skills/emi-dev-machines/rules/, including a
  lesson about a workflow or a bootstrap skill. When no rules file fits, add
  one with an `Applies to` line and list it under Rule Loading in SKILL.md. These are the reviewers'
  standards sources, so later reviews check the rule as well as the fix.
- A lesson belongs to its fix, and goes when a redesign replaces the fix.
- A fix for a bug whose cause was not obvious also takes the guardrail and bug
  record the shared `Decision and bug records` instructions require, in the
  same commit.
- Notes, flip-flops, stale documentation, and logged decisions record no
  lesson. A logged decision the `records` skill counts also gets a decision
  record, as the shared `Decision and bug records` instructions require;
  the rest stay in the decision log and the description.

## Reviewer runner contract

1. Each review runs the `code-review` skill, whose Standards and Spec
   sub-agents are started new for every review, so each review is a
   fresh independent reviewer: its sub-agents get no context from earlier
   reviews beyond the inputs system-mr-review.md defines. Keep them internal and
   non-user-visible unless the user explicitly asks for visible reviewer tasks.
2. The sub-agents are read-only.
   Do not create, update, or remove worktrees.
   Do not checkout, reset, or edit files.
3. If the current runner cannot launch and wait for sub-agents, stop after
   updating the pull request and report that independent review is pending.
   Do not claim that the review occurred.

## Safety limits

- Run at most the reviews, and the one redesign, that the `git-proceed`
  skill's "Review Depth" section allows a critical change. Nothing restarts the
  count except the review a conflicting rebase needs, as that skill describes.
- Never stop to ask the user. When a finding needs a product, scope, or risk
  decision, make it with the conflict policy in
  .agents/skills/emi-dev-machines/SKILL.md, preferring least privilege,
  recoverable behavior, and user-owned state. Record the decision and why under
  `## Where a reviewer should look`, and continue.
- Preserve every reviewer result in the task record or pull-request update so
  the next implementation step is auditable.
- A reviewer can identify a concern, but only the implementation agent changes
  the branch.

## Iteration

1. Record the pull-request number, URL, title, description, target branch, source
   branch, and latest source commit.
2. Run a review as system-mr-review.md describes. It ends ACTIONABLE_FEEDBACK
   when it reports at least one issue and NO_ACTIONABLE_FEEDBACK otherwise.
3. Classify each finding the review reports, in this order:
   - **Flip-flop**: fixing it would undo an earlier fix (restore what a fix
     removed, remove what a fix restored) or reverse a logged decision. It is
     an unclear requirement, not a design problem. Do not change the text
     again; record both readings in the decision log and under
     `## What to watch` and `Before merge:`. It never counts toward recurrence
     or triggers a redesign.
   - **Stale documentation**: add it to the cleanup list. It is not an issue,
     so it never counts toward recurrence.
   - **Any issue in the second review**: handle it as Second review describes.
   - **Any issue in the final review**: fix it in place, or record it as a
     persistent concern.
   - **Note**: record it under `## What to watch`.
   - **Any other issue**: fix it in the implementation worktree. Fix a bug with
     the `diagnosing-bugs` skill; if it finds no correct seam for the
     regression test, record that under `## What to watch`, as the skill says
     to flag it. Write tests with the `tdd` skill.
4. For fixed issues, record each lesson as Lessons describes, run the relevant
   verification, commit without bypassing hooks, push the source branch, and
   update the pull-request title or description when the new work changes
   reviewer-relevant scope or evidence.
5. Run the next review the limit allows after a fix or redesign, with new
   sub-agents. The first two reviews cover the whole change; the final one
   covers what changed since the second.

The iterator succeeds when the newest review reports no issues. When the limit
ends it instead, report what was fixed after the last review. When a review's only
issues are flip-flops, the iterator ends too, with those unclear requirements
recorded; report that as finished with unclear requirements, not as clean.
However the iterator ends, run the Staleness cleanup before handing back.
Report the number of reviews, any redesign, the lessons recorded, any unclear requirements, what the
cleanup changed, and the final verdict when handing the pull request back to
the user.

## Second review

An issue recurs when the second review reports the same issue as the first, of
the same nature (the same kind of bug, contradiction, or failed requirement),
however it is worded and wherever it appears. A recurring issue, or several
issues with one cause, means the design is producing them, so patching again is
not allowed: redesign once, covering all of them. Fix any other issue in place.

A redesign:

1. Frames the problem from every finding about the concern and what was
   already tried for it.
2. Chooses the redesign path by what produces the concern:
   - **Code**: run the `codebase-design` skill's design-it-twice pattern on the
     module that produces it, in that skill's scale-agnostic sense of module,
     with the pull request objective as a fixed constraint and the designs
     already tried as ruled out. Use the design that pattern chooses.
   - **Prose** (documentation, agent guidance, or skill text): redesign in
     place. Write down the concern, each approach already tried, and a
     different approach, then rewrite the passage that way. No design
     sub-agents.
3. Implements the chosen design in the implementation worktree, following
   `codebase-design`'s DEEPENING.md for its dependency category and tests, and
   the `tdd` skill for tests at the new interface, when the design is code.
   Records the lesson as Lessons describes. Then verifies, commits, pushes,
   and updates the pull-request description, including why the design
   changed.
4. Records the designs considered, the one chosen, and why, in the task record
   or pull-request update.

## Persistent concerns

An issue the loop could not settle within its limit is a persistent concern.
Do not ask the user. Leave the branch at its last verified state and add the
concern to the pull-request description under `## What to watch` and in
`Before merge:`. Say what it is, what was tried, and which of these it most
likely is:

- a conflict between the reviewer's standards and the repository's own
  guidance;
- a problem that already exists on the target branch;
- a spec the pull request cannot satisfy as written; or
- a change too broad to review as one, in which case name the part that should
  move to its own pull request.

Report the same in the handback.

## Staleness cleanup

Run once, after the iterator ends however it ends, on the final state of the
pull request.

1. Start a fresh, read-only staleness sub-agent with the same limits as the
   reviewers. Give it the cleanup list. It lists every behavior the pull
   request changes compared with the target branch (what an agent or user now
   does, sees, or has to do differently), then searches the whole repository,
   including lines the diff never touches, for text that still describes the
   old behavior as current: the README, agent guidance, skills, templates,
   script help, comments, examples, and check messages. Text clearly marked as
   history is not stale. Imported skill text is stale only where this pull
   request changed that skill's behavior.
2. Update or remove every stale passage so it describes the pull request's
   behavior. Commit without bypassing hooks, push the source branch, and
   update the pull-request description when the cleanup changed what it
   describes.
3. Run the repository's checks and one more staleness sweep on the result. Fix
   what it finds the same way. If that sweep found anything, run one last
   sweep, for at most three sweeps in all, and fix what it finds too. Then
   stop, and record anything left under `## What to watch` in the
   pull-request description.

The cleanup never adds to the review count and never reopens the iterator.
