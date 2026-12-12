# 0043. One review verdict satisfied both checks

- **Found:** 2026-12-11, exercising the review patterns in alignment step 6
- **Fixed in:** Alignment step 6
- **Area:** `scripts/check.sh`, `.agents/skills/emi-dev-machines/workflows/mr-review-loop.md`
- **Rule:** [Verification rules](../../.agents/skills/emi-dev-machines/rules/verification.md) "Pattern examples"
- **Class:** none; no class fits

## Symptom

The review check passed a fixture containing only the clean verdict even though both outcomes are required.

## Cause

The two checks searched for literal substrings. The longer name `NO_ACTIONABLE_FEEDBACK` contains the entire shorter name `ACTIONABLE_FEEDBACK`. Searching for the shorter text proved nothing about the presence of the other outcome.

## Fix

Match each verdict as a whole word. Use each as the other’s near miss so either one missing fails. Both can still appear in a sentence. The check confirms the vocabulary, while review judges when the workflow uses each outcome.
