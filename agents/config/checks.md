# Checks and hooks

- **Applies to:** `.githooks/`, `scripts/`, `hooks/`, `tests/`, `*.test.*`, `*.spec.*`, `test_*.py`, `*_test.py`, `package.json`, `docs/bugs/`

## Choosing a check

- **Guard the class:** Follow the `records` skill's "Choose the strongest guardrail". Test any remaining behaviour a test can cover. (Principle: cause)
- **Audience:** Follow the `records` skill's "Assume good faith". Give an agent unfamiliar with the history a fast, repeatable answer that tells them how to proceed. (Principle: cause)
- **Actionable messages:** Update every diagnostic that points to a changed safe path so the suggested fix still works. (Principle: one-truth)
- **Match the implementation:** Describe what a check catches and misses by reading each condition. Limit a symptom check to the observed mistake so the message holds for every match. (Principle: true)
- **Examples:** Run each check against a case it must flag and the closest valid case of the same kind and scope. Exercise each forbidden spelling separately so matching one cannot conceal another. (Principle: watch)
- **Coverage:** Make the test fail if a check loses its cases so new checks cannot slip through untested. (Principle: watch)
- **Complete sets:** Derive a check's targets from their defining property when it must cover every member so a new or renamed member stays covered. (Principle: one-truth)
- **Accepted formats:** Handle every form templates and existing files use or reject unsupported forms with the syntax to use. Compare parsed results with the source, including minimal valid input, to catch silent omissions. (Principle: know)
- **Exceptions:** Limit an exemption to its intended file or line and give the reason. Exempting a name everywhere can hide a copy in another file. (Principle: cause)

## Running checks

- **Hook output:** Show command output only on failure, apart from a notice while waiting for a suite slot, so failures stand out. (Principle: less)
- **Working tree:** Check files on disk without stashing. Verify the committed result separately because unstaged edits can hide a failure or cause an unrelated one. (Principle: know)
- **Deleted files:** Skip entries from `git ls-files` that have been deleted from the working tree because Git still lists unstaged deletions. (Principle: know)
- **Typed paths:** Resolve paths from the directory where the caller supplied them, using `INIT_CWD` when a package script changes directories. Expand a folder, including `.`, to the files it covers. (Principle: know)
- **Missing paths:** Report a missing input path so the caller can distinguish a typo from an empty result. (Principle: true)
- **Complete output:** Wait for both the child process and every stream to finish before consuming output. Publish whole files from a temporary path only on success so readers cannot see partial results. (Principle: know)
- **Suite scheduling:** Route every new full-suite command through the project's suite runner and follow the shared instructions' "Full test suites" so concurrent work shares the machine. (Principle: less)
- **Parallel capacity:** Set the worker limit for concurrent runs and the available cores on each supported machine. Check worker counts before raising a timeout under load because waiting longer does not free a core. (Principle: cause)
