# 0006. Verify the Go archive against Google's pinned signing key

- **Status:** Active
- **Date:** 2026-11-11
- **Decided by:** the implementer, accepted by the owner
- **Where:** PR #2; `.agents/skills/emi-dev-machines/rules/security-env.md` (version-pinning exceptions)
- **Area:** `scripts/install.sh`, `scripts/prerequisites.sh`

## Context

Following the latest Go (see the decision to keep Go on the latest stable release) means no version or archive checksum can be checked in, so the usual "pinned version plus checked-in checksum" integrity check for remote artifacts does not apply.

## Decision

Check in the signer instead of the content. The installer imports Google's Linux package signing key, verifies the archive's detached `.asc` signature, and accepts the archive only when the signing subkey belongs to the primary key `EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796` (`GO_SIGNING_KEY_FINGERPRINT`). It also checks that the archive holds the version go.dev announced, and trusts only a well-formed stable version string from go.dev. The pasted prerequisites script repeats the fingerprint, which the repository allows for self-contained prerequisites, so a primary-key rotation means editing both places. Subkey rotations need no change.

## Rejected alternatives

- **Trust the SHA-256 that go.dev's JSON download listing publishes:** a checksum fetched from the same site as the archive adds nothing a pinned signer does not.

## Revisit when

Google rotates the primary Linux package signing key (the installer then refuses new Go archives until the fingerprint is updated), or the owner decides to pin Go after all.
