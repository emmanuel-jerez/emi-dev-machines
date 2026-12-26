# Decision records

One file per decision: what was decided, why, and which alternatives were rejected. The rules themselves live in the agent guidance; these records hold the history behind them, so an agent does not re-propose a rejected option or undo a choice without knowing why it was made.

Read a record before proposing an alternative to anything the guidance states as decided. Do not propose an alternative a record lists as rejected unless its "Revisit when" condition has come true or the owner asks.

Never rewrite an accepted record to say something new: set its Status to "Superseded by" with a link to the new record, and write the new one. For a partial change, link the new decision with "amended by" and the old one with "amends" in the new record. Small corrections (a typo, a broken link, a PR number) can be edited in place.

## Format

Use the [in-tree records tool](../../AGENTS.md#decision-and-bug-records) with `new decision <title>` to number the record and fill in this template:

```markdown
# NNNN. Title in the imperative

- **Status:** Active | Active, amends [NNNN](NNNN-slug.md) | Active, amended by [NNNN](NNNN-slug.md): what changed | Proposed (not yet confirmed by the owner) | Superseded by [NNNN](NNNN-slug.md)
- **Date:** YYYY-MM-DD
- **Decided by:** the owner | agreed in review | the implementer, accepted by the owner | the implementer, not yet confirmed by the owner
- **Where:** PR #n; the guidance section that holds the rule
- **Area:** the files the decision governs, each in backticks, when it governs particular files

## Context

The problem or constraint that forced a choice.

## Decision

What was chosen, stated as a rule.

## Rejected alternatives

- **Alternative:** why it lost.

## Revisit when

The condition that would reopen the decision, or "No planned revisit."
```

Then run the same tool with `index`.

## Index

Generated from the records by `agent-records index`; do not edit it by hand.

| # | Decision | Status |
|---|---|---|
| [0001](0001-do-not-support-cursor.md) | Do not support Cursor | Active |
| [0002](0002-install-homebrew-with-its-official-installer.md) | Install Homebrew with its official installer, downloaded to a file | Active |
| [0003](0003-keep-the-readme-high-level-and-the-contract-in-the-reference.md) | Keep the README high level and the installer contract in docs/reference.md | Active |
| [0004](0004-leave-claude-and-uv-updates-to-their-own-commands.md) | Leave Claude Code and uv updates to their own commands, and drop destroy | Active |
| [0005](0005-keep-go-on-the-latest-stable-release.md) | Keep Go on the latest stable release | Active |
| [0006](0006-verify-go-by-googles-pinned-signing-key.md) | Verify the Go archive against Google's pinned signing key | Active |
| [0007](0007-accept-a-checksum-only-pnpm-on-macos.md) | Accept a checksum-only pnpm install on macOS | Active |
| [0008](0008-install-standalone-pnpm-from-a-pinned-release-archive.md) | Install pnpm as a standalone executable from a pinned release archive | Active |
| [0009](0009-share-agent-instructions-from-agents-and-link-codex.md) | Keep the shared agent instructions in ~/.agents and link Codex to them | Active |
| [0010](0010-allow-fnm-to-install-node-without-a-checksum.md) | Allow fnm to install Node on Ubuntu without a checksum | Superseded by [0033](0033-allow-fnm-to-install-node-without-a-checksum-on-both-platforms.md) |
| [0011](0011-install-node-with-fnm-on-ubuntu.md) | Install Node with fnm on Ubuntu instead of NodeSource | Superseded by [0032](0032-manage-node-with-fnm-on-both-platforms-on-the-newest-node-26-and-remove.md) |
| [0012](0012-reach-node-from-login-shells-through-profile.md) | Reach fnm's Node from login shells through a ~/.profile block | Active |
| [0013](0013-rebase-and-push-with-a-lease.md) | Rebase instead of merging, and push rebased branches with a lease | Active |
| [0014](0014-set-pull-rebase-only-when-unset.md) | Set pull.rebase only when the user has not chosen a value | Active |
| [0015](0015-drop-the-second-opinion-workflow.md) | Drop the second-opinion workflow from the Claude Code seed | Active |
| [0016](0016-install-codex-with-pnpm.md) | Install Codex with pnpm, the way codex-update does | Active |
| [0017](0017-accept-over-blocking-in-git-guards.md) | Accept over-blocking in the destructive git guards | Active |
| [0018](0018-keep-bypass-mode-instead-of-auto-mode.md) | Keep bypass-permissions mode instead of auto mode | Superseded by [0034](0034-use-auto-permission-mode-on-macos-and-keep-bypass-mode-on-ubuntu.md) |
| [0019](0019-keep-the-sandbox-out-of-the-settings-seed.md) | Keep Claude Code's sandbox out of the settings seed | Active |
| [0020](0020-list-secret-files-by-name-in-deny-rules.md) | List each secret file by name in the seeded Read deny rules | Active |
| [0021](0021-look-up-software-questions-through-context7.md) | Look up every software question through Context7 before answering | Superseded by [0023](0023-read-vendor-first-party-docs-first.md) |
| [0022](0022-enforce-doc-lookups-in-the-always-loaded-seed.md) | Enforce documentation lookups through the always-loaded seed | Active |
| [0023](0023-read-vendor-first-party-docs-first.md) | Read the vendor's first-party docs first and keep Context7 as a last resort | Active |
| [0024](0024-run-all-pr-work-through-git-proceed.md) | Run all pull request work through git-proceed by default | Active |
| [0025](0025-share-project-hook-scripts-between-clients.md) | Run the same project hook scripts for Claude Code and Codex | Active |
| [0026](0026-require-approval-before-unrequested-coding.md) | Require approval before starting a coding task the user did not directly request | Active |
| [0027](0027-keep-record-ids-out-of-installed-files.md) | Keep record IDs out of installed files | Active |
| [0028](0028-move-incident-stories-out-of-rules-by-deleting-only-the-narration.md) | Move incident stories out of rules by deleting only the narration | Active |
| [0029](0029-keep-a-guard-line-only-where-its-check-is-shown-to-cover-the-whole-cause.md) | Keep a Guard line only where its check is shown to cover the whole cause | Superseded by [0043](0043-guard-bug-classes-at-their-source.md) |
| [0030](0030-keep-this-repository-s-records-with-the-in-tree-tool-and-the-local-rules.md) | Keep this repository's records with the in-tree tool and the local rules as topics | Active |
| [0031](0031-ship-agent-records-as-one-installed-command-inside-the-records-skill.md) | Ship agent-records as one installed command inside the records skill | Active |
| [0032](0032-manage-node-with-fnm-on-both-platforms-on-the-newest-node-26-and-remove.md) | Manage Node with fnm on both platforms, on the newest Node 26, and remove nvm | Active |
| [0033](0033-allow-fnm-to-install-node-without-a-checksum-on-both-platforms.md) | Allow fnm to install Node without a checksum on both platforms | Active |
| [0034](0034-use-auto-permission-mode-on-macos-and-keep-bypass-mode-on-ubuntu.md) | Use auto permission mode on macOS and keep bypass mode on Ubuntu | Active |
| [0035](0035-guard-main-in-every-repository-with-an-owners-exemption.md) | Guard main in every repository, with an owner's exemption per clone | Active |
| [0036](0036-let-an-unapproved-agent-write-a-read-only-tools-script.md) | Let an unapproved agent write a read-only tool's script | Active |
| [0037](0037-take-turns-running-full-test-suites.md) | Take turns running full test suites on a machine | Proposed |
| [0038](0038-let-agents-merge-pull-requests-into-bases-gh-agent-allows.md) | Let agents merge pull requests into bases gh-agent allows | Active |
| [0039](0039-keep-agent-merges-free-of-merge-commits-and-confirmations.md) | Keep agent merges free of merge commits and confirmations | Active |
| [0040](0040-make-integration-branches-the-default-for-pull-requests.md) | Make integration branches the default for pull requests | Active |
| [0041](0041-run-integration-branches-through-one-tool-and-keep-their-state-on-github.md) | Run integration branches through one tool and keep their state on GitHub | Proposed |
| [0042](0042-write-pull-requests-for-the-person-managing-agents.md) | Write pull requests for the person managing agents | Active |
| [0043](0043-guard-bug-classes-at-their-source.md) | Guard bug classes at their source | Active |
| [0044](0044-discover-service-access-in-the-current-session.md) | Discover service access in the current session | Proposed |
| [0045](0045-watch-the-ubuntu-installer-in-a-disposable-container.md) | Watch the Ubuntu installer in a disposable container | Active |
| [0046](0046-reserve-entry-space-for-shared-instructions.md) | Reserve entry space for shared instructions | Proposed |
| [0047](0047-limit-only-the-two-global-instruction-entry-files.md) | Limit only the two global instruction entry files | Active |
| [0048](0048-resolve-rules-at-lookup-and-check-their-references.md) | Resolve rules at lookup and check their references | Active |
| [0049](0049-keep-installed-topics-out-of-project-validation.md) | Keep installed topics out of project validation | Proposed |
| [0050](0050-design-and-review-guardrails-for-ordinary-mistakes.md) | Design and review guardrails for ordinary mistakes | Active |
| [0051](0051-use-one-constitution-across-projects-and-skills.md) | Use one constitution across projects and skills | Active |
| [0052](0052-share-the-writing-and-checks-guides-across-projects.md) | Share the writing and checks guides across projects | Active |
| [0053](0053-check-commits-through-a-tracked-opt-in-git-hook.md) | Check commits through a tracked opt-in Git hook | Proposed |
| [0054](0054-route-topics-from-the-entry-and-run-checks-before-commits.md) | Route topics from the entry and run checks before commits | Active |
| [0055](0055-distinguish-program-paths-from-citations.md) | Distinguish program paths from citations | Proposed |
| [0056](0056-require-examples-where-shell-patterns-run.md) | Require examples where shell patterns run | Proposed |
| [0057](0057-exercise-both-sides-of-each-pattern-check.md) | Exercise both sides of each pattern check | Active |
| [0058](0058-respect-the-owner-s-standing-delegation.md) | Respect the owner’s standing delegation | Active |
| [0059](0059-keep-installation-consent-specific-to-what-changes.md) | Keep installation consent specific to what changes | Active |
| [0060](0060-carry-git-proceed-through-the-agreed-work.md) | Carry Git Proceed through the agreed work | Active |
| [0061](0061-use-default-output-style-for-claude-code.md) | Use default output style for Claude Code | Active |
| [0062](0062-record-what-the-request-covers-in-each-task-pull-request.md) | Record what the request covers in each task pull request | Active |
| [0063](0063-treat-asking-for-pull-requests-as-asking-for-git-proceed.md) | Treat asking for pull requests as asking for Git Proceed | Active |
| [0064](0064-use-default-verbosity-for-codex.md) | Use default verbosity for Codex | Active |
| [0065](0065-restore-codex-skill-descriptions-and-cap-skill-description-length.md) | Restore Codex skill descriptions and cap skill description length | Active |
| [0066](0066-share-one-portable-skill-frontmatter-parser-across-checks-and-watch.md) | Share one portable skill frontmatter parser across checks and watch | Active |
| [0067](0067-check-frontend-appearance-and-interactions-before-review-and-handoff.md) | Check frontend appearance and interactions before review and handoff | Active |
