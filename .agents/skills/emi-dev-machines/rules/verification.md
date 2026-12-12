# Verification rules

- **Applies to:** `.githooks/`, `scripts/check.sh`, `tests/`, `hooks/`, `bin/`, `*.sh`, `*.mjs`

- Follow [Verification](../../../../AGENTS.md#verification) for every change. The repository has no CI.
- **Entry files:** Keep the shared and Claude seeds within the byte budgets in `scripts/check.sh` (D0047, D0046). When shortening, compare each trigger, exception and reason with the original. Move task-specific detail to a linked topic.
- **Records lookup:** Exercise the same record through lookup and check. Both must agree on the live guidance a complete Rule names and preserve older lessons when it cannot resolve. Only lookup depends on installed topics (B0038, B0039, D0048, D0049).
- When several installer steps locate the same tool, give them one shared
  lookup and test first use in the installing shell, before a profile reload.
  Require a regular executable in the installer and the shell. Exercise a
  relative path from either source before assuming it is absolute (B0010, B0035).
- Use temporary-home fixtures alongside [Installer watch](#installer-watch).
- Shell scripts must pass `bash -n`; checks must exercise the safe installer
  validation path, preserve user keys while merging managed keys into existing
  Codex config and Claude settings fixtures, preserve existing Codex hooks while
  adding a missing Git guard,
  verify backups and idempotence, back up and refresh differing shared and
  Claude instructions fixtures, back up a regular `~/.codex/AGENTS.md` before
  replacing it with the link to `~/.agents/AGENTS.md`, and preserve dangling
  `~/.agents/AGENTS.md`, `~/.claude/CLAUDE.md`, and `~/.codex/AGENTS.md`
  symlinks.
- Agent hook changes, including this repository's own `hooks/project/`, need
  `node --test hooks/*.test.mjs hooks/project/*.test.mjs`, and changes to the
  `records` skill's tool need `node --test tests/agent-records.test.mjs`, and
  changes to the `integration-branch` tool need
  `node --test tests/integration-branch.test.mjs`; `./scripts/check.sh` runs
  them all. The tests use only the Node.js test runner,
  so they must not gain third-party dependencies.
- Test a guard that decides what a command does against the program itself:
  run each spelling for real on throwaway data, and require a refusal of every
  one that had the effect, with a floor on how many did. A list of spellings
  alone holds only those someone thought of. Extend such a guard with another
  reading that can only add refusals, never by rewriting the text an existing
  one reads, and compare old and new on random commands (B0028). Code that
  grants an exemption is the opposite case: allow a short list of words, options,
  and separators and refuse the rest, rather than list what is dangerous, and
  require that nothing allowed only by the exemption has an effect beyond it
  (D0035). Code that reports a guard as enabled matches the exact configuration
  that runs it, not a file that mentions its name.
- **Command output:** Size output handling for the largest expected input and test beyond the default limit. Stream unbounded output. A Node tool that reads a command's output with `execFileSync` or `spawnSync` sets `maxBuffer` well above Node's 1 MiB default so normal growth cannot abort the command (B0036).
- When one part of a tool validates input that another part interprets, such
  as a check that accepts a record's Area and the lookup that matches files
  against it, validate by running the interpreting function itself on real
  data, such as every Area entry against the repository's files, rather than
  restating its syntax in the validator, because a restated syntax drifts.
  Read the data both parts see from one helper, too, such as one file list.
  Parse a structured file, such as a record's header, once into one shape
  that every reader uses, and have the check fail on any part the parser
  could not read, rather than letting each reader match its own regex.
  Keep accepted keys separate from diagnostic text, so formatting a
  path for a notice cannot change what the tool accepts (B0034).
  Test an unusual accepted value, such as a glob or an untracked file, from
  validation through to use. Include an explicit opt-out whose explanation
  mentions the thing it excludes (B0033). Check that the first section is read even when
  it starts the file, so an optional introduction stays optional (B0032).
- A tool that generates part of a file rewrites only its own section, bounded
  by markers or by its heading and the next heading of the same or a higher
  level, and keeps the text before and after it, because the rest is the
  project's. A setup command leaves files that already existed
  untouched. Test both with project text after the generated section.
- **Code citations:** Distinguish a path used as program input from a pointer to a rule. Exercise both on the same file so installers can copy guidance without claiming to cite it (B0042, D0055). (Principle: know)
- **Path identity:** Resolve directory symlinks on both sides of a path comparison so aliases match. Preserve the final name because Git tracks a symlink itself. Normalize paths once at input, including selectors after their exclusion marker and links relative to the project root. Compare whole project paths so different documents can share a name. Test equivalent spellings, tracked links and distinct paths with the same final name (B0037, B0040, B0041).
- **File inputs:** Check that paths supplied as data name files before reading them. A directory can abort the whole check.
- Keep `./scripts/check.sh` limited to non-privileged, reproducible
  validation. No BWS token, system mutation, or real installation belongs in
  it.
- Under `set -e`, a command whose only job is to inform, such as reading or
  printing status, must not be able to end the script: guard it with `|| true`
  and test it with an empty, half-written, and unwritable file and with standard
  error closed. Test a lock with a crowd of short holders and with a process that
  outlives its holder, not only with a few that end in turn (D0037, B0030). Where
  a command can replace its own process, test a holder that runs the lock command
  again: opening a descriptor by number closes what a parent held on it (B0031).
- When adding a command that runs another, such as a wrapper in `bin/`, teach the
  hook guards to see through it, with a test: a guard that lists wrappers does not
  know a new one.
- A tool that stops reading a list early stops on the key the list is sorted
  by, such as when a pull request opened, never on a related value such as a
  date in its branch name, which can be out of order. Read the whole list
  when no such key exists.
- Test a tool that picks a starting point in Git history, such as where a
  task's own commits begin, with branches cut at every point the workflow
  allows, including before other work merged and after the branch it came
  from was deleted, not only in the simplest order. Compare through merge
  bases rather than ancestry, and fetch tips a clone never saw, such as
  GitHub's `refs/pull/<n>/head`.
- A hook that blocks must exit `2`; exit `1` is a non-blocking error, so the
  action goes ahead and Claude never sees the message. A `Stop` hook that runs a
  repository check must block only on failures the session caused, by comparing
  against a result recorded at `SessionStart`, and must stop blocking after a
  few attempts. Otherwise a check that was already failing, or one the user's
  request makes unsatisfiable, sends Claude back every turn (B0016).
  `SessionStart` also fires on resume and compaction with the same session id,
  and a session can be resumed after it ends, so keep the first recorded result
  for the life of the session id: never overwrite it and never delete it at
  `SessionEnd`, and prune stale state by age instead. Replacing it would record
  the session's own breakage as the baseline and silently disable the gate
  (B0015). Refresh the age of any recorded baseline at `Stop`, including a
  failing baseline that skips the check, so an active session keeps its
  original result (B0023).

## Portability

- **Portable scripts:** Keep `./scripts/check.sh` and `tests/test-install.sh` passing on Ubuntu, Alpine and macOS. Keep installed and sourced code portable across GNU, busybox and BSD. Avoid GNU-only tools. Use temporary files instead of `sed -i`, keep `stat -c` inside `file_mode` and use the platform checksum tool instead of `sha256sum` on macOS. Pass multiline values to awk through `ENVIRON` because macOS awk rejects multiline `-v` values (B0026). (Principle: cause)
- **Platform verification:** Run installer tests on macOS before calling a portability change done because Linux alone misses macOS tool differences (B0026). (Principle: watch)
- **Missing tools:** Guard platform-specific checks by capability so the check prints a skip instead of failing when a tool is unavailable. (Principle: true)
- `shell/zshrc.custom` needs `zsh -n`, not `bash -n`, and
  `scripts/prerequisites-macos.sh` needs both because it is pasted into the
  macOS default shell.

## Installer watch

Never test an installer or prerequisites script on the host.

- **When:** Before publishing a PR or update that changes installer behavior or which files are installed, watch the committed tip (D0045). This includes installers and prerequisites, shared helpers, shell files, hooks, commands, Codex rules, Claude settings, executable code shipped with skills and adding, removing or renaming an installed file. Wording alone in an existing seed or skill needs no watch.
- **Where:** In the owner's session, run `./scripts/watch-install.sh` in the background as [Step 5: Validate the checkout](../../../../docs/reference.md#step-5-validate-the-checkout) describes. Never delegate it. Only that disposable container may run the real Ubuntu installer for verification. Pin the inputs and local engine for the whole run. Never pass credentials or mount host files.
- **Evidence:** Compare user and system files on reinstall. Report what ran and what remains unverified. Only the owner can waive this watch, for one change. State the waiver in that PR.
