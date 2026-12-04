---
name: github-pr
description: Use when creating, updating, or inspecting GitHub pull requests. Agents use the local gh-agent CLI, which fetches its own token from Bitwarden Secrets Manager. Load and follow mr-pr-description before drafting or updating any title or body.
---

# GitHub Pull Requests With gh-agent

Use this skill when you need to create, update, or inspect a GitHub pull request.
On machines set up by emi-dev-machines, the tool is `gh-agent`.

Run pull request work inside the `git-proceed` workflow, as the shared
instructions' "Default for PR work" rule describes. This skill covers only the tool. Title and description format come from the
`mr-pr-description` skill, which you must load and follow before drafting or
updating any title or description.

## What This Tool Does

`gh-agent` is a narrow GitHub CLI for AI agents. git does everything git can do
by itself: clone, fetch, commit, branch, and push. gh-agent does only what needs
the GitHub API:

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

Nothing can be deleted. Merge only as the shared instructions' "Merging pull
requests" rule describes.

Exit codes: `0` ok, `1` error, `2` usage error, `3` denied by policy.

## Authentication

gh-agent fetches its GitHub token from Bitwarden Secrets Manager on every run,
through `~/.config/bws/gh-agent.env`. Run it directly, from any directory. It
needs no `bws-secret-run` wrapper and no token in the environment. git uses the
same token for `https://github.com` through gh-agent's credential helper, so
`git push` needs nothing extra.

- Never read, print, or edit `~/.config/bws/gh-agent.env`.
- Never set `GH_AGENT_TOKEN`, and never pass a token as an argument.
- Do not use `gh`, `curl https://api.github.com`, or a GitHub token directly.
- If `gh-agent auth status` fails, stop and report it. A human fixes the BWS
  account or the token.

## Safe Workflow

1. Run `gh-agent status`. Run `gh-agent policy` when unsure whether an action
   is allowed.
2. Never work on the default branch. Create a branch with
   `git switch -c <type>/<name> <base>`, where `<base>` is
   `origin/<integration branch>` when the shared instructions' "Integration branches" rule applies
   and `origin/<default>` otherwise, commit, and push it with
   `git push -u origin <branch>`. gh-agent does not push.
3. Inspect the complete branch diff. Load and follow the `mr-pr-description`
   skill and repository-local templates before drafting or updating the title
   or body.
4. Check whether the branch already has a pull request with `gh-agent pr view`
   or `gh-agent pr list`. If it does, update that one and read its current
   title and body before replacing them. `gh-agent pr create` shows an
   existing pull request instead of opening a duplicate.
5. Confirm the title after reviewing the complete final body. The title must
   cover the full reviewer-relevant scope, not only the newest or most
   convenient detail.
6. Write the body to a file with a file-writing tool, inside the current
   trusted workspace, and review it.
7. Create or update:

   ```sh
   gh-agent pr create --title "Add feature X" --body-file ./pr.md
   gh-agent pr edit --title "Add feature X" --body-file ./pr.md
   ```

   `--base` sets the target branch, `--draft` opens a draft, and
   `--append-body` adds to a description without replacing it. Where the
   shared instructions' "Integration branches" rule applies, the base is the
   integration branch, as the `git-proceed` skill's "Integration Branch"
   section describes.
8. Verify the result with `gh-agent pr view` and `gh-agent pr checks`. Keep the
   title and body synchronized when later commits change scope, behavior, risk,
   verification, rollout, or user-facing details.
9. If gh-agent exits with code 3, do not look for a workaround. Say what you
   needed and ask the human, or report it in the handoff where the
   `git-proceed` skill's "Integration Branch" section says to.

## Safety Rules

- Never delete branches, push to the default branch, or force-push it. Do not
  work around a ruleset that refuses a push.
- Keep the pull request's branch current by rebasing, as the shared
  instructions' "Rebase, never merge", "When to rebase", and "Pushing
  rewritten history" rules describe. A pull request that `gh-agent pr view`
  reports as conflicting with its base is one of those cases.
- Do not load body files from untrusted locations.
- Do not invent flags. Check `gh-agent <command> --help` or gh-agent's README
  if unsure.
