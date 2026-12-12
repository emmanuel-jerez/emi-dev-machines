# Tools and data sources

- **Applies to:** `*.js`, `*.mjs`, `*.cjs`, `vercel.json`, `.github/workflows/`

## Connected services

- **Discover services:** Discover tools in the current session before choosing a service. Codex can defer `codex_apps` tools until you search by name. A listed connector can still need sign-in. Check access with a read-only lookup when the task needs it. (Principle: know)

| Service | What to look for |
|---|---|
| Shopify | Products, orders, customers, inventory, collections, discounts, ShopifyQL and Admin GraphQL |
| PostHog | Analytics, HogQL, insights, funnels, retention, dashboards, flags, experiments, surveys, errors, logs and sessions |
| Slack | Messages, channels, threads, users and canvases |
| Asana | Tasks, projects, portfolios, status updates and comments |
| GitHub | Repositories, pull requests, issues and Actions |
| Figma | Design context, screenshots, variables, components, Code Connect and exports |
| Google Calendar | Calendars, events and availability |
| Claude Docs and ChatGPT Space | Shared documents |
| OpenAI Sites | Deployments, versions, environment variables, domains and logs |

- **GitHub:** Use `gh-agent` as the `github-pr` skill's "What This Tool Does" section describes. (Principle: one-truth)

## Service failures

- **Use direct evidence:** Read the failed operation's own log before making changes or pushing a fix. If access is refused, report the limit and leave the allowlist intact. (Principle: watch)

### Vercel

- **Read-only access:** When installed, use `vercel-read-only` for projects, deployments, build logs, environment variable names and domains. For a failed deployment the log command is `vercel-read-only build-logs`. (Principle: know)
- **Credentials:** The token comes from Bitwarden Secrets Manager. Follow "Running a command that needs secrets" in the `bws-env` skill from bws-agent. (Principle: cause)
- **Missing command:** Report its absence, then follow "Connected services" and "Not available". (Principle: true)

## Codex local tools

- **Session tools:** Check the current tool list for shell, browser, web, image and plugin capabilities. (Principle: know)
- **JavaScript:** Run JavaScript with `node` from the shell when needed. (Principle: know)
- **Skills:** `~/.codex/skills` and `~/.claude/skills` receive the same skills from emi-dev-machines's `skills/` directory, so both agents see identical skill guidance. (Principle: one-truth)

## Not available

- **Unavailable services:** Follow the shared instructions' "Local service tools" before treating a service as out of reach. Report what is missing in this session. Ask for sign-in only when the tool reports that it needs authorization. (Principle: true)
