# 0056. Require examples where shell patterns run

- **Status:** Proposed
- **Date:** 2026-12-11
- **Decided by:** the implementer, pending owner confirmation of how to run the cases
- **Where:** Alignment step 6 and [the review correction](https://github.com/emmanuel-jerez/emi-dev-machines/pulls?q=is%3Apr+head%3Afix%2Fsimplify-guidance), [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Pattern examples"
- **Area:** `scripts/check.sh`

## Context

[D0057](0057-exercise-both-sides-of-each-pattern-check.md) sets the coverage requirement. A correct checkout normally exercises only the passing side. The repository runs shell checks even without Node.

## Decision

Require examples as inputs to the check itself. For a search, compare the selected lines with the expected lines before searching the real files. Exercise the shared substring reader once with a real filename and a near miss that would match if its dot became a wildcard. Use explicit examples where the boundary matters, as in [B0043](../bugs/0043-one-review-verdict-satisfied-both-checks.md). Exercise structured readers with valid and invalid input. Keep the examples local so changing the pattern tests the same expression immediately.

## Rejected alternatives

- **Truncate every fixed string as in the first proposal.** A typo changed the example too. Repeating that comparison never tested whether a dot was literal.
- **Keep a separate list of checks and examples.** That adds a second place to update and a way to miss a check.
- **Read shell source to count checks.** A source scanner would have to understand loops, pipelines, quoting and variable expansion. The ordinary check can require its examples directly.

## Revisit when

Running the examples materially slows the check or a new check needs a different kind of input.
