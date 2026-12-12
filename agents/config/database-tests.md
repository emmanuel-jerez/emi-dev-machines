# Database tests

- **Applies to:** `tests/`, `*.test.*`, `*.spec.*`, `test_*.py`, `*_test.py`

- **When:** You write tests that use a real database, or set up or change how a project runs them. (Principle: know)
- **Use a local, throwaway database:** Run database tests against a database on this machine that the test run creates and deletes, not a shared or remote one. A local run needs no secrets or network round trips, so it can run after every change. (Principle: cause)
- **Where the database comes from:** Keep a project's existing local setup. A new setup can bring its own database, such as PGlite in process or PostgreSQL in a container, or use a PostgreSQL server installed on the machine. Use PGlite only for tests that need no concurrent connections. (Principle: know)
- **Installing PostgreSQL:** Install it on the machine only from apt on Ubuntu or Homebrew on macOS, and ask the user first. Prefer the production major version when those packages provide it. Never add a package repository or signing key to get another version; use a container at that version or report the gap. (Principle: cause)
- **Durability settings:** Only a server started for the run alone, such as a container or a server initialized in a temporary directory, may run with `fsync` off. On a server shared with other databases, create and drop a database for the run instead. (Principle: cause)
- **Run them in parallel:** Give each test or test file its own data, such as its own database, schema, or records, so the test runner can run them concurrently. Don't run tests one at a time to hide shared state. When several agents or worktrees test at the same time, give each its own database. (Principle: watch)
- **Keep the remote run as confirmation:** When behavior depends on the hosted database, such as its connection pooler, extensions, or version, keep a run against it as a pre-merge check, not as the check after every change. Use the pre-merge check the repository names; if it names none, say so in your report rather than inventing one. (Principle: watch)
- **Remote-only projects:** If a project's database tests run only against a remote database, add new tests to that setup. Move it to a local database only when the task covers test setup or test speed, and otherwise propose the move in your report. (Principle: true)
