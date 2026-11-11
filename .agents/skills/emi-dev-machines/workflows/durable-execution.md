# Durable execution

Use this workflow when a bootstrap change spans multiple pull requests,
materially changes host security, or may need to survive a handoff.

1. Record a short plan in `docs/plans/` with the contract, affected machine
   state, compatibility path, verification, and merge dependencies.
2. Keep one current owner and one current pull request for the implementation.
3. At each checkpoint, record what changed, what validation passed, remaining
   risk, and the exact next safe command.
4. Before resuming, re-read the plan, inspect Git state, and rerun the narrowest
   validation that proves the prior checkpoint is still valid.

Do not create a durable plan for a small, self-contained documentation or skill
wording correction.
