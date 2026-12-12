# Documentation rules

- **Applies to:** `*.md`

- Keep `README.md` high level: why the bootstrap exists, what it sets up, and
  the step-by-step install. Keep `docs/reference.md` aligned with the exact
  prerequisite, installer, verification, and cleanup behavior, and keep the
  README's steps consistent with it (D0003).
- Manual commands in the docs, such as migration or cleanup steps, follow the
  same rules as installer code. After rebasing onto a change to a rule,
  recheck the commands and any "the one exception" wording against it
  (B0007).
- Update the closest document in the same change as a behavior change; remove
  obsolete examples rather than leaving competing instructions.
- State the supported tools plainly. Do not describe removed Cursor behavior as
  current support (D0001).
- Keep reusable skill guidance client-neutral in `skills/` and avoid manually
  maintained client-specific copies. The imported engineering skills are the
  exception: keep them as upstream publishes them, apart from the edits the
  reference names. Document per-client behavior, such as
  Claude Code hooks or settings, in `docs/reference.md` instead of forking a skill.
- Document both supported platforms. When behavior differs between Ubuntu and
  macOS, say which platform each command and each installer bullet applies to
  rather than describing one platform as the default.
- **Owner choices:** Preserve the allowed options and their relative weight. Link approved decisions to any separate implementation proposals so their status stays clear. Never add a rejected fallback or invent a preference between equal choices.
- **Approval boundaries:** Test approval against the owner’s words and equivalent requests. Keep examples distinct from the condition. A rule must accept the instruction it came from (B0025).
- When a skill, workflow, or seed depends on a rule defined elsewhere, name
  that rule by its exact heading. Identify policy once at the start of a
  procedure and keep only local operations and recovery in its steps.
  Check the whole task across skills, from activation through revisions
  and any combined output.
  Match each citation to the decision text for that platform.
  Before cutting a copy, check that its destination covers
  every constraint and fallback, or retain the local difference. Do not restate the rule, including its commands, flags, or
  trigger list: restated copies drift apart, while a heading reference stays
  searchable and keeps one definition. In a seed, write a pointer to a
  bootstrap skill's section as `` `name` skill's "Heading" ``:
  `./scripts/check.sh` fails when that heading is missing from the skill, so
  a renamed section cannot strand the pointer. A list of example requests that the
  rule covers is a trigger list too (B0021). A bullet label in the shared seed, such
  as "Rebase, never merge", counts as a heading. A pointer to a section of a
  template another skill defines, such as a pull request description heading,
  uses that template's exact heading too, never an invented one like "notes".
  A pointer stays a pointer
  even when you write the rule and the pointer in the same change: when a
  bullet names another file's section, cut any clause that paraphrases that
  section's steps, including reporting steps, because an always-loaded seed that summarizes a skill
  becomes a second copy that drifts. When you change a rule's content, grep
  for every file that names it and for the words it defines, including
  skill descriptions and numbered steps, and reduce each one to a pointer that names the exact heading,
  in the same change; fixing paraphrases one review at a
  time leaves the rest drifting (B0020).
  The user-facing contract in
  `docs/reference.md` may describe the behavior in full; agent guidance points
  to the seed.
- When a skill tells agents to call a command this bootstrap installs from a
  project's own files, such as a hook, a check script, or CI, it also says
  what those files do where the command is not installed, and it defers to a
  repository that names its own command for the same job. Projects outlive
  the machine that set them up.
- When guidance tells an agent to act on a condition, such as a pull request
  that conflicts with its base, make the command the agent already runs at
  that step report the condition, with a distinct exit code or message. A
  trigger nothing surfaces never fires.
- **Rule labels:** Give independently triggered duties separate labels that are unique across the file, including its constitution, so a citation retrieves just the duty it names. (Principle: know)
- **Rule boundaries:** Carry exclusions through every list that names the item. A reader may follow the first list alone (B0019). Move a rule only where every task it governs reaches it, including tasks that need local tools or consent.
- **Required work:** State mandatory tasks in always-loaded guidance by the work involved, including borderline cases. Identify insufficient evidence in the relevant procedure, since wording alone can miss an entire kind of request (B0017, B0018). (Principle: know)
- **Routing:** Trace requests on both sides of each trigger through every section of the destination skill, including work that changes category because of existing state (B0022).
- **Defaults and conflicts:** Check every outcome a tool default allows. Compare restrictions with required actions and name exceptions by heading so both remain possible (B0024). Resolve overlaps between precedence rules explicitly, including amendments to the decisions behind them.
- **Rules inside skills:** When a shared rule must hold inside skills, say so in that rule. Follow "Specificity" in the shared constitution to resolve overlaps. Keep imported skills intact.
- Record what a platform deliberately does not do, and why, when the other
  platform automates it, including a guarantee added to only one platform,
  such as keeping a tool on `PATH` for login shells. The macOS Software Update
  and Homebrew sections are the reference examples.
- When a change makes an installed command depend on state that only a full
  installer run creates, say which existing machines need that run before any
  documented shortcut, such as copying the `~/.local/bin` wrappers, works
  (B0006). For a skills-only update, check pointers against the previous
  seed too. Keep new rules needed after that refresh in a skill
  it ships and point to them from the seed, so an older seed still works.
- **Retained tools:** Keep a tool's name in the shared seed when removing its skill or guidance if the tool can stay installed or come from its own project. An agent that cannot name a tool works around it (B0029). (Principle: know)
