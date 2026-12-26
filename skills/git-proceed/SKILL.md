---
name: git-proceed
description: 'Use for pull requests as the shared "Default for PR work" rule directs, explicit git-proceed requests, and bounded commit or push work.'
---

# Git Proceed

- **Workflow scope:** Run a complete, language-agnostic repository change flow from branch/worktree setup through PR creation, review, and either a merge into the integration branch or a merge-ready handoff. (Principle: know)

## Activation

- **Selection:** Use the shared instructions' "Default for PR work" for activation. Explicit `git-proceed`, `$git-proceed`, `/git-proceed` and plain-language invocations select this workflow even if the session did not list the skill. (Principle: one-truth)

- **Explicit request:** Asking to create a PR or PRs, in any wording, is an explicit Git Proceed request, the same as naming the skill. Either one covers the work the user asked for with it, so a PR requested for one part does not cover the other parts. (Principle: know)

- **Continuing Git Proceed:** Run the full workflow for each approved part of an explicit Git Proceed request until the agreed work is complete. An intermediate merge, a go-ahead or answers to rule questions do not end the request because it covers the agreed scope across PRs. Respect any user limit or withdrawal immediately. (Principle: know)

- **Publication consent:** Treat an explicit Git Proceed request as confirmation only for pushes and PR writes needed to deliver the work it covers. Coding approval alone grants no such consent. Apply the shared instructions' "External writes" to other actions and ask before publishing if coverage is unclear. See "Request scope" in step 1 for a request made in an earlier conversation. (Principle: cause)

- **Bounded requests:** For bounded Git work, use the relevant preparation, verification, commit and push steps. Stop at the requested boundary. Do not infer permission to open a PR, launch review or take other external actions. (Principle: cause)

- **Approval:** Begin with read-only steps 1 and 2. Apply the shared instructions' "Approval before coding" before step 3 and follow [Ground Rules](#ground-rules) for isolation before editing. (Principle: cause)

- **Discovery shim:** If `git-proceed` is on `PATH` in `~/.local/bin`, it is only a discovery shim for this skill. Do not treat it as an autonomous implementation command. (Principle: know)

- **Missing task:** If the user gives no task beyond `git-proceed` or asks to continue work this conversation does not describe, infer the task from "Request scope" in step 1, the current branch name, dirty files, and recent conversation when possible, then apply the shared instructions' "Approval before coding" rule to it. If the task cannot be inferred safely, ask one concise clarification question after the repository-state inspection. Do not continue implementation in the primary clone just because the request was terse. (Principle: know)

## Ground Rules

- **Specificity:** Follow "Specificity" in the shared instructions' "Constitution". Read the repository's `AGENTS.md` for its commands and project-specific rules. (Principle: one-truth)
- **Older seed:** If a skills-only refresh left the older seed installed, report the missing constitution and use the installed instructions until the full update. (Principle: one-truth)
- **Project checks:** Keep the workflow language- and framework-agnostic; choose verification from the project itself. (Principle: know)
- **Hooks:** Do not use `git commit --no-verify`, `git commit -n`, or any equivalent that bypasses hooks. (Principle: cause)
- **User changes:** Preserve unrelated user changes. (Principle: cause)
- **Isolation:** Do all implementation work in an isolated task worktree unless the current checkout is already a suitable task worktree. (Principle: cause)
- **Primary clone:** A primary clone with a normal project path, even on a task-named branch, is not automatically a suitable task worktree. Prefer creating a sibling worktree from the primary clone unless `git worktree list` shows the current checkout is already an isolated task worktree. (Principle: know)
- **Dependencies:** After creating or entering a task worktree, make dependencies ready before any verification, hook, script, or commit step. Fresh Git worktrees do not include generated dependency directories such as `node_modules`, so inspect the project manifest and lockfile, then run the project-native frozen/safe install command when dependencies are missing or local package executables are unavailable. (Principle: cause)
- **Hosting provider:** Delegate host-specific details to the relevant skill or project guidance. Use the `github-pr` skill for GitHub PR creation. (Principle: one-truth)

## Scope Contract

- **Scope:** A PR contains the requested outcome and the work that outcome makes necessary. It is not a container for every worthwhile improvement found along the way. (Principle: less)

- **Adjacent work:** Before adding adjacent work, ask whether removing it would still leave the requested outcome complete. If yes, record it as a follow-up instead. (Principle: less)
- **Guards:** Add guards or assertions when they are needed to deliver or prove the requested behavior, not merely because the branch makes them convenient. (Principle: less)
- **Tests:** Write tests as the `tdd` skill describes: only at seams chosen up front, one red-green slice at a time. Refactoring belongs to review, not to the implementation loop. (Principle: watch)
- **Unrelated repairs:** Keep an unrelated repository or tooling repair as small and separate as practical when it outlives the requested change. (Principle: less)
- **Review scope:** Apply the same boundary to reviewer suggestions. A useful idea can be real without belonging in the current PR. (Principle: less)
- **Review lessons:** The lesson an audit or review fix records under the shared `Lessons from audits and reviews` instructions is part of that fix, not adjacent work, and so are the guardrail and record a non-obvious bug gets under the shared `Decision and bug records` instructions. (Principle: cause)

- **Plan assumptions:** When the task comes from a saved plan, treat unverified implementation details as leads. Confirm paths, APIs, names, assumptions, and external behavior against the current repository and authoritative documentation before relying on them. Correct stale plan facts instead of bending the implementation to match them. (Principle: know)

## Parallel Work

- **Suite scheduling:** The shared instructions' "Full test suites" section applies to every check and review in this workflow. (Principle: one-truth)

- **Parallel work:** Follow "Parallel work" in the shared instructions within the runner's concurrency limits. Check for shared files, caches, ports, databases and Git state. Run steps in sequence if you cannot establish their independence. (Principle: one-truth)

- **Read-only inspection:** After `git fetch` finishes, step 1 queries such as worktrees, remotes, dirty files, open PRs and remote branches may run together. (Principle: know)
- **Reading during setup:** Read code, documentation and plans while dependencies install. (Principle: less)
- **Concurrent checks:** Run verification in parallel only when no command writes what another uses. Lint and type checks without `--fix` can qualify. Serialize commands sharing caches, build output, ports or databases. (Principle: cause)
- **Concurrent reviews:** Independent reviewers of the same source tip may run together, including the `code-review` skill’s Standards and Spec reviews. (Principle: watch)
- **Worktree writes:** Serialize edits, formatting, code generation and other writes to the task worktree. (Principle: cause)
- **Git mutations:** Serialize operations that change the index, refs or a worktree, including refs shared across worktrees. (Principle: cause)
- **Publication order:** Keep steps 7 through 16 in order. Each review round waits for the preceding fixes, commit and push so it reviews the right version. (Principle: watch)
- **External writes:** Run writes to external services in sequence to avoid overlapping changes. (Principle: cause)
- **Dependent work:** Wait for each result before starting work that needs it. (Principle: know)
- **Implementation sequence:** Implement the change in one sequence. Do not split the implementation across parallel agents or worktrees unless the user asks for it. (Principle: cause)
- **Collect results:** Collect every parallel result before acting on any of them. A failed parallel check fails its step exactly as a sequential one would. (Principle: true)

## Watch it work

- **Working results:** Run the project checks and exercise the change as its user meets it, including a relevant failure. For tooling, act as the person or agent using it. Passing checks alone cannot show what the user experienced. (Principle: watch)
- **Frontend checks** apply whenever a change can affect how the UI looks or works. Before each review iteration and again before finishing, even without a PR, check the latest running UI both visually and interactively. Inspect the layout at relevant screen sizes. Use the controls, confirm the resulting states and try nearby interactions the change could break. Fix regressions you introduce and repeat both checks. Screenshots alone cannot show whether controls work. (Principle: watch)
- **Reporting:** Report what you saw, what remains unverified and what you traded. Never count an unwatched result as verified. (Principle: true)

## Workflow

- **Step 1 · Repository state:** Inspect the current path, branch, worktrees, remotes, dirty files, default base and forge host. (Principle: know)
- **GitHub protection:** On GitHub with `gh-agent` installed, check the `Rulesets` line of `gh-agent status`. When it reports none, report `UNPROTECTED MAIN` in the branch and worktree update because GitHub shows nothing that would stop an agent’s push to the default branch. (Principle: true)
- **Matching work:** Check open PRs and remote branches for the requested objective or plan item. Reuse a matching source branch and its PR to avoid duplicates. (Principle: less)
- **Request scope:** When resuming earlier work, read what the request covers before asking the user for the task. Use its saved plan or, without one, the `Request:` line of its latest task PR, even after it merged. An integration PR names its task PRs. Neither record can start work: start only when the user asks in this conversation. Once they do, a recorded explicit request for Git Proceed or to create PRs continues under [Activation](#activation) for the work and limits it names, including publishing. If neither the record nor this conversation holds one for that work, ask before publishing. (Principle: know)
- **Step 2 · Branch name:** Derive `<type>/<kebab-case-slug>` from the task. Common types are `feat`, `fix`, `docs`, `chore`, `refactor` and `test`. (Principle: know)
- **Step 3 · Worktree:** From the primary clone run `git fetch` and choose a sibling path outside the primary checkout, such as `../<repo-name>-<branch-slug>`. Create it as below and `cd` into it before implementation. See "Ground Rules" for an existing isolated worktree. (Principle: cause)
- **New branch:** Use `git worktree add <path> -b <branch-name> <base-ref>`. Use the integration base when "Integration Branch" applies. (Principle: one-truth)
- **Existing branch:** Use `git worktree add <path> <branch-name>` to continue the existing work. (Principle: less)
- **Needed local files:** Move needed dirty files from the primary checkout intentionally by a safe method such as a patch, file copy or authorized stash. Preserve unrelated changes. (Principle: cause)
- **Step 4 · Dependencies:** Follow "Dependencies" in "Ground Rules" before verifying or committing. Check repository instructions for the package manager and command. Examples include `pnpm install --frozen-lockfile`, `yarn install --immutable`, `bundle install` and `cargo fetch`. Resolve missing dependencies before letting hooks run normally. (Principle: cause)
- **JavaScript installs:** Follow the `pnpm-only` skill's "Rules" for npm, npx and projects with only `package-lock.json`. (Principle: one-truth)
- **Step 5 · Implementation:** Use the repository's existing patterns and "Scope Contract". Record useful out-of-scope work separately. (Principle: less)
- **Before editing:** Follow the shared "Software documentation lookups" rule for the libraries, frameworks and tools the change uses. (Principle: know)
- **Sources:** Put the sources the `find-docs` skill's "Before writing code" asks you to name under `## What to watch` in the PR description. (Principle: true)
- **Step 6 · Verification:** Before review, follow [Watch it work](#watch-it-work) and the repository’s verification workflow for the changed behavior. (Principle: watch)
- **Step 7 · Plan update:** For a saved execution plan update it after implementation and verification, before publication. Record verified facts, mark the delivered item complete and identify the next item without starting it in this PR. Recheck [Activation](#activation) when continuing after handoff. Keep post-merge or human-owned work explicit. Follow the `docs-maintenance` skill's "Saved plans" for the lifecycle. (Principle: true)
- **Step 8 · Final checks:** Before committing inspect the working diff and existing branch commits for scope, accidental files, secrets, generated artifacts, migrations and user-facing docs. Finish deterministic validation and record the commands actually run. (Principle: true)
- **Draft:** Draft the complete title and description from the stable diff using [PR Record](#pr-record). (Principle: true)
- **Publication scope:** Prepare the smallest coherent batch. Do not create approval-only, review-request or review-result commits. (Principle: less)
- **Step 9 · Commits:** Group related changes into atomic commits. Stage only their files, use present-tense messages and let hooks run. (Principle: know)
- **Step 10 · Publication check:** After hooks and before the first push account for every remaining change or confirm the worktree is clean. Inspect the committed diff and ensure verification still applies to the exact source tip being published. (Principle: true)
- **Step 11 · Upstream:** Push with upstream tracking using `git push -u origin HEAD`. (Principle: know)
- **Step 12 · Pull request:** Create or update the PR using "PR Record" on every forge. Follow the relevant forge skill and repository authentication guidance. On GitHub follow the `github-pr` skill's "Safe Workflow" and see "Integration Branch" for the base and closing line. (Principle: one-truth)
- **Bitwarden credentials:** When credentials come from Bitwarden Secrets Manager, read and follow the `bws-env` skill to avoid an incomplete credential command. (Principle: one-truth)
- **Step 13 · Self-links:** Finish unavoidable post-creation self-link or provenance updates in one coherent batch. Start independent review only when the source tip and description are stable. (Principle: less)
- **Step 14 · Independent review:** Look for a review loop in repository guidance such as `.agents/skills/*/workflows/mr-review-loop.md`. Follow its reviews, issue fixes, redesigns, narrowings, limits and closing staleness cleanup in full. See "Default review" when none exists. Both loops follow "Frontend checks" in [Watch it work](#watch-it-work). (Principle: watch)
- **Default review:** Without a repository loop run a fresh independent review with the `code-review` skill. Fix only issues, verify, commit, push, update the description when scope changed and review again as "Review Boundaries" describes. (Principle: watch)
- **Issue fixes:** Record each lesson under the shared "Lessons from audits and reviews" instructions plus anything the repository workflow adds. (Principle: cause)
- **Stopping review:** Stop when a review reports no issues, the workflow's limits end the loop or the runner cannot launch independent reviewers. (Principle: true)
- **Step 15 · Merge decision:** Merge or hand off only after step 14 has fully finished, including cleanup commits. Follow "Frontend checks" in [Watch it work](#watch-it-work) and run every required pre-merge check you can, such as `gh-agent pr checks`. Record failures and checks you cannot run in `Before merge:`. (Principle: true)
- **Draft PRs:** When work on a draft is complete, mark it ready with `gh-agent pr ready`. (Principle: true)
- **Merge conditions:** Merge only after required checks pass and the shared "Merging pull requests" rule allows it. Follow "Integration Branch" for an integration base. (Principle: one-truth)
- **Step 16 · Cleanup:** Once the PR exists, review has finished or reached its limit and the step 15 handoff is ready, run `git worktree remove <path>` from the primary clone. If Git refuses, leave the worktree intact and report why so no work is lost. After manual removal you may run `git worktree prune`. (Principle: cause)
- **Step 17 · Final handoff:** Follow [Merge Handoff](#merge-handoff). (Principle: true)

## Integration Branch

- **Integration policy:** Use the shared instructions' "Integration branches" for applicability and merge ownership and "Merging pull requests" for authorization and refusals. This section covers running `integration-branch`. Where it is not on `PATH`, run `node <skills folder>/git-proceed/scripts/integration-branch.mjs` from the installed skill. A repository whose guidance names its own integration process uses that instead. (Principle: one-truth)

- **Step 3:** run `integration-branch ensure`, which prints the active integration branch and its pull request, creating both when none is open, and cut the task branch from `origin/<integration branch>`. Exit code 4 means the flow does not apply here; use the default branch. Exit code 3 means gh-agent refused to move a stranded pull request: use the printed branch and report the refusal in the handoff. Exit code 6 means the integration pull request conflicts with the default branch: run `integration-branch sync` first, which rebases it. (Principle: cause)
- **Step 12:** open the pull request with `--base <integration branch>`, and put the line `Integration branch: <integration branch>` just above `Before merge:` in its description. If GitHub moves the pull request to the default branch, `ensure` uses that line to move it back. (Principle: one-truth)
- **Step 15:** decide when to merge from everything you can see, such as the pull request's checks, the local checks, the review result, how risky the change is, and the repository's conventions. (Principle: watch)
- **Integration without CI:** When CI does not run for pull requests into `integration/*`, run the full local checks and record that with `integration-branch note`. (Principle: true)
- **Integration merge:** Move pull requests stacked on this one onto the integration branch with `gh-agent pr edit <number> --base <integration branch>`, then run `integration-branch merge <number>`. (Principle: cause)
- **Combined summary:** After an integration merge run `integration-branch summary "<title>" "<short version>"`: a title and two or three sentences that cover every change merged into the integration branch so far, written as the `mr-pr-description` skill's "Who reads it" describes. (Principle: watch)
- **Conflict or old base:** Exit code 1 with a conflict, or a pull request left on an old base: rebase as Conflicts With the Base Branch describes, then merge again. (Principle: cause)
- **Integration already merged:** Exit code 5: the person merged the integration pull request first, and this change is not in it. Run `integration-branch ensure` and carry the commit the error names to the new integration branch in a new pull request through this workflow. (Principle: cause)
- **Post-merge conflict:** Exit code 6 after merging: the integration pull request conflicts with the default branch; run `integration-branch sync`. (Principle: cause)
- **Integration checks:** After merging, read the integration pull request's checks that `merge` prints. If this merge turned them red, fix it forward in a new pull request before ending, or record the failure with `integration-branch note`. (Principle: watch)
- **End state:** a task ends merged into the integration branch, or handed back with its reason on its own pull request and in an `integration-branch note`. Never leave it open without one. A task whose review loop ended with an unresolved concern is handed back, not merged. (Principle: true)
- **The integration pull request:** `integration-branch` writes its title and description, and summaries and notes reach it only through `integration-branch summary` and `integration-branch note`; never edit them by hand. (Principle: true)
- **Handoff:** follow "Merge Handoff" and link the integration pull request. (Principle: true)

## PR Record

- **Description:** Follow "PR titles and descriptions" in the shared instructions. For every draft and update, use the `mr-pr-description` skill's "Who reads it", "Target Format", "Workflow", "Title" and "Pre-publish Self-check". See [Existing PR Follow-ups](#existing-pr-follow-ups) for when to revise it. (Principle: one-truth)

- **Evidence:** Under `## How we know it works`, follow "Reporting" in [Watch it work](#watch-it-work) so readers can judge the limits of the evidence. (Principle: watch)
- **Request line:** Under `## Technical details` in every task PR, record what the user's request covers on one line, for example `Request: Git Proceed with three output options: 1) JSON, 2) CSV, 3) a date filter. This PR: part 2 of 3. Limits: no new dependencies.` Link a saved plan that holds the scope and approval; otherwise name every part, because a later agent may have only this PR. Update the line when the user changes the scope. (Principle: true)
- **Recorded request:** In that line or its linked plan, say whether the user explicitly asked for Git Proceed or to create PRs, and for which parts, because a later agent relies on it to publish. Running this workflow by default without that request does not count. (Principle: true)
- **Deferred work:** Include deferred work and judgment calls that affect the reader. (Principle: true)
- **Guidance lessons:** Name the agent guidance added or changed under the shared `Lessons from audits and reviews` instructions. (Principle: cause)
- **Scope decisions:** Explain material scope decisions and corrections to stale plan assumptions so the reader can tell why adjacent work is deliberately absent. (Principle: true)

## Review Boundaries

- **Review inputs:** Independent review uses the `code-review` skill, with the PR base branch as the fixed point, the spec found by that skill's own lookup order, and the repository's agent guidance as standards sources. The PR description is the implementer's account of the change, not the spec. A repository review workflow can add inputs and safety limits but does not replace that skill's review. (Principle: know)

- **Good faith:** Give both reviewers the `records` skill's "Assume good faith" rule. Apply it when deciding which findings to fix. (Principle: cause)
- **Actionable issues:** Treat only issues as actionable: a bug, a complete contradiction, or a failure of a requirement, including a request carried out only partly. Apart from stale documentation, handled below, record everything else, including baseline smells, as a note in the PR description rather than acting on it. (Principle: know)
- **Stale documentation:** Defer documentation that still describes pre-change behavior until review ends, then clean it up once against the final state. Stale text that breaks a check, script, or test is a bug; fix it at once. (Principle: one-truth)
- **Conflicting feedback:** A finding whose fix would undo an earlier fix, or reverse a recorded decision, is an unclear requirement: record both readings in the PR description and do not change the text again. (Principle: true)
- **Unclear requirements:** Do not stop for human input. When a finding requires a product, architecture, scope, or risk-acceptance decision, make it with the repository's conflict policy, preferring least privilege and recoverable behavior, and record the decision and why in the PR description. (Principle: true)
- **Underlying cause:** Fix the underlying bounded concern class, record its lesson in the same commit as the shared `Lessons from audits and reviews` instructions describe, verify it, commit, push, update the PR record when needed, and use a fresh reviewer for the new source tip. (Principle: cause)
- **Review loop:** Follow repository-specific iteration and convergence limits. If none exist, stop rather than repeatedly patching the same mechanism or materially growing the PR beyond its objective. (Principle: one-truth)

## Existing PR Follow-ups

- **Existing request:** Use the existing PR for the branch unless the user explicitly requests a second PR. (Principle: less)

- **Description revisions:** After pushing follow-up changes, revise the description through [PR Record](#pr-record) when commits change scope, behavior, verification, risks, screenshots, rollout, migration notes or user-facing details. Include commands run for the follow-up. (Principle: one-truth)
- **Revision report:** After pushing follow-up changes, mention in the final response whether the existing PR description was updated or why no description update was needed. (Principle: true)

### Conflicts With the Base Branch

- **Conflict handling:** When the PR cannot merge because it conflicts with its base, usually because another PR merged first, follow the shared instructions' "When to rebase" and "Pushing rewritten history" rules. Complete the following three steps. (Principle: know)

- **Step 1 · Rebase:** Rebase in a task worktree for the source branch, with `integration-branch rebase` when the base is an integration branch. If step 16 already removed it, recreate it from the primary clone with `git worktree add <path> <branch-name>`, as in step 3. (Principle: cause)
- **Step 2 · Recheck:** Rerun step 6's verification before the push. (Principle: watch)
- **Step 3 · Fresh review:** The rebase produces a new source tip, so run step 14's review on it and update the PR record when resolving conflicts changed behavior. (Principle: watch)

## Merge Handoff

- **Merge instructions:** Whenever this workflow creates or updates a PR, the final response must tell the user what a person still needs to do, and say so first when the agent merged the PR itself. Always include both labels. (Principle: true)

- **Before merge:** `Before merge:` Actions required in addition to normal review and merge, `No additional action required.`, or, when the agent merged the PR, `None: merged by the agent.` (Principle: true)
- **After merge:** `After merge:` Actions required after merge, or `No additional action required.` (Principle: true)

- **Handoff content:** Derive the handoff from the complete change and repository workflow. Check for dependent PRs, approvals, manual validation or pipeline jobs, configuration or secret changes, migrations, deployment sequencing, monitoring, cleanup, and follow-up work. Separate required actions from optional suggestions, state who owns conditional actions, and do not present automatic CI or deployment as user work. Put material merge-time or post-merge actions in the PR description too. (Principle: true)

## User Updates

- **Progress updates:** Keep the user informed at the decision points: branch/worktree choice, verification result, commit grouping, push result, PR URL, pre-merge check results, and cleanup result. The final update also reports the review rounds, redesigns, and reviews, reviewer-driven fixes, delegated follow-ups, decisions made under the conflict policy, the guidance lessons recorded, unclear requirements, any persistent concern, what the staleness cleanup changed, and the Merge Handoff. (Principle: true)
