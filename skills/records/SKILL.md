---
name: records
description: Use in a repository that keeps decision and bug records (`docs/decisions/`, `docs/bugs/`, `.agents/records.json`) before the first edit, before proposing an alternative to a decided rule, and whenever a change makes a decision or fixes a bug whose cause was not obvious. Also use to choose the guardrail that stops a bug coming back, and to set records up in a repository that has none.
---

# Records and guardrails

- **Guidance and history:** A repository's agent guidance holds its current rules. The history behind them lives in records: one file per decision in `docs/decisions/` and one per non-obvious bug in `docs/bugs/`. Records stop agents re-proposing rejected options, undoing fixes they do not understand, and repeating a mistake in a new place. A shared design can remove the mistake from every caller. (Principle: one-truth)

- **Command:** The `agent-records` command does the bookkeeping. If it is not on `PATH`, run `node <this skill's folder>/scripts/agent-records.mjs` instead. Run `agent-records --help` for every command. Where a repository's own guidance names its own records commands, such as `pnpm records`, use those instead: `agent-records` would rewrite its generated files in a different form. (Principle: know)

## Before the first edit

- **Lookup:** Run `agent-records <files or folders>` for what the change touches. It prints matching project topics and installed topics from `~/.agents/*.md` with an `Applies to` header, active decisions and bug records. Each bug shows its Rule and any Class pointer. A resolved Rule prints the current guidance. An older lesson appears only when resolution is incomplete. Project checks use only repository guidance so they work the same without installed topics. (Principle: know)

- **Topics:** Read every topic file it names. (Principle: know)
- **Decisions:** Read a decision before proposing an alternative to it. Do not propose an alternative the record lists as rejected unless its "Revisit when" condition has come true or the owner asks. (Principle: know)
- **Bugs:** Read the rule each bug points to and its class guard. Read the full record when those leave a question, including before replacing a protection. (Principle: know)

## When to write a record

- **Timing:** Write it in the same change as the work. (Principle: true)

- **Decision record:** Record an owner decision, confirmation of a proposal or a real choice between alternatives during implementation or review. (Principle: true)
- **Decision status:** Mark a choice `Active` when the owner settles it or someone makes it under the owner’s standing delegation. Use "Decided by" to name the decision maker and any delegation, or say whose confirmation is pending. Keep anything still awaiting the owner `Proposed`, in a separate linked record if other parts are already settled, so one status never vouches for both. (Principle: true)
- **Bug record:** a bug whose cause was not obvious from its symptom. Say why the fix won over the obvious alternative. Skip typos and one-off slips that no rule would prevent. A fix gets a decision record too only when it also settles a design choice beyond the bug. (Principle: true)

- **Template:** Start each with `agent-records new decision <title>` or `agent-records new bug <title>`, which picks the next number and fills in the template from the folder's README. Fill every required header line, and delete an optional one (`Area` on a decision, `Class`) that does not apply. A header line may wrap onto indented lines; any other line in the header fails the check, because no tool reads it. (Principle: know)
- **Index:** Then run `agent-records index`. Never edit the generated index tables or class lists by hand. (Principle: one-truth)
- **Changing decisions:** Preserve accepted decisions. Link a replacement with "Superseded by", or a partial change with "amended by" and a matching "amends" link back. (Principle: one-truth)

- **References:** Keep rules and their reasons in the guidance. Cite the record there (`D0007`, `B0016`) and point the bug's Rule line back to the guidance. Keep the incident and rejected alternatives in the record. (Principle: one-truth)

- **Rule lines:** On a bug's Rule line link the project guidance file, then quote each bold bullet label or section heading there (the document title is excluded), for example `[Shell](../agents/shell.md) "Install"`. Use another link for the next file. Exact labels win, then unique opening words. Keep historical quotes in parentheses. (Principle: one-truth)
- **Moving lessons:** When migrating an old "How to avoid it" section, move any missing instruction into the guidance and name its rule on the Rule line. Narrow a moved instruction only if the original fix shows it cannot be met. Identify moved instructions in the pull request and remove the lesson once the rules resolve and cover it. (Principle: one-truth)

## Assume good faith

- **Good faith:** When building or reviewing tools and guardrails, ask what an agent following the instructions could reasonably get wrong and what would break. Make the safe path easy. Leave contrived edge cases and deliberate workarounds out of patches and review findings. Keep real security boundaries and explicit requirements intact. (Principle: cause)

## Choose the strongest guardrail

- **Choosing safeguards:** Apply "Assume good faith" when choosing a guardrail. (Principle: cause)

- **Selection:** For every non-obvious bug and every decision ruling something out, identify what would let another caller make the same mistake. Use the first approach that addresses that cause, even in a project without records. (Principle: cause)

- **Step 1 · Design:** Change the design. Remove a duplicate source, route callers through one implementation, or give the invalid state no representation. Retire any rules, exceptions and checks this makes unnecessary. Keep the tests that prove distinct behavior. (Principle: less)
- **Step 2 · Enforcement:** Enforce the safe path. If ordinary code can still miss it, extend an existing static check first. Cover the class with one enforcement check where possible. Give it a useful message, a case it must flag and a nearby case it must pass. (Principle: cause)
- **Step 3 · Behavior:** Exercise the behavior. Where a static check cannot distinguish the mistake, test through the interface the caller uses. Include the refusal or failure and check what actually changed. (Principle: watch)
- **Step 4 · Hooks:** Use a hook for a decision only visible at commit, push or tool use. (Principle: cause)
- **Step 5 · Judgment:** Leave judgment to guidance where a person or agent must assess the result. (Principle: less)

- **Remaining gaps:** Name any remaining gap in the Fix section or, without records, the change report. A symptom check is a last resort. Say what it misses and why the cause could not be removed. Cite the record beside a partial check where the repository ships those references. (Principle: true)

## Bug classes

- **Shared cause:** When a second bug shares a cause, link both records to one class in `docs/bugs/classes.md`. Describe how to recognize it, give it one `Its guard:` line naming the shared protection and its limits, and a `Records:` line for the generated list. Use `Class` with a link to the heading, or `none; no class fits` after checking. (Principle: cause)
- **Class review:** Before a pull request, compare the change with the recorded bug classes. Recurrence is a reason to revisit the design. (Principle: cause)

## Wire it into the project

- **Availability:** The command is installed per machine, so CI and machines without it lack it. Guard each call with `command -v agent-records` and print that the records check was skipped when it is absent, so a commit or CI run on such a machine does not fail on a missing command. (Principle: know)
- **Check:** Run `agent-records check` from the project's check command. It checks record structure, links, references, class descriptions, indexes, topic routing and the configured entry size. It cannot judge coverage. (Principle: watch)
- **Layout:** `.agents/records.json` sets the layout. Use project-relative paths and globs. A later matching glob wins, with `!` for exclusions. Every key is optional, and unknown keys are an error. (Principle: one-truth)
  - `entry` (default `AGENTS.md`): the guidance entrypoint.
  - `router` (default the entry): the file that must name every topic file.
  - `topics` (default `docs/agents`): the folder of topic files, each with an `Applies to` line naming its files in backticks; `null` for none.
  - `decisions`, `bugs` (defaults `docs/decisions`, `docs/bugs`) and `classes` (default `docs/bugs/classes.md`): the record locations.
  - `documents`: more Markdown files whose links and cited IDs are checked.
  - `citers`: globs of other files whose cited IDs are checked.
  - `budgets.entry.file`: optional byte limit for the always-loaded entry.
  - `checkAreas` (default `true`): whether every Area entry must match a file.
- **Tagged guidance:** `tagged`: map project paths or globs to `{}` for every top-level bold rule bullet, or restrict a file with `{"only":["Rules"]}` or `{"except":["Examples"]}` by level-one or level-two heading. An exact path takes precedence over the first matching glob. End each rule with one principle tag using a slug from the constitution. See the format example below. Fenced examples, `Applies to` and entry bullets labelled with links are exempt. (Principle: one-truth)
- **Record scope:** `ruleRecords`: globs of bug records whose Rule lines must resolve as in "When to write a record". Targets are the entry, project topics and files in `tagged`. (Principle: one-truth)
- **Source references:** `codeReferences`: globs of source files to check for references to those targets. Use the full project path and a quoted label, for example `docs/agents/shell.md "Install"`. A project topic path needs a label unless it is a quoted string constant. Other files such as instruction seeds can also be program inputs. Cite a rule there with the same quoted label and use a bare path to name just the file. (Principle: one-truth)

Tag format: `(Principle: <slug>)`

## Set it up

- **New repository:** In a repository with no records, propose the setup to the owner at the first decision or non-obvious bug, and set it up once they agree. Never set records up in a third-party repository; propose the rule in your report instead. (Principle: know)

- **Step 1 · Initialize:** Run `agent-records init`. It creates `.agents/records.json`, both record folders with their READMEs and templates, and `classes.md`, and never overwrites a file. (Principle: know)
- **Step 2 · Project policy:** Add the policy to the repository's `AGENTS.md`: run `agent-records` before the first edit, and write records as "When to write a record" says. Point to this skill rather than copying it. (Principle: one-truth)
- **Step 3 · Wire checks:** Wire the check as above. (Principle: one-truth)
- **Step 4 · Backfill:** Backfill decisions and non-obvious bugs from the pull request history and from any "rejected because" or incident stories in the guidance. Remove the story, cite the record and preserve the rule and its reason. Apply "Rewording" in `~/.agents/writing.md` when changing the wording. If a skills-only update left that guide unavailable, keep the original wording until a full install supplies it. (Principle: know)
