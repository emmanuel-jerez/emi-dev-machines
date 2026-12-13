# Bug classes

The kinds of bug that have come back more than once. Each class says how to recognise it and what the fixes had in common; its records hold the incidents. Check a change against every class before opening a pull request.

A bug record joins a class with a `Class` line that links its heading here. Give each class one "Its guard:" line explaining what protects it and what still needs review. Generate the lists with the [in-tree records tool](../../AGENTS.md#decision-and-bug-records) and its `index` command. Add a class when a second bug of one kind arrives, and tag both records.

## Restated rule in a dependent file

A skill, seed, or rule file that depends on a rule defined elsewhere summarises it, copies its steps, or copies its example requests instead of naming its heading. The copy drifts when the rule changes, and reviews find one copy at a time. Reduce every mention to a pointer to the exact heading in one sweep of every file that names the rule, and rewrite a passage that keeps regrowing rather than trimming it again.

Its guard: Derive complete sets from their source, including shared headings and guides. `scripts/check.sh` checks seed pointers against skill headings. Review still has to catch paraphrases.

Records: [B0011](0011-skills-restated-the-rebase-rule-and-drifted.md), [B0020](0020-rule-paraphrases-resurfaced-each-review.md), [B0021](0021-activation-text-copied-seed-example-requests.md), [B0045](0045-a-copied-heading-let-a-duplicate-section-pass.md), [B0046](0046-new-shared-guides-could-skip-installation-and-checks.md).

## Guidance that disagrees on a boundary case

Two pieces of guidance settle the same case differently. A reader follows the first rule they see or cannot follow both. Define the boundary once and check every caller against it. Use "Specificity" in the shared constitution for overlaps.

Its guard: Review the boundary cases under the documentation rule "Rule boundaries". No check settles contradictions in meaning.

Records: [B0019](0019-find-docs-counted-type-definitions-as-source.md), [B0022](0022-push-to-open-pr-branch-was-both-bounded-and-pr-work.md), [B0024](0024-approval-rule-contradicted-existing-rules.md), [B0044](0044-shared-precedence-changed-project-decisions-and-cleanup.md), [B0047](0047-an-intermediate-merge-ended-git-proceed-early.md).

## PATH shadowing in the shared shell block

A tool resolves to the wrong copy in new shells, often on one platform only or only where the user's own rc already loads a manager, while the installer reports the right copy installed. The managed block in `shell/common.sh` runs on both platforms and after the user's rc. Set the final `PATH` order explicitly, guard a platform's directory to that platform, load a manager only when its own directory holds it, and test by staging the shadowing end state directly so every host runs the test.

Its guard: `shell/common.sh` sets the shared order. `tests/test-install.sh` stages competing tools and checks which one the shell finds.

Records: [B0001](0001-homebrew-node-shadowed-nvm-node.md), [B0003](0003-linux-go-path-entry-shadowed-homebrew-go-on-macos.md), [B0008](0008-fnm-could-displace-nvm-node-on-macos.md).

## Command guard matches only one spelling

A guard that matches command text, such as a permission rule or a `PreToolUse` hook, lets through an equivalent spelling: a global option before the subcommand (`git -C <dir>`), a flag after an argument, or the command quoted inside `bash -c`, `sh -c`, or `eval`. Loosen a pattern so the dangerous part is found wherever it sits, or add another reading of the command that can only refuse more, and accept the extra over-blocking as the safe direction. Run the spellings through the guarded program and require a refusal of each that had the effect, rather than reading the pattern or trusting a list alone.

Its guard: `hooks/git-guard.test.mjs` exercises commands against throwaway repositories. `scripts/check.sh` checks the deny rules. Text checks cannot predict every shell expansion.

Records: [B0013](0013-git-guard-missed-shell-wrapped-commands.md), [B0014](0014-positional-git-deny-rules-missed-forms.md), [B0028](0028-git-guard-let-pushes-reach-main-by-other-spellings.md).

## Installer steps disagree on tool lookup

One step accepts or installs a tool, but a later step cannot use it. A fresh shell may lack the install directory, and a matching name may be a directory or a non-executable file.

Its guard: `installed_tool` in `scripts/lib/common.sh` selects a regular executable for both installation and first use. The fixtures cover uv and fnm. Review new tool lookups for the same assumptions.

Records: [B0010](0010-two-fnm-lookups-disagreed-on-a-non-executable-fnm.md), [B0035](0035-python-setup-could-not-find-a-freshly-installed-uv.md).

## Partial reads of structured guidance

A reader accepts part of a document and silently drops live guidance or mistakes an example for a rule. Check the user-visible result alongside validation, including a valid item beside an incomplete one.

Its guard: The records tool shares its class, prose and rule readers between callers. The command tests exercise those boundaries. Only the documented Markdown forms are supported.

Records: [B0032](0032-a-class-at-the-start-of-the-file-went-unread.md), [B0033](0033-a-comparison-counted-as-class-membership.md), [B0038](0038-examples-and-titles-masked-current-rule-text.md), [B0039](0039-partial-references-hid-older-bug-guidance.md).

## Path identity lost in lookup

Paths that name one file can have different spellings. Different files can also share a final name. Check the complete project path against the same file list the caller uses.

Its guard: Topic resolution normalizes project paths, keeps the final name of tracked links and uses Git's file list for unrelated documents. CLI tests cover aliases and name collisions. The coverage depends on which files the repository exposes.

Records: [B0037](0037-path-aliases-hid-matching-records.md), [B0040](0040-equivalent-paths-split-the-guidance-index.md), [B0041](0041-unrelated-documents-shared-a-guidance-filename.md).
