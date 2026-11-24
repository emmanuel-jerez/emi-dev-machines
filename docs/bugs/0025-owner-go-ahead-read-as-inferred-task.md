# 0025. The owner's "git proceed with this" would have needed approval again

- **Found:** 2026-11-20, in PR #14 (review)
- **Fixed in:** PR #14
- **Area:** `agents/config/AGENTS.md`
- **Rule:** `.agents/skills/emi-dev-machines/rules/docs.md`, the bullet "When guidance encodes a choice the owner made" ("Before finishing a rule that decides what counts as a user's request or approval")

## Symptom

Review 2 found that "git proceed with this", the owner's own phrasing for
going ahead with a change already discussed, would have been treated as an
inferred task, so the agent would have stopped and asked for approval the
owner had just given.

## Cause

The first wording said "a task you infer, such as from a branch name or the
conversation, is not a direct request". A go-ahead that refers back to the
conversation ("with this") takes its task from the conversation, so it fell
on the wrong side of the line, even though it is a direct instruction.

## Fix

A go-ahead on a discussed change ("proceed with this", "git proceed with
this") now counts as approval, and only a task the agent works out itself,
from a branch name or dirty files with no instruction to go ahead, needs
approval. `rules/docs.md` now requires testing any rule about what counts as
a request or approval against the owner's own words.

## How to avoid it

Before finishing a rule that decides what counts as a request or approval,
test it against the owner's own phrasing from the conversation that produced
it.
