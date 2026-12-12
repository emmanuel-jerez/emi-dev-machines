# Plan: bring the global harness and this repository to the fantasy app's constitution and guidance model

- **Status:** owner decisions confirmed on 2026-12-04 ("git proceed with recommendations and all decisions are confirmed"). The plan text, including the constitution's generic wording the owner asked to sign off, is reviewed in its own pull request; the overlapping design-first changes are tracked below. What has landed, its PRs and the next step are in "Progress".
- **Written against:** emi-dev-machines `main` at `30b2188`; the fantasy app (`/home/emi/projects/emi-premier-league-fantasy-app`) `main` at `5a17adf`. Line numbers are from those commits; when one has moved, find the target by searching for the quoted text.
- **Audience:** the coding agent that carries out the plan. Read the whole file before the first step.
- **Origin:** a planning conversation between the owner and an agent on 2026-12-04: six read-only investigations (the global seeds, the skills and repository guidance, the records skill against the fantasy app's tool, watching installer runs, aligning the fantasy app, and an element-by-element gap analysis). The owner answered every open question; one reading of an answer, under "Records tool", is flagged in the plan's PR for the owner to correct if it is wrong.

## Start here

- **Target state:** the fantasy app's constitution, guidance structure and agent workflow are the owner's final, approved model. This plan moves the global harness (what `scripts/install.sh` and `scripts/install-macos.sh` install on every machine) and this repository's own guidance to that model. Do not redesign it: where this plan and the fantasy app disagree on something the owner decided there, the fantasy app wins; stop and ask the owner only when porting it faithfully is impossible, saying what blocks it.
- **Go-ahead:** start a step only when the owner says go and names it. That approval covers the step's PRs and the fixes their review loops make. Work outside the step needs a new approval (the shared seed's "Approval before coding").
- **Pull requests:** each sub-step lands as one small PR (step 4.3 as several) through the `git-proceed` skill, landing as the shared seed's "Integration branches" rule says.
- **Before the first edit of each PR:** follow [Decision And Bug Records](../../AGENTS.md#decision-and-bug-records) and read every rule file, decision and bug record the lookup names.
- **Each PR:** keeps `./scripts/check.sh` green; updates `README.md`, `docs/reference.md` and every skill, seed and rule its change affects in the same PR (AGENTS.md "Verification"); writes the decision or bug records the step names, which is part of every step's Done; and runs the installer watch when owner decision "Installer watch" requires it.
- **Machine state:** every step that changes a seed, a skill or an installed command needs a full installer run on each of the owner's machines after its integration pull request merges. Say so in that PR's `After merge:` line. A machine that has not been reinstalled keeps the old harness; nothing detects that today (see "Evidence").
- **Compatibility:** projects that rely on the global harness must keep working at every merge. The fantasy app has its own copy of the constitution until step 7, and its `scripts/records.ts` does not call `agent-records`, so steps 1 to 6 cannot break its checks. From step 3.1 until step 7.2, its `AGENTS.md:75` and `:79` still say they override the global harness; step 2's records alignment and the global rules already allow what they do, and step 7.2 removes both. Step 7's order keeps both repositories with the constitution at every point.
- **Settled decisions:** the section "Owner decisions" is final, and where one of them adapts the fantasy app's model for the global harness, the owner decision wins over "Target". Do not reopen one or propose an alternative to it.
- **Progress:** each PR updates the table in "Progress" for its sub-step: its State cell names what landed and the next sub-step, and the PR description holds the rest of the checkpoint `workflows/durable-execution.md` step 3 asks for (the validation that passed, the remaining risk and the exact next safe command). Resume as that workflow's step 4 says. When every step has landed, delete this file in the last PR; the decision records hold the history (owner decision "Process").

## Why this plan exists

- **The owner finished the model in the fantasy app.** Its plan (`docs/plans/2026-12-02-constitution-and-class-guards.md` there) put a constitution at the root of its guidance, cut the guards that caught nothing, made every fact live in one place, wrote its guidance for agents, and tagged every rule with the principle it applies. That is now how the owner wants every agent to work.
- **The global harness predates it.** When this plan was written, repository guidance overrode shared rules, the records skill taught `Guard:` lines and shape-matched checks, passing checks counted as verification, and rules appeared in several files. See Progress for what has changed.
- **The constitution belongs in one place.** It is not about the league: its essay, "How to apply" block and six principles hold for every project. The global seed is loaded by every agent in every project, so it is the one source; projects keep only what is specific to them.

## Objectives

1. **One root, everywhere.** The constitution sits at the top of the global seed as a floor every project adds to and none overrides; every rule in the seeds, their topic files, the bootstrap skills and this repository's guidance names the principle it applies (imported skills stay as upstream wrote them).
2. **Cut before adding.** The always-loaded seeds shrink before the constitution goes in; copies become pointers; rules shaped around one past incident become rules about its class.
3. **Records like the fantasy app's.** No `Guard:` lines, each bug class names its guard, a bug's Rule line points to a labelled rule that the lookup prints, and only entry files have a size cap (each repository's `AGENTS.md`, and the seeds as the global harness's entry files).
4. **One truth.** Every fact, rule, decision and name lives once; checks catch references that no longer resolve.
5. **Agent-first guidance.** The fantasy app's writing rules apply to the harness: a bold label as the search key, one rule per bullet, one line per bullet, a principle tag.
6. **Watch it work.** Verification means seeing the change behave as its user meets it. Installer changes are watched running in a throwaway container; what cannot be watched is reported as unverified.

## Owner decisions

Decided or confirmed by the owner on 2026-12-04, or, where marked, the fantasy app's own owner decision carried over under "Target". Final; see "Start here".

- **Target:** the fantasy app's constitution, guidance and workflow are the finished model; this plan ports it.
- **One source:** the global seed (`agents/config/AGENTS.md`, installed as `~/.agents/AGENTS.md`) holds the constitution. Projects keep only what is specific to them, such as who `watch`'s user is.
- **Floor:** the constitution is a floor a repository adds to but never overrides. The fantasy app's "How to apply" block settles the rules under it: rules apply the principles and must be followed; when one seems to work against its principle, say so and propose a change, never break it. That holds for every rule, shared or a project's; the floor limits what a project's guidance may say, not how an agent treats a rule that conflicts.
- **Specificity:** the constitution's principles bind every skill, imported ones included. Among the shared rules and skills (everything the global harness installs: the seed, its topic files, bootstrap and imported skills), the one written most specifically for a task decides how it is done, unless a rule in the seed or its topic files says in its own text that it holds inside skills, as "Approval before coding" does with "Imported skills too". A project's own rules and skills only add: they cover the project's own tasks and name its commands; where one disagrees with the shared rules or skills, the shared text holds and the disagreement is proposed as a change. This replaces "imported skill wins".
- **Generic wording:** the constitution moves with generic wording: "this private league app" becomes the owner's projects; "a working result for the league" becomes a working result for the project's users; `watch`'s user becomes the user the project names, and for tooling the agent who runs it. The text, and the full list of its differences from the fantasy app's section, are in "Constitution text"; the slugs do not change.
- **Records, as the fantasy app keeps them:** the global records skill and `agent-records` drop `Guard:` lines, `staged`, the required "How to avoid it" lesson and the per-bullet and topic budgets; they gain Rule-line resolution and printing, the principle-tag check, the code-to-doc reference check, each class's "Its guard:", the "amended by" status forms and the fantasy app's index fix.
- **Records tool:** the global skill's rules match the fantasy app's, so the fantasy app's override (`AGENTS.md:79` there) can go. The owner confirmed that the fantasy app "keeps a slim records.ts for its own checks" while one shared tool waits until its build can get `agent-records`. This plan reads that as: the app keeps its `scripts/records.ts` whole until the shared tool arrives ("Later"), because slimming it earlier would drop checks the app still needs, and then slims it to the app's own checks (such as its tag lists and code references). The plan's PR asks the owner to confirm this reading.
- **Slug list:** `agent-records` holds the principle slugs as a constant, and `scripts/check.sh` checks that the seed lists the same slugs. The fantasy app pins its own copy of the list, because its checks cannot depend on a file only machines have.
- **Moved-out material:** guidance that is not needed on every task leaves the always-loaded seeds for `~/.agents/` topic files, routed through the records lookup the way the fantasy app routes its topic files; `agent-records` learns this second topic root.
- **Principle tags:** required in the seeds, the bootstrap skills and this repository's guidance, as the fantasy app's "How to apply" requires.
- **One line per bullet:** adopted as the fantasy app has it; every wrapped bullet in this repository's guidance is rewritten once.
- **Git hooks:** add a tracked pre-commit hook that runs `./scripts/check.sh`, as the fantasy app's tracked `.githooks` run its check; keep the Claude Code Stop hook.
- **Confirmations:** Step 1.0 recorded the confirmations of D0027, D0028, D0029 and D0030 here. The fantasy app's [D0121](https://github.com/emmanuel-jerez/emi-premier-league-fantasy-app/blob/e1c0ca2/docs/decisions/0121-confirm-decisions-by-results.md) already settled D0106. Where a later step supersedes or amends one, that step's record says so.
- **Installer watch:** the throwaway Docker container on this machine is how installer changes are seen working. It is required for every PR that changes installer code: what the installers do, or which files they put on a machine (`scripts/install*.sh`, `scripts/prerequisites*.sh`, `scripts/lib/`, `shell/`, `hooks/`, `bin/`, `codex/`, `claude/config/` settings, the code installed with a skill such as `skills/records/scripts/`, and adding, removing or renaming an installed file). Text inside an installed file, such as a seed rule or a skill's wording, is not installer code; like the fantasy app's in-app check, the watch is for behaviour changes. Step 5.2 lands before any other step changes installer code ("Order"); no agent may skip it, and only the owner may waive it for one change, with the PR saying so (the fantasy app's in-app check rule, carried over).
- **macOS:** stays reported as unverified; no macOS harness is part of this plan.
- **Process:** run as the fantasy app ran its plan: investigations, then this plan in the fantasy app's plan format and lifecycle (deleted with the last step's PR), review rounds, and steps the owner starts by name, landing through integration branches.
- **Check cases (carried over):** every check carries a case it must flag and a near miss it must pass. This is the fantasy app's owner decision for its lint rules ("each lint rule gets a case it must flag and a near miss it must pass"), applied to this repository's checks; step 6 brings the existing `scripts/check.sh` checks in line, and every check a step adds comes with its cases.

## Constitution text

Goes at the top of `agents/config/AGENTS.md` in step 3.1, verbatim. The owner asked for this generic wording as a draft for sign-off: it is signed off when the owner merges the integration pull request that carries this plan, and step 3.1 does not start before then. It keeps the fantasy app's format: a short essay for motivation, a labelled "How to apply" block for the operative rules, and fixed fields per principle. It cites no record IDs, because installed files never do.

```markdown
# Constitution

Agents build and keep the owner's projects; this guidance is written for them (a human can ask an agent to translate). A project stays working through how little there is to go wrong, not how many guards are piled on: every line of code, rule and check is something a future agent must read, understand and keep true. Bugs are nobody's intent; they come from designs that make the wrong thing easy, assumptions nobody checked, and work nobody watched run.

**How to apply**

- **Precedence:** the aim is a working result for the project's users. When principles pull apart, choose the best working result and say what you traded. `watch` and `true` are never traded: a result not seen working, or not reported truthfully, is not a working result.
- **Floor:** these principles bind every project, skill and rule. A project's guidance may add rules and name its own users; it may not change or drop a principle. A project rule that does is treated as "Rules and principles" says.
- **Rules and principles:** the rules in this file, in the topic files it routes to, in skills and in each project's guidance apply the principles here. Follow them; when one seems to work against its principle, say so and propose a change, never break it. This holds for every rule, shared or a project's.
- **Specificity:** among this file, its topic files and the shared skills, the one written most specifically for a task decides how it is done, unless a rule in this file or its topic files says in its own text that it holds inside skills. A project's own rules and skills only add: they cover the project's own tasks and name its commands; where one disagrees with a shared rule or skill, the shared one holds; propose the change.
- **Scope:** act on the principles within your task; propose wider changes instead of making them.
- **Tags:** a rule names its principle as `(Principle: <slug>)`.

**Principles**

- **Less is stronger** (`less`): leave the system simpler than you found it: remove before you add, reuse before you write, build nothing before it is needed. _Why:_ every concept, copy and path can break. _Not:_ fewer lines; a check that replaces many copies, a boundary check, an error path or a test that proves behaviour is part of the job.
- **One truth** (`one-truth`): each fact, rule, decision and name lives in one place; everything else derives from it or links to it. _Why:_ copies drift.
- **Know, don't assume** (`know`): look it up or prove it before relying on it: framework behaviour, data shapes, what the code really does. _Why:_ unchecked assumptions cause bugs.
- **Watch it work** (`watch`): done means seen behaving as its user meets it: the user the project names, and for tooling the agent who runs it; report what you could not watch as unverified, never as done. _Why:_ a check proves only what it covers. _Not:_ compiling or passing checks alone.
- **Say what's true** (`true`): report what you verified, what you didn't, and what you traded. _Why:_ a claimed safeguard that doesn't hold is worse than none.
- **Fix the cause** (`cause`): change the design, the assumption or the missing check that allowed a bug, and the deeper cause where there is one. _Why:_ so the whole kind goes away, not only this one.
```

Every difference from the fantasy app's section:

- **New bullets:** "Floor" and "Specificity" carry the owner's floor and specificity decisions, which the fantasy app did not need while it held its own copy.
- **Generic wording:** the essay's first sentence ("this private league app" becomes the owner's projects) and second ("The app stays working" becomes "A project stays working"), "Precedence" and `watch`, as "Owner decisions" describes.
- **Wider scope:** "Rules and principles" names the topic files, skills and each project's guidance, not only the one file and its topic files, because the global seed is the root for all of them, and ends with "This holds for every rule, shared or a project's".
- **Heading level:** `# Constitution` instead of `## Constitution`, because the seed's sections are top-level headings.

## Evidence

Verified at `30b2188` during planning unless marked otherwise. Facts about the machine (Docker, connectors, the installed seed) were observed on the planning machine on 2026-12-04.

- **Seed size:** `agents/config/AGENTS.md` is 21,463 bytes and loads into every session; `claude/config/CLAUDE.md` is 3,291 bytes and loads into every Claude Code session. Moving reference material out, turning copies into pointers and trimming repetition frees about 12.4 KB (estimate from per-bullet byte counts).
- **Contradictions with the owner's decisions:**
  - Seed line 3: "A repository's own `AGENTS.md` wins where it differs." `git-proceed`'s Ground Rules repeat it ("Follow the repo's `AGENTS.md` and local project instructions first").
  - `skills/records/SKILL.md:80-81`: "Match only the shape the bug had", against class over shape.
  - `skills/records/SKILL.md:90-96`: the `Guard` line paragraph.
  - `skills/git-proceed/SKILL.md:174-178` (step 6): verification is "tests, type checks, lint, format checks, build, or a focused smoke test", which `watch`'s _Not_ rejects. `tdd` has no step that runs the real thing, and `code-review` has no `watch` or `true` axis.
  - "Imported skill wins" is stated in this repository's `AGENTS.md` "Safety Defaults", the local skill's Conflict Policy and `docs/reference.md`'s imported-skills section; `rules/docs.md` requires every exception at all three places.
- **Copies:** rules repeated across the seed, `git-proceed`, `github-pr`, this repository's `AGENTS.md` and `rules/`, for example the merge rules (the "exit code 3, don't look for a workaround" rule is restated in `github-pr`), off-`main` and rebase (three prose copies plus `hooks/git-guard.mjs`), portability, "do not run installers", "preserve user config" and "run `check.sh`" (three copies). `docs/reference.md` restates the whole seed in about 7.5 KB of prose (estimate).
- **Rule shape (counts are estimates from the investigations):** about 15 seed bullets and 10 rule-file bullets hold several rules; about 10 rules are written around one past incident (for example the corepack, `/tmp` symlink, `maxBuffer` and Vercel-only bullets). None of the seed's or the rule files' bullets carry a principle tag; the rule files' bullets have no bold labels apart from each file's `Applies to` line.
- **Drift:**
  - The installed `~/.agents/AGENTS.md` on the planning machine lacked the "Integration branches" bullet until the owner's reinstall on 2026-12-04; nothing compares an installed seed with the repository's.
  - `scripts/check.sh:2` and `tests/test-install.sh:3` say the tests run "on Alpine in CI"; `rules/verification.md:9` says "The repository has no CI", and `.github/` holds only the pull request template.
  - Seed line 198 lists Google Calendar under "Neither side"; the Claude connector was loaded in the planning session.
  - The seed's lines 5-6 allow topic files in `~/.agents/`; none exist.
- **Records:**
  - `skills/records/SKILL.md` is 162 lines; `agent-records.mjs` is 759 lines with 32 lines about guards; four tests in `tests/agent-records.test.mjs` touch guards or `staged`.
  - 9 of this repository's 31 bug records carry a `Guard:` line; all 31 have "How to avoid it"; 12 have a `Class` line; `docs/bugs/classes.md` has 4 classes and none names a guard.
  - `.agents/records.json` sets `guards`, `guardRequirements`, an entry budget of 9,000 bytes and a topic budget of 8,000 bytes.
  - The fantasy app never calls `agent-records`: its `scripts/records.ts` (647 lines) is an independent copy that dropped Guard lines, `staged` and bullet caps (its D0098, D0099) and added the label resolver, rule printing, principle tags and code references (its D0103 to D0105). It reads the principle slugs from its own `AGENTS.md` "Constitution" section, so deleting that section before it changes breaks its `records:check`.
  - This repository's Rule lines are backticked paths with paraphrases; none resolves to a bold label today.
- **Installer watch:**
  - Docker 29.1.3 runs here (linux/arm64, the user is in the `docker` group). `orb` cannot reach the OrbStack host from this guest; no x86_64 emulation is registered.
  - `scripts/install.sh` needs no secret: bws-agent's installer runs without a token and only prints how to make the env file. gh-agent sign-in and the private clones (README steps 3 and 4) need one.
  - `tests/test-install.sh` (2,755 lines) runs installer functions against a temporary `$HOME` with stubs; nothing downloads a real artifact, checks a real signature or runs real `apt`.
  - `AGENTS.md` "Safety Defaults" and `rules/verification.md` forbid running the installers as verification.
- **Fantasy app split:** the essay, "How to apply" and all six principles are generic. Only "for the league", `watch`'s "a manager for the app" and the in-app check (its D0097, D0100) are the app's own. About half of its `docs/agents/writing.md` (bold labels, instruction first, exact identifiers, scope and exceptions, the rewording rules) and parts of `checks.md` are generic agent-writing and check craft.
- **Codex size:** the fantasy app's D0101 measured Codex 0.172.0 warning when the combined instruction files pass 32,768 bytes (diagnostic only). The seed plus the constitution plus a project's `AGENTS.md` may pass it; not measured on the current Codex.

## Order

- **Cuts before additions:** step 1 shrinks the seeds and removes copies, so the constitution fits.
- **Records before tags:** step 2 teaches `agent-records` the slugs, tags and Rule-line resolution that steps 3 and 4 rely on.
- **Constitution before the rewrite:** step 3 puts the root in place; step 4 tags and splits every rule under it.
- **Installer watch first:** step 5.2 lands right after step 1.1 (which changes comments and seed text only) and before the first step that changes installer code, step 1.2's new topic files, because the owner requires the watch for every such PR. Step 5.1 follows step 3, whose `watch` text it relies on.
- **Check cases** (step 6) can run after step 2.
- **The fantasy app last:** step 7 needs steps 2 and 3 merged into `main` and installed; its third PR also needs step 4.1.

## Step 1. Confirmations, cuts and drift (five PRs)

### 1.0 Record the owner's confirmations

- Set D0027, D0028, D0029 and D0030 to Active, recording the owner's confirmation of 2026-12-04; D0028, D0029 and D0030 point to the step that later amends or supersedes each.
- **Done:** D0027, D0028, D0029 and D0030 read Active; D0028, D0029 and D0030 name the later step that amends or supersedes them (D0027 stays as it is); `agent-records check` passes.

### 1.1 Fix the drift

- Correct the "Alpine in CI" comments in `scripts/check.sh` and `tests/test-install.sh` to match "The repository has no CI", and the seed's "Not available" list. The seed's topic-file meta line stays: step 1.2 makes it true.
- **Done:** neither file claims CI; the "Not available" list matches the connectors the step observes, listed in its PR.

### 1.2 Move reference material out of the seeds

- Move the tools-and-services inventory and "Database tests" from the seed to `~/.agents/` topic files installed by the seed installer, keeping one seed line that points to each by name; those pointers are the route until step 2.3 teaches the records lookup the `~/.agents/` root. The "look on `PATH` before going without" rule and the Safety consent rule stay in the seed.
- Measure the combined instruction size on the current Codex and record it.
- **Done:** the seed shrinks by about 5 KB and points to each topic file by name, keeping the `PATH` and Safety consent rules; the installer and its tests install the topic files; README and `docs/reference.md` describe them; the PR records the measured Codex size behaviour.

### 1.3 Copies become pointers

- Reduce every copy found in "Evidence" to a pointer naming the exact heading, in one sweep per rule (`rules/docs.md`'s pointer rule and the class "Restated rule in a dependent file").
- Shrink `docs/reference.md`'s restatement of the seed to a summary that points to the seed.
- Trim the Claude-only monitoring rules' repetition.
- **Done:** each copy the PR lists (from "Evidence" and a sweep for repeated rules) is a pointer by exact heading; `docs/reference.md`'s seed section is a summary pointing to the seed; the monitoring rules state each cadence and rule once; byte counts before and after in the PR.

### 1.4 Rules about classes, not incidents

- Rewrite each incident-shaped rule as the general rule it stands for, with the incident in its bug record.
- Add a byte budget for each seed, as the fantasy app caps its `AGENTS.md`, enforced by `scripts/check.sh` and set from the sizes step 1 reaches.
- **Done:** every incident-shaped rule the PR lists (found by a sweep of the seeds and rule files) names its class or general cause; across steps 1.2 to 1.4 the seeds shrink by about the 12 KB "Evidence" estimates, with the measured sizes in the PR; each seed is under its budget, and the budget check has a case it must flag and a near miss.

## Step 2. Records like the fantasy app's (three PRs)

### 2.1 Cut the Guard machinery

- Remove from `skills/records/SKILL.md`, `agent-records.mjs` and its tests: `Guard:` lines and their check, `staged` and the pre-commit listing, the per-bullet and topic budgets, and "Match only the shape the bug had" (the class is the target). Keep the guardrail ladder with a case it must flag and a near miss for every check.
- Unknown `.agents/records.json` keys are an error today: make `guards`, `guardRequirements` and the topic and per-bullet budgets print a removal message instead of failing projects that still set them.
- Migrate this repository's 9 guarded records and remove those keys from `.agents/records.json`.
- **Records:** a decision that supersedes D0029 and amends D0030 and D0031.
- **Done:** no bug record has a `Guard:` header line; the skill, the tool and its tests no longer teach, read or test `Guard:` lines, `staged` or per-bullet and topic budgets, and the skill no longer says "Match only the shape the bug had" (decision records and history text keep their past mentions); a config that still sets a removed key passes with a message, and this repository's config no longer sets them; the guardrail ladder keeps its must-flag and near-miss cases; `agent-records check` passes here.

### 2.2 Classes name their guard

- Teach the skill and the tool each class's "Its guard:" line and the `Class: none;` form; backfill this repository's 4 classes.
- Port the "amended by" status forms and the fantasy app's index fix.
- **Done:** each of the 4 classes names its guard; the tool fails a class without one and accepts `Class: none;` and the "amended by" forms; the index shows "Active" for every active decision.

### 2.3 Rules instead of lessons, tags and references

- Drop the required "How to avoid it" lesson from the skill's template and the tool's required sections.
- Port from the fantasy app: Rule-line resolution to a bold label, printing each bug's rule in place of its lesson, the principle-tag check against the slug constant, and the code-to-doc reference check, configured through `.agents/records.json` keys.
- Teach `agent-records` the `~/.agents/` topic root (owner decision "Moved-out material").
- This repository's records keep their lessons until step 4 gives its rules labels; then each Rule line is rewritten to resolve and the lesson goes (the fantasy app's D0105 and D0106).
- **Done:** a bug record without "How to avoid it" passes; a lookup prints the rule a resolving Rule line names; a lookup names a `~/.agents/` topic file for the files it covers; the tool's tests show each new check flagging a bad case and passing a near miss; `agent-records check` passes here with the new checks configured and turned on for no file yet (step 4.3 turns them on file by file).

## Step 3. The constitution in the seed (one PR)

### 3.1 Constitution and floor

- Add "Constitution text" at the top of `agents/config/AGENTS.md`, replacing line 3's "A repository's own `AGENTS.md` wins where it differs".
- Replace "imported skill wins" at its three places with a pointer to the constitution's "Specificity" label, and update `git-proceed`'s Ground Rules line the same way. Rewrite `rules/docs.md`'s instruction to record each exception at those three places: a shared rule that must hold inside skills says so in its own text, as "Approval before coding" already does.
- Make `check.sh` fail when the seed's slugs differ from `agent-records`'s constant.
- **Records:** a decision for the constitution and the floor (amends D0009 and D0026).
- **Done:** the seed carries the constitution and no "repo wins" line; no active guidance says "imported skill wins" (records and this plan keep their past mentions), and each former place points to "Specificity"; `git-proceed`'s Ground Rules no longer put a repository's guidance first; `rules/docs.md` says a rule that must hold inside skills says so in its own text; the slug check fails on a changed slug and passes the matching list; the seeds stay under their budget.

## Step 4. Writing and structure (one PR per file group)

### 4.1 Global writing and checks guidance

- Port the generic rules of the fantasy app's `docs/agents/writing.md` ("Writing rules", "Changing a rule") and `checks.md` to `~/.agents/` topic files, without its record IDs or app-only rules (tag mechanics, help page, ESLint).
- Add the plan format (the header, "Start here", "Owner decisions", "Evidence", steps with "Done", "Not verified", "Later", "Progress", delete when done) to the `docs-maintenance` skill's "Saved plans".
- **Records:** a decision carrying the fantasy app's D0103 to D0106 into the harness (amends D0028's rewording clause).
- **Done:** the installer installs the topic files and its tests cover them; the seed points to each by name; no ported rule cites a record ID; the records lookup names them for the files they cover; `docs-maintenance`'s "Saved plans" describes the plan format and its lifecycle.

### 4.2 This repository's structure

- Add a fact map ("Where the rules live"), a topic routing table and a glossary to `AGENTS.md`, as the fantasy app has them.
- Name this repository's `watch` user in `AGENTS.md`: the owner on a freshly installed or reinstalled machine, and for tooling the agent who runs it.
- Add the tracked pre-commit hook that runs `./scripts/check.sh`, which already takes the machine's suite slot. This repository has no `package.json`, so the fantasy app's `prepare` script cannot turn the hook on; choosing how each clone enables it is an implementation choice the step records in its PR and documents (lead, not verified).
- **Done:** `AGENTS.md` has the fact map, routing table, glossary and `watch` user and stays under its budget; a commit in a fresh clone runs the hook once it is enabled as documented.

### 4.3 One rule per bullet, tagged (several PRs)

- Rewrite the seeds and their `~/.agents/` topic files, then `AGENTS.md`, then each rule file, then each bootstrap skill: a bold label as the search key, one rule per bullet, one line per bullet, a principle tag. Turn on the tag, Rule-line and code-to-doc reference checks for each file as it converts, and rewrite the bug records' Rule lines that point into it.
- Imported skills stay as upstream wrote them.
- **Done:** both seeds, their topic files, `AGENTS.md`, the four rule files and every bootstrap skill are converted and pass `agent-records check` with the tag, Rule-line and reference checks on; no bug record keeps a lesson of its own.

## Step 5. Watch it work (two PRs)

### 5.1 Verification is watching

- Change `git-proceed` step 6 so checks are necessary but not enough: the change is watched behaving as its user meets it, and anything unwatched is reported as unverified.
- Imported skills stay as upstream wrote them: the constitution's floor already binds `tdd` and `code-review` to `watch` and `true`, and `git-proceed`'s "Review Boundaries" already passes the repository's agent guidance to `code-review` as a standards source.
- **Done:** `git-proceed` step 6 and its PR Record ask for what was watched and what stays unverified; no bootstrap skill calls passing checks verification on their own.

### 5.2 Installer watch

- Add an installer watch that meets these criteria: it runs the real Ubuntu installer in a throwaway container with no host mounts and no secrets; it watches a fresh install, a re-run that changes nothing and creates no backups, and a run over existing user configuration that survives; and it checks what a new login shell sees. The investigation's leads (an `ubuntu:24.04` image, copying the branch and bws-agent in with `git archive`, a script under `scripts/`) are not verified.
- Amend "Safety Defaults" and `rules/verification.md` to allow real installer runs inside that container only.
- Write the requirement from owner decision "Installer watch" into this repository's guidance; the watch runs in the owner's session in the background, never in a subagent (estimated at 10 to 20 minutes; not verified).
- **Records:** a decision for the watch harness and the amended safety rule.
- **Done:** a watched run of the installer at this step's own tip passes all three runs, including the check of what a new login shell sees; "Safety Defaults", `rules/verification.md` and the written requirement allow the container run and require the watch; the PR lists what stays unverified (macOS, x86_64, systemd timers, the sudo prompt, the token steps).

## Step 6. Check cases (one PR)

- Every pattern check in `scripts/check.sh` gets a case it must flag and a near miss it must pass, with a coverage test (lead, not verified: a cases table run by a `node --test` file) that fails when a check has no cases (the fantasy app's lint-case rule, carried into shell).
- **Done:** the coverage test passes, and removing any check's cases makes it fail.

## Step 7. Fantasy app alignment (three PRs in the fantasy app)

Needs steps 2 and 3 merged into emi-dev-machines `main` and installed, and step 4.1 for its third PR. Runs through the fantasy app's own integration branch and its records.

1. **Pin the slugs:** `scripts/records.ts` reads the principle slugs from a constant, with a test that it matches the six slugs. No behaviour change. **Done:** `pnpm verify` passes and the test fails when the constant changes.
2. **One source:** delete the fantasy app's constitution and the rules that duplicate the global seed and skills; keep a short block of what is the app's own (`watch`'s user is a manager, the in-app check is how `watch` is met, the pinned slug list). Remove both overrides of the global harness: the records-skill line at its `AGENTS.md:79` and the "overriding the global instruction to record only the rule" clause at its `AGENTS.md:75`, which the global rules already allow. Records supersede or amend its D0102 and D0104 (the constitution and tags now live in the global seed) and D0114 (its integration-branch process is now the global seed's "Integration branches" rule). **Done:** `pnpm verify` passes; no line in the app overrides the global harness; its `AGENTS.md` keeps only the app's own facts.
3. **Pointers:** replace `writing.md`'s generic rules with pointers to the global topic files from step 4.1. **Done:** each replaced rule is a pointer by exact name, and `pnpm verify` passes.

## Not verified during planning

Check these before relying on them; report what you find.

- Codex's combined instruction-size behaviour on the current version (step 1.2).
- Whether `agent-records` can route a topic root outside the repository without reading files that differ per machine in a way that breaks a project's check (step 2.3).
- The installer watch's real runtime and whether every network host it needs is reachable from the container (step 5.2).
- Whether the tracked pre-commit hook and the Stop hook together slow commits enough to matter (step 4.2).

## Later (not part of this plan's approval)

- **macOS watch:** a Tart-based harness on a Mac host.
- **One records tool:** once projects have a way to get `agent-records` at build time, the fantasy app calls it and slims `scripts/records.ts` to its own checks (owner decision "Records tool").
- **Installed-seed drift:** a way to see that a machine's installed seeds and skills are older than the repository's.

## Terms used in this plan

- **Global harness:** what this repository installs on every machine: the seeds, skills, hooks and commands.
- **Seed:** `agents/config/AGENTS.md` (installed as `~/.agents/AGENTS.md`) or `claude/config/CLAUDE.md` (installed as `~/.claude/CLAUDE.md`).
- **Guard line:** the `Guard:` header on a bug record naming the check that fails when its cause returns. Removed in step 2.1.
- **Must-flag case / near miss:** a sample a check must report, and a similar sample it must not.
- **Installer watch:** running the real installer in a throwaway container and looking at the result (step 5.2).

## Progress

The owner requested the design-first review across both projects on 2026-12-11. D0043 covers the overlap below, ahead of the broader rollout. It records the confirmation of D0029 and D0030. The owner waived step 5.2 for D0043 alone on 2026-12-11. The installer watch remains required for later changes to installed code. On 2026-12-11 the owner requested “git proceed with all” for the remaining steps, including 5.2. Keep the app’s independent constitution and records check until step 7’s dependencies are met.

| Step | State | PR |
|---|---|---|
| Plan | merged | #30 |
| 1.0 Record the owner's confirmations | All four confirmations recorded. D0043 already superseded D0029 and amended D0030. | #34, #36 |
| 1.1 Fix the drift | Local checks and live service discovery documented. | #37 |
| 5.2 Installer watch | Ubuntu installer exercised in a disposable container. | #38 |
| 1.2 Move reference material out | Service access and database test guides installed beside the shared instructions. | #39 |
| 1.3 Copies become pointers | Shared rules linked from their callers and the installer reference. | #40 |
| 1.4 Rules about classes | Generalized recurring failure modes and capped the two entry files. | #41 |
| 2.1 Cut the Guard machinery | implemented in D0043, migration notices retained | #34 |
| 2.2 Classes name their guard | implemented in D0043 | #34 |
| 2.3 Rules instead of lessons | D0043 made lessons optional. Lookups now resolve labels and route shared topics. The new checks are ready for file-by-file adoption. Implementers and reviewers apply the owner's good-faith standard to guardrails. | #42 |
| 3.1 Constitution and floor | Added the agreed constitution to the shared instructions and compared its slugs with the records tool. | #43 |
| 4.1 Global writing and checks | The installer now ships writing and check guides for agents to read on demand. Saved plan guidance now covers evidence and progress. | #44 |
| 4.2 This repository's structure | The entry point routes topics. A tracked pre-commit hook checks the working tree when enabled in a clone. | #45 |
| 4.3a Shared instructions and topics | Tagged both seeds and the installed topics. Enabled source citations and resolved the first record group. | #46 |
| 4.3b Project entry | Tagged the project entry and linked the PATH and portability records to live guidance. | #47 |
| 4.3c Project rules | Linked all bug records to current guidance and converted the four project rule files. | #48 |
| 4.3d Bootstrap skills | Converted and enabled checks for all ten bootstrap skills. The seven imported skills are unchanged. | #49 |
| 5.1 Verification is watching | D0043 established the verification rule in #34. Step 6, the PR record and both templates now ask for observations and gaps. | #50 |
| 6 Check cases | Each shell pattern runs a matching example and a near miss. Review verdicts are checked independently. Next is 7 after this integration reaches main and the full installer runs. | [PR](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Atest%2Fcheck-pattern-examples) |
| 7 Fantasy app alignment | not started | |
