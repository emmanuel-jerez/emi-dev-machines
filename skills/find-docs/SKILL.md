---
name: find-docs
description: >-
  Retrieves current documentation, API references, and code examples for any
  developer technology from the vendor's own first-party sources: the official
  docs site, the project's repository, changelogs and migration guides, and the
  installed package. Use this skill for any software engineering question or
  query about a language, library, framework, SDK, CLI, API, build tool,
  database, or cloud service -- even for well-known ones like React, Next.js,
  Prisma, Express, Tailwind, Django, or Spring Boot. Your training data may not
  reflect recent API changes or version updates.

  Always use for: API syntax questions, configuration options, version migration
  issues, "how do I" questions mentioning a library name, debugging that involves
  library-specific behavior, setup instructions, and CLI tool usage. Also use for
  conceptual, overview, and comparison questions about software ("how does X
  handle Y", "X vs Y", "how do X and Y work with Z"): look up every library the
  question names before answering.

  Also use before writing, changing, scaffolding, configuring, migrating, or
  reviewing code that uses a library, framework, SDK, or tool: look up the APIs
  and recommended patterns for the version the project uses before the first
  edit, not after a type checker or linter rejects the code. Use it hardest
  when that version may be newer than your training data.

  Use even when you think you know the answer -- do not rely on training data
  for any software answer, including API details, signatures, configuration
  options, and conceptual comparisons, as it is frequently outdated. Always
  verify against the vendor's current docs. Context7 is a last-resort fallback
  for when first-party docs cannot be found or reached. For a lasting, cited
  write-up rather than an inline answer, use the research skill.
---

# Documentation Lookup

- **Sources:** Read the documentation the vendor publishes for the version in use, straight from the source that owns it. (Principle: know)

## Source order

- **Step 1 · First-party sources:** First-party sources, through the workflow below, in whatever order fits the question. (Principle: know)
  - the vendor's official documentation site, preferring its Markdown copy or `llms.txt` / `llms-full.txt` index when it publishes one;
  - the project's own repository at the release in use: its README, `docs/` directory, changelog, release notes, migration guides, and source;
  - the installed package: its bundled README and docs, source, and `--help` output or man pages. Its type definitions can confirm an exact signature, but never count as the lookup on their own (see "Before writing code");
  - the vendor's API reference, specification, or OpenAPI schema.
- **Step 2 · Context7:** Context7, only when first-party sources cannot answer: the vendor publishes no usable docs, the docs site and repository are unreachable even outside the sandbox, or three first-party attempts do not answer the question. (Principle: know)

- **Third-party sources:** Third-party write-ups, such as blogs, tutorials, forum answers, and AI summaries, are leads to a first-party page, never sources. Training data is never a source. Say which source answered, and why first-party sources did not when Context7 had to. (Principle: know)

## Before writing code

- **Timing:** Look up before you build, not after the tools complain. (Principle: know)

- **Step 1 · Project context:** Read the project's context first. Its `AGENTS.md`, README, docs, and existing code show the patterns it already chose. Follow those, and look up anything they leave open. (Principle: know)
- **Step 2 · Version:** Pin the version. Read the manifest and lockfile for the exact version of each library the change touches, and read the docs for that version: a versioned docs URL, or the repository at that release's tag. A major version newer than your training data, or one you do not recognize, means you know nothing reliable about it; read its migration guide too. (Principle: know)
- **Step 3 · APIs in use:** List what the change uses. Before the first edit, name the APIs, configuration, conventions, and project-structure rules the change depends on, such as routing, data loading, forms, environment variables, imports, and server-only code. Look up each one; a lookup per library per session is not enough. (Principle: know)
- **Step 4 · Unexpected behavior:** Look up again when a tool surprises you. A type error, lint rule, or deprecation warning you did not expect means your model of the library is wrong. Look up the rule and the recommended pattern instead of adjusting the code until the tool passes. (Principle: know)
- **Step 5 · Local evidence:** Treat local artifacts as evidence, not as docs. Installed type definitions and their doc comments, scaffolder output, and compiler or linter messages show what compiles, not what the docs recommend, so they supplement the vendor's docs rather than replace them. (Principle: know)
- **Step 6 · Disclosure:** Say what you checked. In the final report, name the docs each part of the change relied on, and flag any part built without a lookup. (Principle: true)

## Workflow

- **Step 1 · Library identification:** Identify the library and version. Use the name the project's manifest and lockfile use, and the version they pin. With no project, use the latest stable release and say so. (Principle: know)
- **Step 2 · Official docs:** Find the official docs. Start from the package's own metadata, such as the `homepage`, `documentation`, or `repository` field in its manifest or registry entry, or the docs link in its repository README. Use web search only to locate the vendor's own domain or repository; confirm the page belongs to the vendor before relying on it. (Principle: know)
- **Step 3 · Machine-readable copies:** Prefer machine-readable copies. Check for `/llms.txt` or `/llms-full.txt` at the docs root, a `.md` version of the page, or the docs source in the repository. They are smaller and easier to read than rendered HTML. (Principle: know)
- **Step 4 · Version match:** Match the version. Use the docs for the version in use: a versioned path or version switcher on the docs site, or the repository at that release's tag. When the version crosses a major release, read the changelog and migration guide between the two. (Principle: know)
- **Step 5 · Installed package:** Read the installed package when the question is about exact signatures, defaults, or behavior: its bundled docs, source, and `--help` output, with its type definitions only to confirm what the docs say. (Principle: know)
- **Step 6 · Attempt limit:** Stop after three attempts that do not answer the question, and move to the Context7 fallback below. (Principle: less)

- **Network access:** Fetching docs needs network access. If the agent runtime sandboxes commands by default, run web fetches outside that sandbox. When a fetch fails with DNS or network errors such as ENOTFOUND, host resolution failures, or fetch failed, rerun it outside the sandbox instead of retrying inside it. (Principle: know)

- **Confidential data:** Do not include sensitive or confidential information, such as API keys, passwords, credentials, personal data, or proprietary code, in a search query or a fetched URL. (Principle: cause)

## Fallback: Context7

- **Fallback:** Use Context7 only when Source order sends you here, and say why first-party sources did not answer. Context7 is a third-party index of official docs and source; it can lag behind the vendor's latest release, so prefer a version-specific library ID and check anything surprising against the vendor's docs once they are reachable. (Principle: know)

- **CLI invocation:** Run the CLI without installing it. (Principle: know)

```bash
pnpm dlx ctx7@latest <command>
```

- **Resolve and query:** Two steps: resolve the library name to an ID, then query docs with that ID. (Principle: know)

```bash
# Step 1: Resolve library ID
pnpm dlx ctx7@latest library <name> <query>

# Step 2: Query documentation
pnpm dlx ctx7@latest docs <libraryId> <query>
```

- **Library ID:** Call `ctx7 library` first to get a valid ID, unless the user gives one in the format `/org/project` or `/org/project/version`. IDs need the `/` prefix. (Principle: know)
- **Query:** Always pass a specific query, such as `"React useEffect cleanup function with async operations"`, not `"hooks"`. The query affects ranking. (Principle: know)
- **Match selection:** Pick the match by name, description relevance, code snippet count, source reputation (High or Medium), and benchmark score. Use a version from the `Versions` list when the project pins one: `pnpm dlx ctx7@latest docs /vercel/next.js/v14.3.0-canary.87 "How to set up app router"`. (Principle: know)
- **Code examples:** `ctx7 code <libraryId> <pattern>` greps a library's source at a version when the repository itself is unreachable. (Principle: know)
- **Command limit:** Run at most three Context7 commands per question. (Principle: less)
- **Connection:** Context7 needs network access; run it outside the sandbox on DNS or network errors, as above. (Principle: know)
- **Authentication:** It works without authentication. For higher rate limits, set `CONTEXT7_API_KEY` or run `pnpm dlx ctx7@latest login`. (Principle: know)

- **Missing evidence:** If Context7 also fails, including a quota error ("Monthly quota reached" or "quota exceeded"), say that no current source could be reached and what you tried. Do not substitute training data. (Principle: true)
