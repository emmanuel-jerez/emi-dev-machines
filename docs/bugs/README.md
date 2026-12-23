# Bug records

One file per bug whose cause was not obvious from its symptom: what went wrong, the mechanism, how it was fixed, and the rule it produced. The rules themselves live in the agent guidance; these records keep the incident, so an agent can recognise the same trap elsewhere and does not "simplify" a fix back into the bug.

Follow [Decision And Bug Records](../../AGENTS.md#decision-and-bug-records) for the lookup. Read the rule and class guard, and the full record when they leave a question.

## Format

Use the [in-tree records tool](../../AGENTS.md#decision-and-bug-records) with `new bug <title>` to number the record and fill in this template:

```markdown
# NNNN. What went wrong, in a few words

- **Found:** YYYY-MM-DD, in PR #n (review, audit, deployment, or the owner)
- **Fixed in:** PR #n
- **Area:** the files or folders involved, each in backticks
- **Rule:** link the guidance file, then quote each rule label there in double quotes
- **Class:** optional, a link to the class heading or "none; no class fits" after checking

## Symptom

What a user or developer saw.

## Cause

The mechanism, precisely enough that someone could recognise it elsewhere.

## Fix

What changed, why it addresses the cause, and what remains to check.
```

Then run the same tool with `index`.

## Index

Generated from the records by `agent-records index`; do not edit it by hand.

| # | Bug | Fixed in |
|---|---|---|
| [0001](0001-homebrew-node-shadowed-nvm-node.md) | Homebrew's node shadowed nvm's Node on a Mac | the initial import |
| [0002](0002-go-swap-interrupt-could-lose-both-toolchains.md) | An interrupted Go swap could delete both toolchains | PR #2 |
| [0003](0003-linux-go-path-entry-shadowed-homebrew-go-on-macos.md) | A Linux Go PATH entry shadowed Homebrew's Go on macOS | PR #2 |
| [0004](0004-prerequisites-script-unpacked-go-in-place.md) | The prerequisites script unpacked Go straight into place | PR #2 |
| [0005](0005-corepack-removal-advice-would-delete-dpkg-owned-files.md) | Corepack removal advice would delete dpkg-owned files | PR #3 |
| [0006](0006-wrapper-copy-shortcut-broke-pnpm-update-on-corepack-machines.md) | Copying only the wrappers broke pnpm-update on Corepack machines | PR #3 |
| [0007](0007-branch-docs-broke-rules-that-landed-on-main.md) | Branch docs broke rules that landed on main meanwhile | PR #5 |
| [0008](0008-fnm-could-displace-nvm-node-on-macos.md) | fnm could displace nvm's Node on macOS | PR #5 |
| [0009](0009-npm-guard-failed-open-without-node-in-login-shells.md) | The npm guard failed open where login shells had no Node | PR #5 |
| [0010](0010-two-fnm-lookups-disagreed-on-a-non-executable-fnm.md) | Two fnm lookups disagreed on a non-executable fnm | PR #5 |
| [0011](0011-skills-restated-the-rebase-rule-and-drifted.md) | Skills restated the seed's rebase rule and drifted | PR #6 |
| [0012](0012-codex-vanished-when-node-changed.md) | Codex vanished when the active Node changed | PR #8 |
| [0013](0013-git-guard-missed-shell-wrapped-commands.md) | git-guard missed git commands inside shell wrappers | PR #9 |
| [0014](0014-positional-git-deny-rules-missed-forms.md) | Positional git deny rules missed -C and flag-after forms | PR #9 |
| [0015](0015-re-recorded-baseline-silenced-the-stop-gate.md) | Re-recorded check baseline silenced the Stop gate | PR #9 |
| [0016](0016-stop-hook-blocked-on-old-failures.md) | Stop hook blocked on failures that predated the session | PR #9 |
| [0017](0017-conceptual-question-skipped-find-docs.md) | Agent answered a conceptual library question from memory | PR #10 |
| [0018](0018-code-work-read-as-outside-lookup-rule.md) | Agent built against a new framework version with no docs lookup | PR #11 |
| [0019](0019-find-docs-counted-type-definitions-as-source.md) | find-docs counted type definitions as a docs source | PR #11 |
| [0020](0020-rule-paraphrases-resurfaced-each-review.md) | Paraphrases of find-docs' source order kept resurfacing in review | PR #11 |
| [0021](0021-activation-text-copied-seed-example-requests.md) | git-proceed kept copying the seed's example requests | PR #12 |
| [0022](0022-push-to-open-pr-branch-was-both-bounded-and-pr-work.md) | A push to an open PR's branch was both bounded and PR work | PR #12 |
| [0023](0023-failing-baseline-not-refreshed-at-stop.md) | A failing check baseline was never refreshed at Stop | PR #13 |
| [0024](0024-approval-rule-contradicted-existing-rules.md) | The approval rule contradicted three rules it had to live with | PR #14 |
| [0025](0025-owner-go-ahead-read-as-inferred-task.md) | The owner's "git proceed with this" would have needed approval again | PR #14 |
| [0026](0026-macos-awk-rejected-the-multi-line-rc-block.md) | macOS awk rejected the multi-line rc block | PR #19 |
| [0027](0027-pnpm-hardening-went-to-a-config-file-pnpm-on-macos-never-reads.md) | pnpm hardening went to a config file pnpm on macOS never reads | PR #20 |
| [0028](0028-git-guard-let-pushes-reach-main-by-other-spellings.md) | git-guard let pushes reach main by other spellings | PR #22 |
| [0029](0029-agent-missed-an-installed-vercel-tool.md) | Agent missed an installed Vercel tool | PR #24 |
| [0030](0030-suite-slot-waiters-exited-without-running-their-command.md) | suite-slot waiters exited without running their command | PR #25 |
| [0031](0031-a-nested-suite-slot-call-freed-the-slot-for-a-moment.md) | A nested suite-slot call freed the slot for a moment | PR #25 |
| [0032](0032-a-class-at-the-start-of-the-file-went-unread.md) | A class at the start of the file went unread | PR #34 |
| [0033](0033-a-comparison-counted-as-class-membership.md) | A comparison counted as class membership | PR #34 |
| [0034](0034-migration-notices-made-unknown-keys-valid.md) | Migration notices made unknown keys valid | PR #34 |
| [0035](0035-python-setup-could-not-find-a-freshly-installed-uv.md) | Python setup could not find a freshly installed uv | [Installer watch PR](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Atest%2Fwatch-ubuntu-install) |
| [0036](0036-large-file-lists-exceeded-the-command-output-buffer.md) | Large file lists exceeded the command output buffer | PR #15 |
| [0037](0037-path-aliases-hid-matching-records.md) | Path aliases hid matching records | PR #15 |
| [0038](0038-examples-and-titles-masked-current-rule-text.md) | Examples and titles masked current rule text | PR #42 |
| [0039](0039-partial-references-hid-older-bug-guidance.md) | Partial references hid older bug guidance | PR #42 |
| [0040](0040-equivalent-paths-split-the-guidance-index.md) | Equivalent paths split the guidance index | PR #42 |
| [0041](0041-unrelated-documents-shared-a-guidance-filename.md) | Unrelated documents shared a guidance filename | PR #42 |
| [0042](0042-installer-inputs-were-mistaken-for-guidance-citations.md) | Installer inputs were mistaken for guidance citations | Alignment step 4.3, shared instructions |
| [0043](0043-one-review-verdict-satisfied-both-checks.md) | One review verdict satisfied both checks | Alignment step 6 |
| [0044](0044-shared-precedence-changed-project-decisions-and-cleanup.md) | Shared precedence changed project decisions and cleanup | PR #52 |
| [0045](0045-a-copied-heading-let-a-duplicate-section-pass.md) | A copied heading let a duplicate section pass | PR #52 |
| [0046](0046-new-shared-guides-could-skip-installation-and-checks.md) | New shared guides could skip installation and checks | PR #53 |
| [0047](0047-an-intermediate-merge-ended-git-proceed-early.md) | An intermediate merge ended Git Proceed early | PR #57 |
| [0048](0048-negated-assertions-in-watch-install-never-failed-under-set-e.md) | Negated assertions in watch-install never failed under set -e | PR #61 |
| [0049](0049-codex-toml-line-editor-misclassified-bom-and-multiline-containers.md) | Codex TOML line editor misclassified BOM and multiline containers | PR #61 |
