---
name: records
description: Use in a repository that keeps decision and bug records (`docs/decisions/`, `docs/bugs/`, `.agents/records.json`) before the first edit, before proposing an alternative to a decided rule, and whenever a change makes a decision or fixes a bug whose cause was not obvious. Also use to choose the guardrail that stops a bug coming back, and to set records up in a repository that has none.
---

# Records and guardrails

A repository's agent guidance holds its current rules. The history behind them
lives in records: one file per decision in `docs/decisions/` and one per
non-obvious bug in `docs/bugs/`. Records stop agents re-proposing rejected
options, undoing fixes they do not understand, and repeating a mistake in a
new place. Guardrails stop the mistake mechanically, so the lesson does not
depend on an agent reading prose.

The `agent-records` command does the bookkeeping. If it is not on `PATH`, run
`node <this skill's folder>/scripts/agent-records.mjs` instead. Run
`agent-records --help` for every command. Where a repository's own guidance
names its own records commands, such as `pnpm records`, use those instead:
`agent-records` would rewrite its generated files in a different form.

## Before the first edit

Run `agent-records <files or folders>` for what the change touches. It prints
the topic files that cover them, the active decisions that govern them, and
the bug records that name them, each bug with its one-line lesson and the
checks that guard it.

- Read every topic file it names.
- Read a decision before proposing an alternative to it. Do not propose an
  alternative the record lists as rejected unless its "Revisit when"
  condition has come true or the owner asks.
- Read an unguarded bug record in full before changing the code its fix put
  there. A guarded record needs reading only before you change or disable its
  guard, or when the guard fails.

## When to write a record

Write it in the same change as the work:

- **Decision record:** the owner decides something, a proposed rule is
  confirmed, or a real choice between alternatives is made while building or
  reviewing. A decision the implementer made that the owner has not confirmed
  gets the Status `Proposed` and says so in "Decided by", so no later agent
  mistakes a guess for the owner's choice. When the owner decided part of a
  change and the implementer filled in the rest, write the unconfirmed part
  as its own `Proposed` record linked from the `Active` one; a single record
  carries one Status, and `Active` would vouch for the guesses too.
- **Bug record:** a bug whose cause was not obvious from its symptom. Say why
  the fix won over the obvious alternative. Skip typos and one-off slips that
  no rule would prevent. A fix gets a decision record too only when it also
  settles a design choice beyond the bug.

Start each with `agent-records new decision <title>` or
`agent-records new bug <title>`, which picks the next number and fills in the
template from the folder's README. Fill every required header line, and
delete an optional one (`Area` on a decision, `Class`, `Guard`) that does not
apply. A header line may wrap onto indented lines; any other line in the
header fails the check, because no tool reads it. Then run
`agent-records index`; never edit the generated index tables or class lists
by hand. Never rewrite an accepted decision: mark it superseded and write a
new one.

Keep the guidance to rules and their reasons, and cite each rule's record
(`D0007`, `B0016`); only the narration of past incidents and of rejected
options goes in the record. Keep a bug record's "How to avoid it" section to a
sentence or two, because the command prints it as the lesson.

## Choose the strongest guardrail

For every bug whose cause was not obvious, whether or not the repository keeps
records, and every decision that rules something out, take the first rung that
fits. Say why the stronger rungs did not fit in the bug record's Fix section,
or in the pull request description where there is no record:

1. **Make it impossible by design.** Remove the second copy of a rule or value
   so both sides derive it from one source; route every caller through one
   wrapper that enforces the rule; give the illegal state no representation in
   the types or the schema. The `codebase-design` skill has the vocabulary.
2. **A static check.** A lint rule, a type, or an assertion in the project's
   check script that fails on the bug's shape. Match only the shape the bug
   had, so the message is true of everything it flags. Try it on one case it
   must flag and one near miss it must pass. Its message or a comment beside it
   cites the record ID.
3. **A test** at a seam the `tdd` skill would choose, that fails on the old
   code first and cites the record ID.
4. **A hook** for what only shows at commit, push, or an agent's tool call,
   such as a pre-commit check or an agent `PreToolUse` guard.
5. **A prose rule** in the guidance, only for what still needs judgment.

A check that covers the whole cause, in every file the record's Area names,
goes on the record's `Guard` line. Before adding the line, show the check
failing with each part of the fix reverted; a check that covers only part of
the cause cites the record in a comment instead. `agent-records check` then fails when a
guard is deleted, renamed, or stops citing the record, so a protection cannot
vanish silently. Leave the Guard line out while any part of the cause still
needs judgment or a manual check.

## Bug classes

`docs/bugs/classes.md` sums up the kinds of bug that keep coming back: how to
recognise each and what its fixes had in common. Add a class when a second bug
of one kind arrives, and tag both records with a `Class` line. Check a change
against every class before opening a pull request. A class whose bugs keep
arriving is a sign that rung 1 or 2 was skipped.

## Wire it into the project

- The command is installed per machine, so CI and machines without it lack
  it. Guard each call with `command -v agent-records` and print that the
  records check was skipped when it is absent, so a commit or CI run on such a
  machine does not fail on a missing command.
- The project's check command runs `agent-records check`, which names the
  file of each problem it finds:
  - header lines and titles that are missing, repeated, or unreadable, and a
    decision Status that does not start with Active, Proposed, or Superseded;
  - record files misnamed or numbered twice, and a bug without its lesson;
  - an Area entry that matches no file;
  - a guard the project does not run, that is not a file, or that does not
    cite its record, or a guard `guardRequirements` demands that is missing;
  - a Class link to a missing class, or a class without its records line;
  - a missing record README or classes file, a README without its Index
    heading, or a stale index;
  - a dead link or heading anchor, or a cited record ID with no record;
  - an unrouted topic file, and guidance over its byte budget.
- The pre-commit hook runs `agent-records staged`, which lists the unguarded
  bug records for the staged files and prints nothing when there are none.
- `.agents/records.json` sets the layout. Every key is optional, and unknown
  keys are an error:
  - `entry` (default `AGENTS.md`): the guidance entrypoint.
  - `router` (default the entry): the file that must name every topic file.
  - `topics` (default `docs/agents`): the folder of topic files, each with an
    `Applies to` line naming its files in backticks; `null` for none.
  - `decisions`, `bugs` (defaults `docs/decisions`, `docs/bugs`) and
    `classes` (default `docs/bugs/classes.md`): the record locations.
  - `documents`: more Markdown files whose links and cited IDs are checked.
  - `citers`: globs of other files whose cited IDs are checked.
  - `guards`: globs, with `!` exclusions, of the files a Guard line may name.
    Add a pattern only once the project's check runs those files.
  - `guardRequirements`: a list of `{ "area", "guard", "reason" }`, demanding
    a kind of guard for records in an area, such as a lint rule for code no
    unit test runs.
  - `budgets`: byte limits as `{ "entry": { "file", "bullet" }, "topic":
    { "file", "bullet" } }`, for the whole file and for one `- ` bullet.
  - `checkAreas` (default `true`): whether every Area entry must match a file.

## Set it up

In a repository with no records, propose the setup to the owner at the first
decision or non-obvious bug, and set it up once they agree. Never set records
up in a third-party repository; propose the rule in your report instead.

1. Run `agent-records init`. It creates `.agents/records.json`, both record
   folders with their READMEs and templates, and `classes.md`, and never
   overwrites a file.
2. Add the policy to the repository's `AGENTS.md`: run `agent-records` before
   the first edit, and write records as "When to write a record" says. Point
   to this skill rather than copying it.
3. Wire the check and the hook as above.
4. Backfill decisions and non-obvious bugs from the pull request history and
   from any "rejected because" or incident stories in the guidance. Then delete
   only the sentences that narrate a past incident, keep each rule and its
   reason as written rather than rewording them, and cite the record.
