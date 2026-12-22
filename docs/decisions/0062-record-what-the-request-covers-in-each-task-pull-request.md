# 0062. Record what the request covers in each task pull request

- **Status:** Active, amends [0060](0060-carry-git-proceed-through-the-agreed-work.md) and [0042](0042-write-pull-requests-for-the-person-managing-agents.md)
- **Date:** 2026-12-22
- **Decided by:** the owner, approving the proposed line and a test of a fresh agent resuming from the pull request. Review then asked whether a recorded request should carry consent to publish. The owner said what counts as asking ([0063](0063-treat-asking-for-pull-requests-as-asking-for-git-proceed.md)) and confirmed that a recorded explicit request carries that consent once they ask to continue
- **Where:** PR #60, [Git Proceed](../../skills/git-proceed/SKILL.md) "Missing task", "Publication consent", "Request scope", "Request line" and "Recorded request", described in [Maintaining Bootstrap Changes](../reference.md#maintaining-bootstrap-changes). The section is required in `skills/mr-pr-description/SKILL.md` "Required headings" and "Required sections" and in `.github/pull_request_template.md`. The lesson for similar rules is in [Documentation rules](../../.agents/skills/emi-dev-machines/rules/docs.md) "Recorded consent"
- **Area:** `skills/git-proceed/SKILL.md`, `skills/mr-pr-description/SKILL.md`, `.github/pull_request_template.md`

## Context

[0060](0060-carry-git-proceed-through-the-agreed-work.md) carries a Git Proceed request through later pull requests, but the request itself lived only in the conversation. An agent starting after a merge could not tell what remained, and [the early stop](../bugs/0047-an-intermediate-merge-ended-git-proceed-early.md) showed that Git history does not answer it.

## Decision

Each task pull request states on one `Request:` line under `## Technical details` what the owner asked for, which part it delivers and any limits. That section is therefore always present in a task pull request. An agent resuming the work reads that line, or the saved plan that already holds the scope.

The line cannot start work. The owner must ask in the current conversation. Once they do, a recorded explicit request for Git Proceed or pull requests continues as [0060](0060-carry-git-proceed-through-the-agreed-work.md) describes, including publishing. Without one, there or in the current conversation, the agent asks before publishing.

The line therefore carries consent across the handoff. An agent writes it, so a wrong line could lead to pull requests the owner did not approve. The likely mistake is recording a request because the workflow ran by default, so the rule for writing the line rules that out.

## Rejected alternatives

- **Let the line start the remaining work without the owner asking:** a pull request can outlast the owner's intention.
- **Make every new agent ask before its first publish:** a wrong line could then never publish anything, but the owner would repeat the same consent after each handoff, which is [the early stop](../bugs/0047-an-intermediate-merge-ended-git-proceed-early.md) again.
- **Put the rule in the shared entry file:** it is nearly at its size limit, and "Continuing work" there already sends resumed work to the skill.
- **Save the conversation or a session ID with the change:** transcripts stay on one machine and expire, and publishing them risks exposing secrets.

## Revisit when

Fresh agents miss the line or start work from it unasked, a wrong line leads to an unapproved pull request, or resumed work regularly needs more than one line to recover.
