# Verification rules

- **Applies to:** `.githooks/`, `scripts/check.sh`, `tests/`, `hooks/`, `bin/`, `*.sh`, `*.mjs`

- **Repository checks:** Follow [Verification](../../../../AGENTS.md#verification) for every change. The repository has no CI. (Principle: true)
- **Pattern examples:** In `scripts/check.sh`, use `matches` for searches, `literal` for fixed text and `checked_read` for structured reads. Pair a rejection with the closest valid input. Use overlapping names as each other’s counterexamples. Read names from their source when checking a whole set so the example cannot repeat a stale list (D0057, D0056, B0043, B0045). (Principle: watch)
- **Entry files:** Keep the shared and Claude seeds within the byte budgets in `scripts/check.sh` (D0047, D0046). When shortening, compare each trigger, exception and reason with the original. Move task-specific detail to a linked topic. (Principle: less)
- **Records lookup:** Exercise the same record through lookup and check. Both must agree on the live guidance a complete Rule names and preserve older lessons when it cannot resolve. Only lookup depends on installed topics (B0038, B0039, D0048, D0049). (Principle: one-truth)
- **Installer lookup:** When several installer steps locate the same tool, give them one shared lookup and test first use in the installing shell, before a profile reload. Require a regular executable in the installer and the shell. Test a case where separate lookups would disagree, such as a non-executable file on `PATH`. Exercise a relative path from either source before assuming it is absolute (B0010, B0035). (Principle: cause)
- **Installer fixtures:** Use temporary-home fixtures alongside [Installer watch](#installer-watch). (Principle: watch)
- **Shell syntax:** Check shell scripts with `bash -n`, subject to "Shell parsers" for Zsh files. (Principle: know)
- **Installer changes:** Exercise safe validation, backups and idempotence. Merge managed Codex and Claude settings without losing user keys. Preserve existing Codex hooks when adding a missing Git guard. (Principle: watch)
- **Instruction fixtures:** Check backup and refresh of differing shared and Claude instructions, backup of a regular `~/.codex/AGENTS.md` before linking to `~/.agents/AGENTS.md`, and preservation of dangling links at both paths and `~/.claude/CLAUDE.md` so migration keeps user data. (Principle: watch)
- **Node tests:** Use the built-in runner without third-party dependencies. `./scripts/check.sh` runs all the following checks. (Principle: less)
- **Agent hook tests:** For agent hooks including `hooks/project/`, run `node --test hooks/*.test.mjs hooks/project/*.test.mjs`. (Principle: watch)
- **Records tests:** For the records tool, run `node --test tests/agent-records.test.mjs`. (Principle: watch)
- **Integration tests:** For `integration-branch`, run `node --test tests/integration-branch.test.mjs`. (Principle: watch)
- **Command guards:** Run supported command forms on throwaway data. Require refusal of every form that had the guarded effect, with a floor on how many did. Extend recognition with additional readings that preserve earlier refusals and compare old and new on random commands (B0028). (Principle: watch)
- **Exemptions:** Allow only the listed words, options and separators. Prove no command allowed only by an exemption has effects beyond its scope (D0035). (Principle: cause)
- **Enabled guards:** Check the exact configuration that runs a guard before reporting it enabled. A mention alone proves nothing (D0035). (Principle: true)
- **Command output:** Size output handling for the largest expected input and test beyond the default limit. Stream unbounded output. A Node tool that reads a command's output with `execFileSync` or `spawnSync` sets `maxBuffer` well above Node's 1 MiB default so normal growth cannot abort the command (B0036). (Principle: cause)
- **Shared parser:** Validate through the actual interpreter on real data. Use one parser, representation and input source for every reader. Fail on unread parts so lookup and checks agree, including every Area pattern against the repository file list (B0032, B0033, B0034). (Principle: one-truth)
- **Parser tests:** Exercise accepted inputs such as globs or untracked files through validation and use. Include a section at the start of the file and an explicit opt-out whose explanation names the excluded item to distinguish structure from prose (B0032, B0033). (Principle: watch)
- **Diagnostic text:** Keep accepted keys separate from diagnostic text so formatting a path for a notice cannot change what the tool accepts (B0034). (Principle: one-truth)
- **Generated sections:** Rewrite only the section between markers or from its heading to the next heading at the same or a higher level. Preserve project text before and after it and test with trailing text. (Principle: cause)
- **Setup:** Leave existing files intact on setup. Test with project text after the generated section so it stays the project’s. (Principle: cause)
- **Code citations:** Distinguish a path used as program input from a pointer to a rule. Exercise both on the same file so installers can copy guidance without claiming to cite it (B0042, D0055). (Principle: know)
- **Path identity:** Resolve directory symlinks on both sides of a path comparison so aliases match. Preserve the final name because Git tracks a symlink itself. Normalize paths once at input, including selectors after their exclusion marker and links relative to the project root. Compare whole project paths so different documents can share a name. Test equivalent spellings, tracked links and distinct paths with the same final name (B0037, B0040, B0041). (Principle: one-truth)
- **File inputs:** Check that paths supplied as data name files before reading them. A directory can abort the whole check. (Principle: cause)
- **Local checks:** Keep `./scripts/check.sh` limited to non-privileged, reproducible validation. No BWS token, system mutation, or real installation belongs in it. (Principle: less)
- **Informational commands:** Under `set -e`, guard status-only commands with `|| true` so they cannot end the script. Exercise concurrent callers, empty, partial and unwritable files and closed standard error (D0037, B0030). (Principle: cause)
- **Lock lifetime:** Test a lock with many short holders and with a process that outlives its holder so the test covers contention and inherited locks (D0037, B0030). (Principle: watch)
- **Descriptor ownership:** Before opening a numbered descriptor, check who may already hold it. A parent that became this process may have left its lock there (D0037, B0031). (Principle: cause)
- **Nested lock test:** Where a command can replace its own process, test a holder running the lock command again because reopening an inherited descriptor can drop the original lock (D0037, B0031). (Principle: watch)
- **Command wrappers:** When adding a wrapper, teach and test the hook guards to follow it so they still see what runs. (Principle: cause)
- **Token matching:** Normalize quoting before matching command tokens. Exercise `bash -c`, `sh -c` and `eval` because their arguments can include quotes (B0013). (Principle: cause)
- **List order:** A tool that stops reading a list early stops on the key the list is sorted by, such as when a pull request opened, never on a related value such as a date in its branch name, which can be out of order. Read the whole list when no such key exists. (Principle: cause)
- **Branch history:** Test a tool that picks a starting point in Git history, such as where a task's own commits begin, with branches cut at every point the workflow allows, including before other work merged and after the branch it came from was deleted, not only in the simplest order. Compare through merge bases rather than ancestry, and fetch tips a clone never saw, such as GitHub's `refs/pull/<n>/head`. (Principle: watch)
- **Blocking hooks:** Exit `2` to block. Claude treats `1` as a non-blocking error and never sees the message. (Principle: cause)
- **Stop failures:** Compare repository checks against `SessionStart` and block only failures caused by this session. Stop blocking after a few attempts so an unsatisfiable request cannot loop (B0016). (Principle: cause)
- **Session baseline:** Keep the first result for each session ID through resume, compaction and `SessionEnd`. Prune by age so a restart cannot adopt the session’s own breakage (B0015). (Principle: cause)
- **Baseline age:** Refresh per-session state at `Stop` before early exits, including a failing baseline that skips the check. Test that path so an active session keeps its original result (B0023). (Principle: cause)

## Portability

- **Portable scripts:** Keep `./scripts/check.sh` and `tests/test-install.sh` passing on Ubuntu, Alpine and macOS. Keep installed and sourced code portable across GNU, busybox and BSD. Avoid GNU-only tools. Use temporary files instead of `sed -i`, keep `stat -c` inside `file_mode` and use the platform checksum tool instead of `sha256sum` on macOS. Pass multiline values to awk through `ENVIRON` because macOS awk rejects multiline `-v` values (B0026). (Principle: cause)
- **Platform verification:** Run installer tests on macOS before calling a portability change done because Linux alone misses macOS tool differences (B0026). (Principle: watch)
- **Missing tools:** Guard platform-specific checks by capability so the check prints a skip instead of failing when a tool is unavailable. (Principle: true)
- **Shell parsers:** `shell/zshrc.custom` needs `zsh -n`, not `bash -n`, and `scripts/prerequisites-macos.sh` needs both because it is pasted into the macOS default shell. (Principle: know)

## Installer watch

- **Host safety:** Never test an installer or prerequisites script on the host. See "Where" for the disposable environment (D0045). (Principle: cause)

- **When:** Before publishing a PR or update that changes installer behavior or the installed file set, watch the committed tip (D0045). This includes installers, prerequisites, shared helpers, shell files, hooks, commands, Codex rules, Claude settings, executable code shipped with skills and adding, removing or renaming an installed file. Wording alone in an existing seed or skill needs no watch. See "Waiver". (Principle: watch)
- **Where:** In the owner's session, run `./scripts/watch-install.sh` in the background as [Step 5: Validate the checkout](../../../../docs/reference.md#step-5-validate-the-checkout) describes. Never delegate it. Only that disposable container may run the real Ubuntu installer for verification. Pin the inputs and local engine for the whole run. Never pass credentials or mount host files (D0045). (Principle: watch)
- **Evidence:** Compare user and system files on reinstall. Report what ran and what remains unverified so the owner knows the limits (D0045). (Principle: true)
- **Waiver:** Only the owner can waive the installer watch for one change. Record that waiver in the PR (D0045). (Principle: true)
