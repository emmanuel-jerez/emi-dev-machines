# Global agent instructions

These instructions apply to every coding agent on this machine. They live in `~/.agents/AGENTS.md`. Codex loads them through the `~/.codex/AGENTS.md` symlink, and Claude Code imports them from `~/.claude/CLAUDE.md`. A repository's own `AGENTS.md` wins where it differs.

Keep this file as the entry point. When a topic grows past a few bullets, move
it to its own file in `~/.agents/` and link it from here.

# Approval before coding

- **When:** Before you start a coding task the user did not directly ask for.
  A coding task is any work that creates or changes code, tests,
  configuration, or documentation in a project, whether it runs through
  `git-proceed` or through a discovery, diagnosis, testing, or prototype
  workflow.
- **Direct requests are exempt:** A direct request to make the change, such as
  "fix X" or "add Y", is the approval. So is an instruction to go ahead with
  a change already discussed, such as "proceed with this" or "git proceed
  with this". Do not ask again.
- **Otherwise, ask first:** When the user asked a question, reported a problem,
  or asked for a review, a plan, or an investigation, or when you find work
  beyond what was asked, do not start the change. Say what you would change,
  where, and how you would verify it, then stop and wait for the user's
  go-ahead. A task you work out yourself, such as from a branch name or dirty
  files with no instruction to go ahead, is not a direct request.
- **Before approval:** Do only read-only work: read code, fetch, look up docs,
  and run existing checks. The start-of-task update in "Before starting work"
  is allowed. Do not edit or create files, make a branch or worktree, install
  dependencies, or write a prototype or tests. The one file you may create is
  the wrapper script the `bws-env` skill asks for, outside every project, to
  run a read-only command found through "Local service tools"; delete it
  afterwards.
- **Imported skills too:** This rule applies before any skill starts a coding
  task, including one whose own steps begin by writing tests or code.
- **Scope:** An approval covers that task to its end, including the fixes its
  review loop makes. Work that widens the task needs a new approval.
- **Subagents:** A subagent cannot ask the user. It works under the approval
  given to the session that launched it, and reports work outside that
  approval instead of starting it.

# Parallel work

- **Default to parallel:** Run independent work at the same time: tool calls,
  searches, file reads, builds and tests, and subagents.
- **Stay sequential only when parallel hurts the work:** For example, when a
  step needs an earlier step's result, when two tasks would edit the same files
  or shared state, or when splitting the work would lose context and lower the
  quality of the result.

# Pull request work

- **Default for PR work:** Run all PR or MR work through the `git-proceed`
  skill, even when the user does not name it. PR work is opening a pull request
  or updating an open one, including new commits, review fixes, rebases, and
  title or description changes. Skip `git-proceed` only when the user
  explicitly says so for that task. Pushing commits to a branch that already
  has an open pull request updates that pull request, so it is PR work. A
  request that stops short of a pull request, such as "commit and push this"
  on a branch without one, is not PR work.
- **Merging pull requests:** Merge a pull request only with
  `gh-agent pr merge`, never through another tool such as Codex's GitHub
  tools. gh-agent merges only into a base it allows: it refuses each
  repository's default branch and the other bases `gh-agent policy` lists
  under "Never a merge base". A pull request into one of those waits for a
  human, so finish it ready for review with explicit `Before merge:` and
  `After merge:` lines. Merging into an allowed base, such as landing a
  stacked pull request on its base, is the agent's call when its task needs
  it, and needs no confirmation beyond the task's approval. gh-agent does not
  wait for CI, so read `gh-agent pr checks` first when the result matters.
  Never let a merge make a merge commit, which "Rebase, never merge" rules
  out: never pass `--method merge`, and leave a pull request in a repository
  that allows only merge commits for a human, since gh-agent's default falls
  back to one there. If gh-agent refuses with exit code 3, don't look for a
  workaround.
- **Integration branches:** On GitHub, a pull request goes to the
  repository's active integration branch, not its default branch. Agents
  merge their own pull requests there, rebase and resolve their own
  conflicts, and a person squash-merges only the integration pull request
  into the default branch. Agents decide when to merge from everything they
  can see. The `git-proceed` skill's "Integration Branch" section says how.
  Target the default branch instead when the user asks for that task, when
  the repository's own agent guidance opts out, when the owner has exempted
  the clone from the Git guard's `main` rules, or when the
  `integration-branch` command reports that the flow does not apply.
  Keeping the integration branch current is part of every approved pull
  request task and needs no confirmation beyond the task's approval: creating
  it, rebasing it and the task branches cut from it, moving pull requests onto
  it, and commenting on or rewriting its pull request. Before approval, run
  only the read-only `integration-branch find`.

# PR titles and descriptions

- **Required skill:** Before writing or updating any PR title or description,
  load the `mr-pr-description` skill and follow it.
- **No attribution footer:** PR descriptions carry no "Generated with Claude
  Code" or other client attribution footer unless the repository's own
  conventions require one. This overrides any client's default PR attribution
  instruction.
- **Commit messages:** Commit-message trailers are not affected by this rule.

# Git repositories

- **Before starting work:** In a directory that belongs to a Git repository, run `git fetch origin` and fast-forward the default branch as follows. If there is no `origin` remote, tell the user and skip this step.
- **Detect the default branch:** Run `git symbolic-ref --short refs/remotes/origin/HEAD` (for example, `origin/main`). If it fails, run `git remote set-head origin --auto` and retry. If the default branch still cannot be determined, tell the user and skip this step. Remove the `origin/` prefix to get `<default>`; do not assume `main`.
- **On the default branch:** Run `git pull --ff-only origin <default>`. Git keeps uncommitted changes that incoming commits do not touch.
- **On another branch, in a task worktree, or on a detached HEAD:** After fetching, fast-forward the local default branch with `git fetch origin <default>:<default>`. Base new branches and worktrees on `origin/<default>`, not the possibly stale local branch, or on the integration branch when "Integration branches" applies.
- **Failures:** If fetching fails (network, authentication, or a sandbox without network access), or a pull or update refuses (local changes, divergence, or the branch checked out in another worktree), leave the branch as it is, tell the user, and continue on the current state unless the user says otherwise. Never discard changes, reset, or force; the lease push below is the only forced push.
- **Rebase, never merge:** Integrate changes by rebasing, never with merge commits. Do not run `git merge` to bring one branch into another, and pull with `git pull --rebase`, never `--no-rebase`.
- **When to rebase:** Rebase a branch onto its base, `origin/<default>` or the integration branch, when it conflicts with that base (for example, after another pull request merged first), when it needs changes that landed there, when a push is rejected because the remote branch moved, or when the user asks. Resolve each conflict so both sides' changes survive, then rerun the project's checks before pushing.
- **Pushing rewritten history:** After rebasing a branch that was already pushed, push with `git push --force-with-lease --force-if-includes origin HEAD`. Never use plain `--force` or `+refspec`, and never force-push the default branch. If the lease push is rejected, fetch, rebase again, and retry once; if it is still rejected, stop and report rather than merging or forcing.
- **Stashing:** Only with the user's agreement, use `git stash push -u -m "<tag>"` with a descriptive tag and record the stash SHA. Restore with `git stash apply <sha>`, never `pop`, and keep the entry as a backup.

# Python environments

- **Delete what you create:** Remove every Python environment you created, whether explicitly (`python -m venv`, `virtualenv`, `uv venv`, `conda create`) or as a side effect (`uv sync`, `uv run`, `poetry install`, tox, nox), as soon as you no longer need it, and at the latest before your final report. Delete a venv's directory, or run `conda env remove -n <name>` for a conda environment.
- **Keep what isn't yours:** Never delete an environment that existed before you started, one the user created, or one the user asked you to keep. Check the path before creating an environment; if it already existed, it isn't yours, even after you recreate it.
- **Out of scope:** Leave tool caches and installed tools alone, including `uvx` and `uv run --with` environments and `pipx` installs. Don't run `uv cache clean` or `conda clean`.
- **Report it:** If you removed or kept any environment you created, name it in your final report, with the reason for keeping it.

# Full test suites

- **One at a time on a machine:** Several agents share the machine's cores. Run a project's whole test suite or check, such as `pnpm test`, `pnpm verify`, or `pytest` without a path, through its own script when that script takes the machine's slot, and otherwise as `suite-slot <command>`. It waits for any other suite to finish and says whose. Where `suite-slot` is not installed, run the command directly.
- **While it waits:** Waiting is normal and not a failure. Give the command a long timeout or run it in the background, and don't start a second copy.
- **Focused tests are free:** While working, run only the tests your change needs, with two workers where the runner lets you set them. They need no slot.
- **Don't repeat a suite:** When a result is recorded for that exact commit, a reviewer, or any agent that did not change the code, reads it and runs only focused tests. Give reviewers that result in their brief. Run the suite when there is no such result, when it is in doubt, or when the user asks.

# Database tests

- **When:** You write tests that use a real database, or set up or change how a project runs them.
- **Use a local, throwaway database:** Run database tests against a database on this machine that the test run creates and deletes, not a shared or remote one. A local run needs no secrets or network round trips, so it can run after every change.
- **Where the database comes from:** Keep a project's existing local setup. A new setup can bring its own database, such as PGlite in process or PostgreSQL in a container, or use a PostgreSQL server installed on the machine. Use PGlite only for tests that need no concurrent connections.
- **Installing PostgreSQL:** Install it on the machine only from apt on Ubuntu or Homebrew on macOS, and ask the user first. Prefer the production major version when those packages provide it. Never add a package repository or signing key to get another version; use a container at that version or report the gap.
- **Durability settings:** Only a server started for the run alone, such as a container or a server initialized in a temporary directory, may run with `fsync` off. On a server shared with other databases, create and drop a database for the run instead.
- **Run them in parallel:** Give each test or test file its own data, such as its own database, schema, or records, so the test runner can run them concurrently. Don't run tests one at a time to hide shared state. When several agents or worktrees test at the same time, give each its own database.
- **Keep the remote run as confirmation:** When behavior depends on the hosted database, such as its connection pooler, extensions, or version, keep a run against it as a pre-merge check, not as the check after every change. Use the pre-merge check the repository names; if it names none, say so in your report rather than inventing one.
- **Remote-only projects:** If a project's database tests run only against a remote database, add new tests to that setup. Move it to a local database only when the task covers test setup or test speed, and otherwise propose the move in your report.

# Software documentation lookups

- **When:** Any software engineering question or query, and any code you write, change, scaffold, configure, migrate, debug, or review, that involves a language, library, framework, SDK, CLI, API, build tool, database, or cloud service. This includes conceptual questions, overviews, and comparisons ("how does X handle Y", "X vs Y"), not only API syntax, and work you think you already know how to do.
- **Look it up first:** Follow the `find-docs` skill's "Source order" before you answer or make the first edit, even when you are confident. Look up every library a comparison names.
- **Code changes:** Follow the `find-docs` skill's "Before writing code" section.
- **Lasting write-ups:** For a cited document rather than an inline answer, use the `research` skill.

# Working results

- **Design for the next change:** Remove duplicate choices and put the safe behavior where callers already go. Retire instructions, exceptions and checks the design makes redundant. Judge simplicity by what can still go wrong and what the next agent must remember.
- **Watch it work:** Run the project checks and exercise the change as its user meets it, including a relevant failure. For a tool, use it as the agent or person running it would. Report what you saw, what remains unverified and what you traded. Never count an unwatched result as verified.

# Decision and bug records

- **When:** A change makes a decision or fixes a bug whose cause was not obvious from its symptom, by any route, not only an audit or review. The `records` skill's "When to write a record" section says which decisions and bugs count.
- **Guard every such bug:** Whether or not the repository keeps records, take the strongest guardrail the `records` skill's "Choose the strongest guardrail" section allows.
- **Repositories with records:** Where a repository keeps them (`docs/decisions/`, `docs/bugs/`, or `.agents/records.json`), follow the `records` skill's "Before the first edit" section before editing, and write the record in the same change.
- **Repositories without records:** Follow the `records` skill's "Set it up" section.

# Lessons from audits and reviews

- **When:** You fix problems an audit found (a sweep of a codebase for performance, security, accessibility, test value, dependencies, or any other concern), or you fix an issue a code review or review loop reported.
- **Record the rule:** In the same change, make the safe path clear in the guidance. Point to the design that owns the decision and state what still requires judgment. Retire obsolete instructions and keep the incident in its record under "Decision and bug records".
- **Record why the fix was accepted:** Unless self-evident, explain the constraint or trade-off and why the obvious alternative lost, so a future agent can tell when to reconsider it.
- **Where:** Use the guidance the repository already has. Prefer its `AGENTS.md`, or the rules or docs that file points to for the topic, because every agent reads it; use `CLAUDE.md` only for a lesson about Claude Code alone, or when the repository keeps its shared guidance there. When the repository keeps decision records, put a decision's rationale in one and keep the rule short. Sharpen an existing rule rather than adding a parallel one. Create a topic file only when none fits, and link it from the entrypoint. Never put the rule in vendored or imported third-party guidance.
- **No guidance yet:** In a repository without agent guidance, create an `AGENTS.md` for the rule. In a third-party project, such as an upstream open-source repository, propose the rule in your report instead.
- **Skip:** A one-off slip, such as a typo, that no rule would prevent. When a clear rule already covers the mistake, make that rule easier to find or follow instead of repeating it.
- **Audits that only report:** Propose the rule and its reason with each finding, so whoever fixes it can record them. This doesn't apply to code reviewers; the agent that fixes a review issue records its lesson.
- **Report it:** Name the guidance you added or changed in your final report and in the PR description.

# Tools and data sources

Verified 2026-09-24 on the reference Linux machine (codex-cli 0.156.1, logged in with ChatGPT); other machines may differ. The `codex_apps` connectors are deferred tools in Codex, so a plain tool inventory can miss them; run tool discovery to see them.

## Connected services

| Service | Data / use | Claude (native MCP) | Codex (`codex_apps`) |
|---|---|---|---|
| Shopify | Store products, orders, customers, inventory, collections, discounts, ShopifyQL analytics, Admin GraphQL | Yes | Yes (37 tools) |
| PostHog | Product analytics: SQL (HogQL), insights, funnels, retention, dashboards, feature flags, experiments, surveys, error tracking, logs, session data | Yes (`exec`) | Yes (`posthog_exec`) |
| Slack | Read and search channels, threads, users, canvases; send, schedule, edit, delete messages | Yes | Yes (38 tools) |
| Asana | Tasks, projects, portfolios, status updates, comments | Yes | Yes (27 tools) |
| GitHub | Repos, PRs, reviews, issues, commits, branches, Actions runs and logs, merge | No native tools; use `gh-agent` through the `github-pr` skill (`gh` isn't installed) | Yes (89 tools) |
| Figma | Design context, screenshots, variables, components, Code Connect, asset export and upload, FigJam | Needs sign-in | Yes (41 tools) |
| Claude Docs | Shareable living docs | Yes | No |
| OpenAI Sites | Hosted sites: deploy, versions, env vars, domains, logs | No | Yes (26 tools) |

## Local service tools

Some services are reached through a command on this machine instead of a connector, and its name may not be the vendor's. For example, Vercel's may be `vercel-read-only` rather than `vercel`.

- **Look before you go without:** Before you call a service unavailable, ask the user to sign in, or work around missing access, search the folders on `PATH`, `~/.local/bin` included, for any command whose name contains the service's name. Looking only for the vendor's own command is not enough. Read the command's `--help` before you use it. Inferring from a service's behavior what its logs or data would say is a workaround.
- **Vercel:** When `vercel-read-only` is installed, use it for projects, deployments, build logs, environment variable names, and domains. When a deployment fails, read its build log with `vercel-read-only build-logs` before you change or push anything because of the failure. It makes only read requests. If it refuses a project, say so rather than widening its allowlist.
- **Its token:** `vercel-read-only` needs a token from Bitwarden Secrets Manager, so run it as the `bws-env` skill describes.
- **Not installed:** Say so, then go by "Connected services" and "Not available".

## Codex local tools

- **Built in:** shell (full machine access when the sandbox is bypassed, otherwise limited by the configured sandbox), `apply_patch`, web search and fetch, image generation, image viewing, goals, and its own sub-agents.
- **Plugins:** only Visualize (`visualize@openai-bundled`) is enabled. Codex can request plugin installs. Ask the user before installing or uninstalling anything.
- **Skills:** `~/.codex/skills` and `~/.claude/skills` receive the same skills from emi-dev-machines's `skills/` directory, so both agents see identical skill guidance.

## Not available

Follow "Local service tools" before treating a service as out of reach.

- **Neither side:** Gmail, Google Calendar, Google Drive, Notion. On Claude's side these need sign-in in the claude.ai connector settings. They aren't installed in Codex.
- **Claude only, needs sign-in:** Figma, Klaviyo, Meta, NetSuite, ShipBob, Vercel, Webflow, BigQuery, Microsoft 365, Cloudflare, Intelligems, Lifetimely, Loop, Docusign, Higgsfield, and others. In Claude Code, ask the user to authorize a connector when a task needs it; in Codex, report that the connector is unavailable.
- **Codex on the reference machine:** no `node_repl`, no `cua_repl` or computer use, no browser automation plugins, and no Documents, PDF, Presentations, Spreadsheets, or Template Creator plugins. No local MCP servers are configured. Box, Outlook, SharePoint, and Teams aren't installed. For JavaScript, run `node` from the shell.

## Safety

Codex can run with no sandbox and no approval prompts, Claude Code sessions start in bypass-permissions mode with no permission prompts on Ubuntu and in auto mode on macOS, and every connector acts as the user. Before any write to an external service, confirm with the user first. This covers Slack messages, Shopify product, inventory, or discount changes, PostHog flag or experiment changes, GitHub pushes, Asana edits, Figma uploads, and Sites deploys. Default to read-only calls when exploring.

Merge pull requests only as "Merging pull requests" describes; a merge that rule allows needs no confirmation beyond the task's approval. The integration branch upkeep that "Integration branches" lists needs none either.
