# 0010. Allow fnm to install Node on Ubuntu without a checksum

- **Status:** Superseded by [0033](0033-allow-fnm-to-install-node-without-a-checksum-on-both-platforms.md)
- **Date:** 2026-11-11
- **Decided by:** the owner
- **Where:** PR #5; `AGENTS.md` "Safety Defaults" and `.agents/skills/emi-dev-machines/rules/security-env.md` (version-pinning exceptions)
- **Area:** `scripts/install.sh`

## Context

Remote artifacts need an intentional source, version, and integrity check. Choosing fnm for Ubuntu's Node (see the fnm decision) means fnm downloads the latest Node LTS from nodejs.org over HTTPS without checking the archive's checksum, where apt had checked NodeSource's signature. Review flagged that the unverified download contradicted the remote-artifact rule, and the PR asked the owner to confirm the exception before merge.

## Decision

Node on Ubuntu is an owner-approved exception to version pinning and integrity checking, next to Homebrew and Go. fnm itself stays pinned by version and checksum. The gap is documented, not hidden: `AGENTS.md`, the security rules, `docs/reference.md`, and the README say that fnm's Node download is not checksummed. Do not extend the exception to other tools without the owner's request.

## Rejected alternatives

- **Keep NodeSource, whose packages apt verifies by signature:** rejected with the choice of fnm; it does not give the owner's preferred Node setup.

## Revisit when

fnm verifies the Node archives it downloads, or the owner withdraws the exception.
