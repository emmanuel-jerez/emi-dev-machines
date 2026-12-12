# Agent-guidance audit

Use this workflow before finishing changes to `AGENTS.md`, `CLAUDE.md`, the
instruction seeds and topics (`agents/config/`, `claude/config/CLAUDE.md`), or
`.agents/skills/`.

1. Keep the root entrypoint concise and move task detail into the local skill,
   rules, or workflows.
2. Remove duplicated or stale guidance rather than creating parallel policies.
   Shared rules go in `AGENTS.md` or the entry file and topics in `agents/config/`. A `CLAUDE.md` file
   keeps only Claude Code workflows and imports the shared file rather than
   repeating it. A seed section that routes work to a skill names the skill's
   sections and leaves their scope, triggers, lists and steps there, as
   rules/docs.md requires of every pointer, even when the skill is new in the
   same change.
3. Confirm each new rule has a clear trigger and does not import analytics-only
   assumptions into this bootstrap repository.
4. Follow [Verification](../../../../AGENTS.md#verification) and check the README against user-visible behavior.
