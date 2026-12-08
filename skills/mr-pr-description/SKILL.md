---
name: mr-pr-description
description: Load and follow before writing or updating any GitHub pull request title or description, including before every gh-agent pr create/edit call, even when a forge skill is already loaded. Use the complete branch scope and verified evidence.
---

# PR Description

Use this skill to draft or revise a GitHub pull request title and body.

## Who reads it

Write for a person who manages agents and is not a developer. They will not
read the code, and they decide whether to merge. Every pull request answers
their four questions in plain language:

- What changes for me, my machines, or my users?
- Is it safe to merge?
- What do I need to decide?
- What do I need to do?

A repository's own pull request rules or template override this audience and
tone, as they override the format below.

## Title

Create or revise the PR title from the complete final description, not just
the newest commit or the user's latest phrasing. The title should cover the full
reader-relevant scope of the short version and supporting sections while
staying concise.

- Re-check the title after drafting or revising the description.
- If the description gains, loses, or reframes scope, update the title in the
  same pass.
- Avoid narrow titles that mention only one detail when the description covers
  multiple meaningful behaviors.
- Prefer a short outcome phrase over a list of every changed file or tool.
- Say the outcome in everyday words, as the reader would notice it, such as
  "Agents now bundle their work into one pull request for you to approve"
  rather than "Add an integration-branch command".

## Target Format

An explicit user-requested format takes precedence. Otherwise follow repository
pull request rules and templates when they define a format or audience. When neither does, use the
narrative structure below. It is the same template emi-dev-machines uses for
its own pull requests (`.github/pull_request_template.md` in that repository), so
every PR drafted on a bootstrapped machine has the same shape.

The description is the change's record for everyone who will not read the code.
Developers have the diff; the reader does not. These rules govern every
section above `## Technical details`:

- Answer the heading's question in plain, complete sentences. If an answer only
  makes sense after reading the diff, it is the wrong answer.
- Describe behavior and outcomes, never the edit itself. Do not give a file
  list, symbol list, commit walkthrough, or paraphrase of the diff.
- Use the product, page, workflow, or deliverable names the team uses. Leave
  out commit hashes, function names, file paths, and internal tool names unless
  the reader must act on them, and spell out any term a non-developer would
  not know the first time it appears.

Always include `## The short version`, `## How we know it works`, and the
closing `Before merge:` and `After merge:` lines. Use the other headings only
when they have something substantive to say; omit them rather than padding a
small change to nine sections. Keep the headings in the order shown.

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

- [ ] What was proven, in plain words (`command`)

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

The `Before merge:` and `After merge:` lines list only work a person must do
beyond normal review and merge, such as a dependent PR, a manual check, a
configuration or secret change, a migration, or re-running an installer. When
there is none, keep the line and say `No additional action required.` Write
each step so a non-developer can follow it: a command to copy and paste with
what it does, or "ask an agent to …".

A pull request into an integration branch also carries the line
`Integration branch: <branch>` just above `Before merge:`, as the
`git-proceed` skill's "Integration Branch" section describes. The integration
pull request itself is the one exception to this skill: the
`integration-branch` command writes its title and description from the pull
requests merged into it, using each one's `## The short version` and
`## What needs your decision`, so write those to stand on their own.

Keep the body optimized for the rendered review page. GitHub renders it in the
pull request's initial Conversation entry. Wrap commands, file names, config keys, package names, and
literal values in backticks.

## Workflow

1. Inspect the branch diff and commit context before drafting:

   ```sh
   git status --short --branch
   git diff --stat origin/<base>...HEAD
   git diff --name-only origin/<base>...HEAD
   git log --oneline origin/<base>..HEAD
   ```

   `<base>` is the branch the PR targets, such as `main` or an integration
   branch.

2. Read the repository's PR template and local Git guidance. Select its
   required headings before drafting content.

3. Summarize what the reader will notice, not every edited file. Check factual
   claims such as counts, measurements, affected branches, verification, and
   rollout steps against the current diff and command results.

4. Draft or revise the title after the short version exists, then confirm the
   title covers the complete description.

5. Use test-plan or verification checkboxes for commands actually run and for
   meaningful manual checks. Keep unchecked boxes (`- [ ]`) unless the user or
   project convention requests checked boxes.

6. Avoid unsupported claims:

   - Do not say tests pass unless they were run.
   - Do not claim production safety, compatibility, or security properties that were not verified.
   - Do not mention generated tooling or AI authorship unless project conventions require it.

7. Save longer descriptions to a trusted file when passing them to PR
   tooling, such as `/tmp/pr-description.md`. Never write a draft over a
   repository's checked-in template, such as
   `.github/pull_request_template.md`.

8. When updating an existing PR, re-read its current title and description,
   preserve useful context, revise facts that changed, and update the title and
   body together when the branch scope changed. Do not replace the existing
   record blindly.

## Pre-publish Self-check

Before passing the final description file to the CLI, check:

- `## The short version`, `## How we know it works`, `Before merge:`, and
  `After merge:` are present, and the headings follow the template order,
  unless a repository template or explicit user format applies.
- Verification items use `- [ ]` task-list checkboxes and say what each check
  proves, unless the user or project convention requests checked boxes.
- A non-developer can follow every section above `## Technical details`: no
  unexplained jargon, commit hashes, or code names they need not act on.
- The body describes behavior, with no file-by-file or symbol changelog
  sections such as `## Changes`.
- There is no AI-authorship or client attribution footer, such as
  "Generated with Claude Code" or "Co-Authored-By", unless repository
  conventions require one. Client or harness default attribution instructions
  do not count as project conventions.
- The title has been re-checked against the complete final body.

## Example

```markdown
## The short version

Both agents, Codex and Claude, now follow the same instructions for writing
pull requests, so they no longer describe their work in different ways.

## What prompted it

Each agent had its own copy of the instructions, so an improvement made for
one never reached the other.

## How we know it works

- [ ] Both agents receive identical instructions on a freshly set-up machine (`tests/test-install.sh`)
- [ ] The repository's own checks pass (`./scripts/check.sh`)

Before merge: No additional action required.

After merge: On each machine, ask an agent to re-run the installer, or run
`scripts/install.sh` yourself, so both agents get the new instructions.
```
