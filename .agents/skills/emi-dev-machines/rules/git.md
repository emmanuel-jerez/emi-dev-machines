# Git and pull-request rules

- **Applies to:** `.githooks/`, `.github/`, `bin/git-proceed`, `bin/integration-branch`, `skills/git-proceed/`, `skills/github-pr/`, `skills/mr-pr-description/`, `hooks/git-guard.mjs`

- **Isolation:** Follow the `git-proceed` skill's "Ground Rules" for isolation and hooks. (Principle: one-truth)
- **Protected branches:** Never commit directly on `main` or push to `origin/main`, even in a clone the owner exempted from the Git guard (D0035). (Principle: cause)
- **Branch updates:** Follow the shared seed's "Rebase, never merge", "When to rebase" and "Pushing rewritten history" for updates. (Principle: one-truth)
- **Cleanup:** Preserve unrelated work and use non-destructive Git inspection before cleanup. (Principle: cause)
- **PR workflow:** Follow the shared seed’s "Default for PR work" rule (D0024). (Principle: one-truth)
- **GitHub:** Follow the `github-pr` skill's "Safe Workflow" for GitHub and the shared seed's "Integration branches" for the base (D0038, D0040). (Principle: one-truth)
- **Push retries:** In a tool that retries pushes, re-read the remote ref after rejection. Retry only when it changed. Otherwise stop with Git’s error so a branch restriction cannot look like a race. (Principle: cause)
- **Lost work:** Before reporting a change as lost or raced, confirm it is missing. Report only a real loss or race. For example, check whether its commit is reachable from what merged. (Principle: true)
- **Shared repairs:** For a tool that repairs shared state, define the repaired state. Retry repairs on every call that can see damage. Check each part before acting, skip finished work, keep going after one item fails and do the step that signals completion last so an interrupted repair remains visible. (Principle: cause)

## Pull-request descriptions

- **Draft:** Copy `.github/pull_request_template.md` to a draft outside the repository and fill it there. Follow the `git-proceed` skill's "Workflow" and "PR Record". `./scripts/check.sh` compares headings with the `mr-pr-description` skill's "Target Format". (Principle: one-truth)
- **Machine impact:** Under `## What's different now`, cover the bootstrap concerns the change touches: what a fresh machine gets, what happens on an existing machine (migration, backups, and user-owned configuration left alone), which platform is affected (Ubuntu, macOS, or shared code that affects both), and any security-relevant trade-off in privilege, BWS or credential handling, remote artifact provenance, or destructive-command scope. Say plainly when the change affects no machine state. (Principle: true)
- **Review outcome:** Under `## How we know it works` name any skipped check and record the fresh independent review outcome from `workflows/mr-review-loop.md`, including the rounds, redesigns, and reviews it took, the guidance lessons it recorded, and any persistent concern, and link any break-out pull requests under `## What was broken out`, or state that review is pending and why a reviewer runner was unavailable. (Principle: true)
- **Publishing:** Use the `github-pr` skill's "Safe Workflow" to publish edits. (Principle: one-truth)

## Merge handoff

- **Handoff:** Follow the `git-proceed` skill's "Merge Handoff" and "Integration Branch". Identify BWS changes and which machines need a full install so the owner can apply them. (Principle: true)
- **Integration:** Merge here only into the integration branch after the [review iterator](../workflows/mr-review-loop.md), its staleness cleanup and all required checks pass. Cleanup commits need no new review. (Principle: watch)
