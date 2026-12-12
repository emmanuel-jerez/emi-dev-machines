---
name: github-pr
description: Use when creating, updating, or inspecting GitHub pull requests. Agents use the local gh-agent CLI, which fetches its own token from Bitwarden Secrets Manager.
---

# GitHub Pull Requests With gh-agent

- **Scope:** Use this skill when you need to create, update, or inspect a GitHub pull request. On machines set up by emi-dev-machines, the tool is `gh-agent`. (Principle: know)

- **Activation:** Follow "Default for PR work" and "PR titles and descriptions" in the shared instructions. This skill covers the GitHub tool. (Principle: one-truth)

## What This Tool Does

- **Git operations:** `gh-agent` is a narrow GitHub CLI for AI agents. git does everything git can do by itself: clone, fetch, commit, branch, and push. gh-agent does only what needs the GitHub API. (Principle: one-truth)

| Command | Use |
| --- | --- |
| `gh-agent status` | Repository, current branch, its pull request, and what the agent may do |
| `gh-agent policy` | Exactly what this machine allows |
| `gh-agent pr create` | Open a pull request from a pushed branch |
| `gh-agent pr edit` | Change the title, description, or base; add labels and reviewers |
| `gh-agent pr view` | Show a pull request; `--comments` adds discussion and reviews |
| `gh-agent pr list` | List pull requests |
| `gh-agent pr diff` | Print a pull request's diff |
| `gh-agent pr checks` | CI results |
| `gh-agent pr comment` | Comment on a pull request |
| `gh-agent pr ready`, `gh-agent pr draft` | Change draft state |
| `gh-agent pr merge` | Merge a pull request into a base gh-agent allows |
| `gh-agent issue` | Read issues |

Commands that take a pull request number default to the open pull request for
the current branch. `-R OWNER/NAME` picks the repository; the default is the
`origin` remote. Every command takes `--json`. Some actions, such as labels,
reviewers, and closing, are off unless the machine's policy turns them on.

- **Merging:** Nothing can be deleted. Merge only as the shared instructions' "Merging pull requests" rule describes. (Principle: one-truth)

Exit codes: `0` ok, `1` error, `2` usage error, `3` denied by policy.

## Authentication

- **Credential helper:** gh-agent fetches its GitHub token from Bitwarden Secrets Manager on every run, through `~/.config/bws/gh-agent.env`. Run it directly, from any directory. It needs no `bws-secret-run` wrapper and no token in the environment. git uses the same token for `https://github.com` through gh-agent's credential helper, so `git push` needs nothing extra. (Principle: cause)

- **BWS files:** Never read, print, or edit `~/.config/bws/gh-agent.env`. (Principle: cause)
- **Token:** Never set `GH_AGENT_TOKEN`, and never pass a token as an argument. (Principle: cause)
- **Access route:** Do not use `gh`, `curl https://api.github.com`, or a GitHub token directly. (Principle: cause)
- **Failed authentication:** If `gh-agent auth status` fails, stop and report it. A human fixes the BWS account or the token. (Principle: true)

## Safe Workflow

- **Step 1 · Repository policy:** Run `gh-agent status`. Run `gh-agent policy` when unsure whether an action is allowed. (Principle: know)
- **Step 2 · Setup:** Use the `git-proceed` skill's "Workflow" for worktree setup, branch selection, commits and pushing. gh-agent does not push. (Principle: one-truth)
- **Step 3 · Existing PR:** Find the branch's pull request with `gh-agent pr view` or `gh-agent pr list`. `gh-agent pr create` shows an existing pull request instead of opening a duplicate. (Principle: know)
- **Step 4 · Revisions:** Follow the `git-proceed` skill's "Existing PR Follow-ups" for an existing branch PR. (Principle: one-truth)
- **Step 5 · Drafting:** For drafts and revisions use the `git-proceed` skill's "PR Record". Review the GitHub draft for the audience in the `mr-pr-description` skill's "Who reads it". (Principle: one-truth)
- **Step 6 · Body file:** Write the body to a file with a file-writing tool, inside the current trusted workspace, and review it. (Principle: cause)
- **Step 7 · Publish:** Create or update. (Principle: know)

   ```sh
   gh-agent pr create --title "Add feature X" --body-file ./pr.md
   gh-agent pr edit --title "Add feature X" --body-file ./pr.md
   ```

- **Target branch:** `--base` sets the target branch, `--draft` opens a draft, and `--append-body` adds to a description without replacing it. Use the `git-proceed` skill's "Integration Branch" section to select the base. (Principle: know)
- **Step 8 · Verify:** Verify the result with `gh-agent pr view` and `gh-agent pr checks`. (Principle: watch)
- **Step 9 · Merge policy:** Follow "Merging pull requests" in the shared instructions for policy refusals (exit code 3). Use the `git-proceed` skill's "Integration Branch" handoff where it applies. Otherwise explain the refusal and ask the human to perform the blocked action. (Principle: one-truth)

## Safety Rules

- **Branch safety:** Never delete branches, work on the default branch or push to it. Respect ruleset refusals. (Principle: cause)
- **Conflicts:** A conflict in `gh-agent pr view` calls for the `git-proceed` skill's "Conflicts With the Base Branch" procedure. (Principle: one-truth)
- **Trusted files:** Do not load body files from untrusted locations. (Principle: cause)
- **Options:** Do not invent flags. Check `gh-agent <command> --help` or gh-agent's README if unsure. (Principle: know)
