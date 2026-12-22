---
name: mr-pr-description
description: Load and follow before writing or updating any GitHub pull request title or description, including before every gh-agent pr create/edit call, even when a forge skill is already loaded. Use the complete branch scope and verified evidence.
---

# PR Description

- **Scope:** Use this skill to draft or revise a GitHub pull request title and body. (Principle: know)

## Who reads it

- **Audience:** Write for a person who manages agents and is not a developer. They will not read the code, and they decide whether to merge. Every pull request answers their four questions in plain language. (Principle: know)

- What changes for me, my machines, or my users?
- Is it safe to merge?
- What do I need to decide?
- What do I need to do?

- **Local style:** Use the local audience and tone where "Target Format" delegates those choices to the repository. (Principle: know)

## Title

- **Full title:** Create or revise the PR title from the complete final description, not just the newest commit or the user's latest phrasing. The title should cover the full reader-relevant scope of the short version and supporting sections while staying concise. (Principle: true)

- **Title check:** Re-check the title after drafting or revising the description. (Principle: true)
- **Scope changes:** If the description gains, loses, or reframes scope, update the title in the same pass. (Principle: true)
- **Coverage:** Avoid narrow titles that mention only one detail when the description covers multiple meaningful behaviors. (Principle: true)
- **Brevity:** Prefer a short outcome phrase over a list of every changed file or tool. (Principle: less)
- **Outcome:** Say the outcome in everyday words, as the reader would notice it, such as "Agents now bundle their work into one pull request for you to approve" rather than "Add an integration-branch command". (Principle: true)

## Target Format

- **Format precedence:** An explicit user-requested format takes precedence. Otherwise follow repository pull request rules and templates when they define a format or audience. When neither does, use the narrative structure below. It is the same template emi-dev-machines uses for its own pull requests (`.github/pull_request_template.md` in that repository), so every PR drafted on a bootstrapped machine has the same shape. (Principle: one-truth)

- **Purpose:** The description is the change's record for everyone who will not read the code. Developers have the diff; the reader does not. These rules govern every section above `## Technical details`. (Principle: true)

- **Reader questions:** Answer the heading's question in plain, complete sentences. If an answer only makes sense after reading the diff, it is the wrong answer. (Principle: true)
- **Behavior:** Describe behavior and outcomes, never the edit itself. Do not give a file list, symbol list, commit walkthrough, or paraphrase of the diff. (Principle: true)
- **Names:** Use the product, page, workflow, or deliverable names the team uses. Leave out commit hashes, function names, file paths, and internal tool names unless the reader must act on them, and spell out any term a non-developer would not know the first time it appears. (Principle: know)

- **Required headings:** Always include `## The short version`, `## How we know it works`, and the closing `Before merge:` and `After merge:` lines. A task PR also always includes `## Technical details` for its `Request:` line, as the `git-proceed` skill's "PR Record" describes. Use the other headings only when they have something substantive to say; omit them rather than padding a small change to nine sections. Keep the headings in the order shown. (Principle: one-truth)

```markdown
## The short version

Two or three sentences: what changed, why, and the one thing to take away. A
reader who stops here should not come away misled.

## What prompted it

The problem, request, or gap that made this worth doing, described as it was
experienced rather than as it appears in the code.

## What's different now

What the system observably does differently. Say plainly when nothing is visible
yet. Cover relevant failure behavior and operating limits: who can use or see
it, what state or data it requires, and when it may run.

## Who this affects

The people, pages, workflows, jobs, and downstream consumers that encounter the
change, including anyone who did not request it but will feel it.

## Why this approach

The real alternative that was considered and why it lost. Omit this section
rather than inventing a rejected option.

## How we know it works

- [ ] What you saw when you tried the change and what remains unverified
- [ ] What the checks proved, in plain words (`command`)

Lead each line with what the check proved for the reader, then name the
command in backticks. Include meaningful manual checks. A command nobody ran
does not belong here. Explicitly identify skipped or unavailable verification.

## What to watch

Anything deliberately left undone, anything still uncertain, and anything worth
checking again after this ships.

## What was broken out

Only when part of the work moved to a separate PR: each one, what moved to
it, why, and the order they merge in.

## What needs your decision

Only the choices the reader makes, each with a recommendation and what
happens with either answer. Include judgment calls the agent made that the
reader should confirm. Not a checklist of everything the change touched.

## Technical details

<details>
<summary>For developers and agents</summary>

Facts a later agent or developer needs and the reader does not, such as the
commit that was tested or the files a follow-up will touch.

</details>

Before merge: No additional action required.

After merge: No additional action required.
```

- **Closing lines:** The `Before merge:` and `After merge:` lines list only work a person must do beyond normal review and merge, such as a dependent PR, a manual check, a configuration or secret change, a migration, or re-running an installer. When there is none, keep the line and say `No additional action required.` Write each step so a non-developer can follow it: a command to copy and paste with what it does, or "ask an agent to …". (Principle: one-truth)

- **Integration marker:** For the task PR's marker and the integration PR's separate publishing procedure, follow the `git-proceed` skill's "Integration Branch". Write each task's `## The short version` and `## What needs your decision` to stand alone because they also appear in the combined description. (Principle: one-truth)

- **Rendering:** Keep the body optimized for the rendered review page. GitHub renders it in the pull request's initial Conversation entry. Wrap commands, file names, config keys, package names, and literal values in backticks. (Principle: true)

## Workflow

- **Step 1 · Inspect changes:** Inspect the branch diff and commit context before drafting. (Principle: know)

   ```sh
   git status --short --branch
   git diff --stat origin/<base>...HEAD
   git diff --name-only origin/<base>...HEAD
   git log --oneline origin/<base>..HEAD
   ```

   `<base>` is the branch the PR targets, such as `main` or an integration
   branch.

- **Step 2 · Local template:** Read the repository's PR template and local Git guidance. Select its required headings before drafting content. (Principle: know)

- **Step 3 · Summary:** Summarize what the reader will notice, not every edited file. Check factual claims such as counts, measurements, affected branches, verification, and rollout steps against the current diff and command results. (Principle: true)

- **Step 4 · Draft title:** Draft or revise the title after the short version exists, then confirm the title covers the complete description. (Principle: true)

- **Step 5 · Checkboxes:** Use test-plan or verification checkboxes for commands actually run and for meaningful manual checks. Keep unchecked boxes (`- [ ]`) unless the user or project convention requests checked boxes. (Principle: true)

- **Step 6 · Claims:** Report passing tests only when run. Claim production safety, compatibility or security properties only when verified. (Principle: true)
- **Authorship:** Omit generated tooling and AI authorship unless project conventions require it. (Principle: one-truth)

- **Step 7 · Save description:** Save longer descriptions to a trusted file when passing them to PR tooling, such as `/tmp/pr-description.md`. Never write a draft over a repository's checked-in template, such as `.github/pull_request_template.md`. (Principle: cause)

- **Step 8 · Revisions:** When updating an existing PR, re-read its current title and description, preserve useful context, revise facts that changed, and update the title and body together when the branch scope changed. Do not replace the existing record blindly. (Principle: know)

## Pre-publish Self-check

- **Final read:** Check each item below before passing the final description file to the CLI. (Principle: watch)

- **Required sections:** `## The short version`, `## How we know it works`, `Before merge:`, and `After merge:` are present, a task PR also has `## Technical details` with its `Request:` line, and the headings follow the template order, unless a repository template or explicit user format applies. (Principle: true)
- **Verification items:** Verification items use `- [ ]` task-list checkboxes and say what each check proves, unless the user or project convention requests checked boxes. (Principle: true)
- **Plain language:** A non-developer can follow every section above `## Technical details`: no unexplained jargon, commit hashes, or code names they need not act on. (Principle: know)
- **Technical scope:** The body describes behavior, with no file-by-file or symbol changelog sections such as `## Changes`. (Principle: less)
- **Attribution:** There is no AI-authorship or client attribution footer, such as "Generated with Claude Code" or "Co-Authored-By", unless repository conventions require one. Client or harness default attribution instructions do not count as project conventions. (Principle: one-truth)
- **Title review:** The title has been re-checked against the complete final body. (Principle: true)

## Example

```markdown
## The short version

Looking up a bug in this project now shows the current instructions for avoiding it.
An agent can read the rule first and open the incident for more context.

## What prompted it

Keeping another copy of the instructions in every bug report meant older
reports could send an agent to an outdated fix.

## How we know it works

- [ ] Looking up the shared shell file showed the same current rule for two bugs about tool order. I did not try the lookup on macOS.
- [ ] All 42 project bug records linked to existing rules (`node skills/records/scripts/agent-records.mjs check`).
- [ ] In a temporary copy, removing a referenced label made the check name the broken reference.

## Technical details

<details>
<summary>For developers and agents</summary>

Request: create a PR that makes bug lookups show the current instructions. This PR: all of it. Limits: none.

</details>

Before merge: No additional action required.

After merge: From the updated project root on each machine, run `./scripts/install.sh` on Ubuntu or `./scripts/install-macos.sh` on macOS to update the records tool.
```
