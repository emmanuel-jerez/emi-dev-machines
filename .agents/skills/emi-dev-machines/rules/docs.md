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
- When guidance encodes a choice the owner made, offer only the options the
  owner allowed and keep their relative weight. Do not add a fallback the
  owner ruled out, such as a new package repository after they chose distro
  packages, and do not rank one listed option above the others. The owner's
  answer is the requirement, even where another option looks more practical.
  Before finishing a rule that decides what counts as a user's request or
  approval, test it against the owner's own words in the conversation that
  produced it, such as "git proceed with this". A rule that would block the
  owner's own phrasing is wrong as written (B0025).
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
- Keep one skill's sections consistent with each other. When a section says
  an item does not count, such as an artifact that is evidence but not a
  source, qualify that item in every other list in the skill that names it;
  an agent satisfies whichever list it reads first (B0019). The same holds across
  files. Move a rule out of the seed only if every task it governs will
  reach the destination. Local tools and consent can apply on a task that never
  opens a service guide. When a seed routes work to a skill or excludes it,
  check each boundary case against every section of that skill, such as a
  bounded push to a branch that already has an open pull request (B0022). When a
  seed rule lets an agent leave a choice to a tool's default, check every
  outcome that default can produce against the seed's other rules, such as a
  merge method that falls back to a merge commit. When a seed
  rule limits what an agent may do, also check it against the seed's rules
  that require an action, such as the start-of-task update in "Before starting
  work", and allow that action by heading where the two meet; otherwise the
  agent cannot follow both (B0024). When a seed rule must hold inside an imported
  skill, record it as an exception at each place the "imported skill wins"
  rule is stated: `AGENTS.md`, the local skill's Conflict Policy, and
  `docs/reference.md`'s Imported Engineering Skills. Do not edit the imported
  skill to make room for the rule, because those skills stay as upstream wrote
  them, and an unrecorded exception loses to the skill's own trigger. When
  guidance says which of two sources wins, such as a project's rule against
  a shared skill, check it against every other precedence rule in the same
  text and name the winner for the case where they disagree.
- Record what a platform deliberately does not do, and why, when the other
  platform automates it, including a guarantee added to only one platform,
  such as keeping a tool on `PATH` for login shells. The macOS Software Update
  and Homebrew sections are the reference examples.
- When a change makes an installed command depend on state that only a full
  installer run creates, say which existing machines need that run before any
  documented shortcut, such as copying the `~/.local/bin` wrappers, works
  (B0006). For a skills-only update, check pointers against the previous
  seed too. Keep a rule needed by the refreshed skill within reach on
  machines that still have that seed.
- When you remove a tool's skill or guidance and the tool can stay installed,
  or be installed from its own project, keep a line in the shared seed that
  names it. An agent that cannot name a tool works around it (B0029).
