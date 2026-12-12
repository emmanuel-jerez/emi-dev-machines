# Pull-request review iterator

Use this workflow after creating or updating a GitHub pull request that changes
an installer, privilege boundary, BWS or secret handling, machine-wide
configuration, reusable Codex guidance, or the validation that protects those
areas.

## Goal and roles

Run reviews until the newest review reports no issues. The loop never asks the
user anything. An issue that keeps coming back starts a redesign, an issue that
survives every redesign narrows the pull request, and an issue that survives
every narrowing ends the loop as a persistent concern (see Recurring issues,
Narrowing, and Persistent concerns). The
implementation agent owns all edits, verification, commits, pushes,
pull-request updates, and worktree cleanup. Each review follows
system-mr-review.md, which runs the shared `code-review` skill. The loop
follows every skill it runs, except that it skips any step in one that would
ask the user something, wait on them, make them do something, or interrupt
them.

## Issues and notes

Every finding is an issue, stale documentation, or a note.

Apply [Working results](../../../../agents/config/AGENTS.md#working-results)
"Assume good faith" when deciding what to report and fix.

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
never fixed, redesigned, narrowed, or counted toward recurrence by the loop.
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
- A lesson belongs to its fix: it moves with the fix when a narrowing breaks
  the fix out, and it goes when a redesign replaces the fix.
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

The loop counts at three levels. Each count restarts at zero when the level
above it starts over; the history of findings, recurring concerns, and designs
tried is never erased.

- Run at most 5 review iterations per design. A 5th review that still reports
  an issue triggers a redesign. A redesign starts a new design,
  so the review count restarts at zero.
- Run at most 3 redesigns per round. The original pull request is the first
  round, and each narrowing starts a new round, so the review and redesign
  counts both restart at zero.
- Run at most 3 narrowings for one pull request. This count never restarts.
- Never stop to ask the user. When a finding needs a product, scope, or risk
  decision, make it with the conflict policy in
  .agents/skills/emi-dev-machines/SKILL.md, preferring least privilege,
  recoverable behavior, and user-owned state. Record the decision and why under
  `## What needs your decision`, and continue.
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
   - **Recurring**, or any issue on the design's 5th review: redesign, or
     narrow when the round's redesigns are used up.
   - **Note**: record it under `## What to watch`.
   - **Any other issue**: fix it in the implementation worktree. Fix a bug with
     the `diagnosing-bugs` skill; if it finds no correct seam for the
     regression test, record that under `## What to watch`, as the skill says
     to flag it. Write tests with the `tdd` skill.
4. For fixed issues, record each lesson as Lessons describes, run the relevant
   verification, commit without bypassing hooks, push the source branch, and
   update the pull-request title or description when the new work changes
   reader-relevant scope or evidence.
5. Run a new review after every source-branch update. Do not reuse an earlier
   review's sub-agents.

The iterator succeeds when the newest review reports no issues. When its only
issues are flip-flops, the iterator ends too, with those unclear requirements
recorded; report that as finished with unclear requirements, not as clean.
However the iterator ends, run the Staleness cleanup before handing back.
Report the number of rounds, the redesigns and reviews in each, any break-out
pull requests, the lessons recorded, any unclear requirements, what the
cleanup changed, and the final verdict when handing the pull request back to
the user, or when merging it into an integration branch as the shared seed's
"Integration branches" allows.

## Recurring issues

An issue recurs when two consecutive reviews of the same design report the
same issue, of the same nature (the same kind of bug, contradiction, or failed
requirement), however it is worded and wherever it appears. Notes never
recur. An issue that appears, is fixed, and does not appear in the next review
has not recurred, even if it returns later; fix it again. A review of a new design is never consecutive with
a review of the design it replaced.

A recurring issue means the current design is producing it, so patching it
again is not allowed. A design whose 5th review still reports an issue means
the same, even when no single issue recurred. Either one is a redesign trigger.
Do not ask the user. Redesign, unless the round has already had 3 redesigns;
then narrow instead.

When several issues trigger at once, redesign once for a cause they share.
When they share none, redesign for each in turn, each counting as one
redesign; if the round runs out of redesigns, narrow once, moving out the parts
the issues left belong to. That narrowing starts a new round, so any issue that
comes back gets fresh redesigns there.

In the steps below, the concern is the recurring issue, or for a design that
used up its reviews, the issues still open after its 5th review.

A redesign:

1. Frames the problem from the recurring finding, every earlier finding about
   the same concern, and each design already tried for it, including designs
   tried in earlier rounds.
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
5. Starts a new design: the review count restarts at zero and a new review
   runs on the new source tip.

## Narrowing

A redesign trigger after the round's 3 redesigns means the concern is no
longer a design problem but a scope problem: the pull request covers more than
one reviewable change. Narrow it automatically. Do not ask the user.

1. Split the change into the part the concern belongs to and the rest. The
   rest must still be a coherent, verifiable change on its own; if it is not,
   move out the smallest additional part that makes it one.
2. In the implementation worktree, remove the broken-out part with a new
   commit. Never rewrite or force-push the published source branch to do
   it. A rebase the shared seed's "When to rebase" rule calls for produces a
   new source tip that the next review round reviews.
3. Check that the rest works on its own before anything else: search the
   branch for every file, name, and command the broken-out part touched, and
   fix, in the same commit, whatever in the rest would now break or fail,
   including code, checks, tests, and anything they read. Run the repository's
   checks. Documentation that still describes the broken-out part goes on the
   cleanup list.
4. Create a break-out branch from the narrowed source tip in its own sibling
   worktree, restore the broken-out part there in a new commit, and push it.
5. Open one draft pull request for the break-out branch with
   `gh-agent pr create --draft`. Target the narrowed pull request's source branch when the
   broken-out part depends on it, otherwise the same target branch. Its
   description names the pull request it came from, the concern,
   each design tried for it and why it did not settle the concern, and, in
   `Before merge:`, that the concern is unresolved. When step 1 moved out an
   additional part only to keep the rest coherent, the description names that
   part separately and says it has not been reviewed. Do not run this iterator
   on a break-out pull request.
6. Verify the narrowed branch, push it, and update the narrowed pull request's
   title and description to its reduced scope. Add a `## What was broken out`
   section, or extend the existing one, so it links every break-out pull
   request and says what moved, why, and the order they merge in.
7. Start a new round on the narrowed pull request: the review and redesign
   counts restart at zero and a new review runs on the new source tip.

## Persistent concerns

When a redesign trigger comes in the round after the 3rd narrowing and that
round's redesigns are used up, stop the loop instead of narrowing a 4th time.
Do not ask the user. Leave the branch at its last verified state and add the
persistent concern to the pull-request description under `## What to watch`
and in `Before merge:`. Say what it is, which rounds, designs, and narrowings
it survived, and which of these it most likely is:

- a conflict between the reviewer's standards and the repository's own
  guidance;
- a problem that already exists on the target branch; or
- a spec the pull request cannot satisfy as written.

Every issue still open when the loop stops this way is a persistent concern,
recorded the same way.

Report the same in the handback.

## Staleness cleanup

Run once, after the iterator ends however it ends, on the final state of the
pull request, and again on each break-out pull request.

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

The cleanup never adds to the review, redesign, or narrowing counts and never
reopens the iterator.

This workflow authorizes creating the break-out branches, worktrees, and draft
pull requests. Remove the break-out worktrees at the same time as the
implementation worktree.
