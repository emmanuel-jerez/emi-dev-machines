# Tools and data sources

## Connected services

Discover tools in the current session before choosing a service. Codex can defer `codex_apps` tools until you search by name. A listed connector can still need sign-in. Check access with a read-only lookup when the task needs it.

| Service | What to look for |
|---|---|
| Shopify | Products, orders, customers, inventory, collections, discounts, ShopifyQL and Admin GraphQL |
| PostHog | Analytics, HogQL, insights, funnels, retention, dashboards, flags, experiments, surveys, errors, logs and sessions |
| Slack | Messages, channels, threads, users and canvases |
| Asana | Tasks, projects, portfolios, status updates and comments |
| GitHub | Repositories, pull requests, issues and Actions. Use `gh-agent` as the `github-pr` skill's "What This Tool Does" section describes. |
| Figma | Design context, screenshots, variables, components, Code Connect and exports |
| Google Calendar | Calendars, events and availability |
| Claude Docs and ChatGPT Space | Shared documents |
| OpenAI Sites | Deployments, versions, environment variables, domains and logs |

## Vercel

- **Vercel:** When `vercel-read-only` is installed, use it for projects, deployments, build logs, environment variable names, and domains. When a deployment fails, read its build log with `vercel-read-only build-logs` before you change or push anything because of the failure. It makes only read requests. If it refuses a project, say so rather than widening its allowlist.
- **Its token:** `vercel-read-only` needs a token from Bitwarden Secrets Manager, so follow "Running a command that needs secrets" in the `bws-env` skill from bws-agent.
- **Not installed:** Say so, then go by "Connected services" and "Not available".

## Codex local tools

- **Session tools:** Check the current tool list for shell, browser, web, image and plugin capabilities. Ask the user before installing or uninstalling anything. Run JavaScript with `node` from the shell when needed.
- **Skills:** `~/.codex/skills` and `~/.claude/skills` receive the same skills from emi-dev-machines's `skills/` directory, so both agents see identical skill guidance.

## Not available

Follow the shared instructions' "Local service tools" before treating a service as out of reach. Report what is missing in this session. Ask for sign-in only when the tool reports that it needs authorization.
