#!/usr/bin/env bash
# Non-privileged validation. Safe to run on Ubuntu, on Alpine, and on
# macOS; it never installs anything or changes machine state.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# This is a full suite, so it takes its turn with the machine's others (D0037).
if [[ "${1:-}" != --in-slot ]]; then
  exec "$repo_root/bin/suite-slot" "$repo_root/scripts/check.sh" --in-slot
fi

fail() {
  printf 'check failed: %s\n' "$1" >&2
  exit 1
}

shell_files=(
  .githooks/pre-commit
  scripts/check.sh
  scripts/watch-install.sh
  scripts/install.sh
  scripts/install-macos.sh
  scripts/prerequisites.sh
  scripts/prerequisites-macos.sh
  scripts/lib/common.sh
  shell/common.sh
  shell/bashrc.custom
  shell/profile.custom
  tests/test-install.sh
  bin/codex-update
  bin/pnpm-update
  bin/machine-update
  bin/git-proceed
  bin/agent-records
  bin/integration-branch
  bin/suite-slot
  hooks/project/check-baseline.sh
  hooks/project/check-on-stop.sh
)

installer_files=(
  scripts/install.sh
  scripts/install-macos.sh
  scripts/lib/common.sh
)

# Everything that gets installed onto a machine or sourced by a shell has to
# stay portable across GNU, busybox, and BSD userland.
#
# Two files are exempt because they name the non-portable constructs rather
# than depending on them: check.sh, which never runs on a bootstrapped machine,
# and scripts/lib/common.sh, which implements and documents the portable
# helpers and runs `sha256sum` only on its Linux checksum branch. common.sh gets
# the positive assertions further down instead.
portable_files=(
  scripts/install.sh
  scripts/install-macos.sh
  scripts/prerequisites.sh
  scripts/prerequisites-macos.sh
  shell/common.sh
  shell/bashrc.custom
  shell/zshrc.custom
  shell/profile.custom
  tests/test-install.sh
  bin/codex-update
  bin/pnpm-update
  bin/machine-update
  bin/git-proceed
  bin/agent-records
  bin/integration-branch
  bin/suite-slot
  hooks/project/check-baseline.sh
  hooks/project/check-on-stop.sh
)

prerequisite_files=(
  scripts/prerequisites.sh
  scripts/prerequisites-macos.sh
)

required_paths=(
  "AGENTS.md"
  "CLAUDE.md"
  ".github/pull_request_template.md"
  ".agents/skills/emi-dev-machines/SKILL.md"
  ".agents/skills/emi-dev-machines/rules/git.md"
  ".agents/skills/emi-dev-machines/rules/security-env.md"
  ".agents/skills/emi-dev-machines/rules/docs.md"
  ".agents/skills/emi-dev-machines/rules/verification.md"
  ".agents/skills/emi-dev-machines/workflows/agent-guidance-audit.md"
  ".agents/skills/emi-dev-machines/workflows/durable-execution.md"
  ".agents/skills/emi-dev-machines/workflows/mr-review-loop.md"
  ".agents/skills/emi-dev-machines/workflows/system-mr-review.md"
  "skills/find-docs/SKILL.md"
  "claude/config/settings.json"
  "claude/config/settings.macos.json"
  "agents/config/AGENTS.md"
  "hooks/git-guard.mjs"
  "hooks/git-guard.test.mjs"
  "claude/hooks/README.md"
  ".claude/settings.json"
  ".codex/hooks.json"
  "hooks/project/session-id.mjs"
  "hooks/project/check-hooks.test.mjs"
  "hooks/npm-guard.mjs"
  "hooks/npm-guard.test.mjs"
  "codex/rules/pnpm-only.rules"
  "skills/pnpm-only/SKILL.md"
  "shell/common.sh"
  "shell/bashrc.custom"
  "shell/zshrc.custom"
  "shell/profile.custom"
  "tests/test-install.sh"
  "tests/suite-slot.test.mjs"
  "skills/git-proceed/scripts/integration-branch.mjs"
  "tests/integration-branch.test.mjs"
)

for required_path in "${required_paths[@]}" "${shell_files[@]}"; do
  [[ -f "$repo_root/$required_path" ]] || fail "missing $required_path"
done

# Cursor is not supported (D0001).
[[ ! -e "$repo_root/cursor" ]] || fail "Cursor assets are no longer supported"
[[ ! -e "$repo_root/codex/skills" ]] || fail "skills are shared; use skills/ instead of codex/skills"

# The npm and Git guards are the only hooks the seed may enable machine-wide
# (D0035). Every other hook stays a per-project opt-in.
if grep -oE 'hooks/[[:alnum:]_.-]+' "$repo_root/claude/config/settings.json" |
  grep -vqxE 'hooks/(npm|git)-guard\.mjs'; then
  fail "the seeded Claude settings may enable only the npm and Git guards machine-wide"
fi
for seeded_guard in npm-guard git-guard; do
  grep -Fq "hooks/$seeded_guard.mjs" "$repo_root/claude/config/settings.json" ||
    fail "the seeded Claude settings must enable $seeded_guard"
done
# An allow rule or project setting cannot lift a deny, so a deny on main would
# cancel the owner's exemption for a clone (D0035).
if grep -Eq 'Bash\(git [^)]*main' "$repo_root/claude/config/settings.json"; then
  fail "the seeded Claude settings must leave pushes to main to git-guard"
fi
# The shared seed keeps bypass-permissions mode for Ubuntu (D0034).
for managed_setting in '"autoMemoryEnabled": false' '"autoDreamEnabled": false' '"outputStyle": "Concise"' \
  '"defaultMode": "bypassPermissions"' '"skipDangerousModePermissionPrompt": true'; do
  grep -Fq "$managed_setting" "$repo_root/claude/config/settings.json" ||
    fail "the seeded Claude settings must contain $managed_setting"
done
# Guards B0014: deny rules match a flag anywhere, not in one position. Each
# secret file is named separately (D0020).
# Deny rules are the machine-wide backstop for secrets and irreversible git
# commands; docs/reference.md lists the variants they still miss.
for required_deny in 'Read(//**/.envrc)' 'Read(//**/.env.staging)' 'Read(//**/.env.test)' \
  'Read(~/.ssh/**)' 'Bash(git *push*--force)' 'Bash(git *push*--force *)' \
  'Bash(git *push* -f)' 'Bash(git *push* -f *)' 'Bash(git *push* +*)' \
  'Bash(git *reset*--hard*)' 'Bash(git *checkout* -- *)' 'Bash(git *checkout* .)' \
  'Bash(git *restore* .)' 'Bash(git *restore*--worktree*)' 'Bash(git *restore* -W*)' \
  'Bash(git *clean* -*f*)' 'Bash(git *clean*--force*)'; do
  grep -Fq "\"$required_deny\"" "$repo_root/claude/config/settings.json" ||
    fail "the seeded Claude settings must deny $required_deny"
done

# A single leading slash anchors a path rule at the settings source, so a
# user-scope deny rule only applies in every project when it is written as a
# `//` filesystem path or a `~/` home path.
if grep -E '"(Read|Edit|Write)\(' "$repo_root/claude/config/settings.json" |
  grep -qvE '"(Read|Edit|Write)\((//|~/)'; then
  fail "user-scope path rules must be anchored with // or ~/"
fi

for claude_skill_copy in "$repo_root"/claude/skills/*; do
  [[ ! -e "$claude_skill_copy" ]] ||
    fail "skills must stay client-neutral in skills/, not duplicated per client"
done

fits_seed_budget() {
  local bytes
  bytes="$(wc -c)" && [[ "$bytes" -le "$1" ]]
}

# Keep always-loaded instructions focused. A two-byte character fits exactly.
printf 'é' | fits_seed_budget 2 || fail "seed at its byte budget was rejected"
if printf 'éx' | fits_seed_budget 2; then
  fail "seed one byte over its budget was accepted"
fi

check_seed_budget() {
  fits_seed_budget "$2" < "$repo_root/$1" ||
    fail "$1 exceeds $2 bytes; move task details out of the entry point"
}
check_seed_budget agents/config/AGENTS.md 16000
check_seed_budget claude/config/CLAUDE.md 2000

# The seed names the local tool and the search rule. The service guide
# points back to that rule before reporting missing access (B0029).
for local_tool_text in '## Local service tools' '`vercel-read-only`' \
  'search the folders on `PATH`' '~/.agents/tools.md'; do
  grep -Fq "$local_tool_text" "$repo_root/agents/config/AGENTS.md" ||
    fail "the shared seed must contain $local_tool_text"
done
for local_tool_text in '`vercel-read-only build-logs`' '"Local service tools" before'; do
  grep -Fq "$local_tool_text" "$repo_root/agents/config/tools.md" ||
    fail "the service guide must contain $local_tool_text"
done

# A seed names a skill's section by its exact heading (rules/docs.md), so the
# pointer must resolve: `name` skill's "Heading" needs `## Heading` in
# skills/name/SKILL.md. A renamed heading otherwise leaves agents following a
# section that no longer exists.
for seed in "$repo_root"/agents/config/*.md "$repo_root/claude/config/CLAUDE.md"; do
  tr '\n' ' ' < "$seed" |
    { grep -oE '`[a-z0-9-]+` skill'"'"'s "[^"]+"' || true; } |
    while IFS= read -r pointer; do
      skill_name="${pointer#\`}"
      skill_name="${skill_name%%\`*}"
      heading="${pointer#*\"}"
      heading="${heading%\"}"
      grep -Fxq "## $heading" "$repo_root/skills/$skill_name/SKILL.md" 2>/dev/null ||
        fail "$seed points to the $skill_name skill's \"$heading\" section, which skills/$skill_name/SKILL.md lacks"
    done
done

# Installed files travel without this repository's records, so a record ID in
# one points nowhere (D0027; AGENTS.md, "Decision And Bug Records"). The records
# skill is exempt: its IDs are format examples. Keep the
# paths in step with what scripts/lib/common.sh copies onto a machine.
if git -C "$repo_root" grep -nwE '[BD][0-9]{4}' -- agents/config claude/config claude/hooks skills \
  'hooks/*.mjs' shell bin codex ':!skills/records' ':!hooks/*.test.mjs' ':!hooks/project'; then
  fail "installed files must not cite this repository's record IDs"
fi

# Every MR/PR entrypoint must route to the shared description skill.
for description_entrypoint in skills/github-pr/SKILL.md \
  skills/git-proceed/SKILL.md agents/config/AGENTS.md; do
  grep -Fq 'mr-pr-description' "$repo_root/$description_entrypoint" ||
    fail "$description_entrypoint must reference mr-pr-description"
done

# The shared skill is the cross-machine default; this repo's template is its
# copy, so their headings and ordered closing lines must stay in sync.
shared_description_headings="$(awk '
  /^```markdown$/ { in_template = 1; next }
  in_template && /^```$/ { exit }
  !in_template { next }
  /^## / { print; before_merge = 0; after_merge = 0 }
  /^Before merge:/ { before_merge = 1 }
  /^After merge:/ && before_merge { after_merge = 1 }
  END { exit !(before_merge && after_merge) }
' "$repo_root/skills/mr-pr-description/SKILL.md")" ||
  fail "the shared mr-pr-description template must have Before merge: followed by After merge: after the last heading"

repo_description_headings="$(awk '
  /^## / { print; before_merge = 0; after_merge = 0 }
  /^Before merge:/ { before_merge = 1 }
  /^After merge:/ && before_merge { after_merge = 1 }
  END { exit !(before_merge && after_merge) }
' "$repo_root/.github/pull_request_template.md")" ||
  fail ".github/pull_request_template.md must have Before merge: followed by After merge: after the last heading"

[[ "$repo_description_headings" == "$shared_description_headings" ]] ||
  fail ".github/pull_request_template.md headings must match the shared mr-pr-description template"

[[ "$(head -n 1 "$repo_root/CLAUDE.md")" == '@AGENTS.md' ]] ||
  fail "CLAUDE.md must start with @AGENTS.md"
# Claude Code imports the shared instructions rather than keeping a copy (D0009).
[[ "$(head -n 1 "$repo_root/claude/config/CLAUDE.md")" == '@~/.agents/AGENTS.md' ]] ||
  fail "claude/config/CLAUDE.md must start with @~/.agents/AGENTS.md"

if grep -Fxq -e '# MR/PR titles and descriptions' -e '# Git repositories' \
  -e '# Tools and data sources' "$repo_root/claude/config/CLAUDE.md"; then
  fail "shared instruction sections belong in agents/config/AGENTS.md"
fi

for shell_file in "${shell_files[@]}"; do
  bash -n "$repo_root/$shell_file"
  case "$shell_file" in
    bin/* | hooks/project/* | .githooks/*) [[ -x "$repo_root/$shell_file" ]] || fail "$shell_file is not executable" ;;
  esac
done

# ~/.profile can be read by sh, so profile.custom must parse as POSIX sh.
sh -n "$repo_root/shell/profile.custom"

# zshrc.custom uses zsh-only syntax, so it needs the zsh parser rather than
# bash -n. prerequisites-macos.sh is checked with zsh too because it is meant to
# be pasted into a terminal on macOS, where zsh is the default login shell.
# Skipped where zsh is unavailable.
if command -v zsh >/dev/null 2>&1; then
  zsh -n "$repo_root/shell/zshrc.custom"
  zsh -n "$repo_root/scripts/prerequisites-macos.sh"
else
  printf 'skipping zsh syntax checks: zsh is not installed\n'
fi

if grep -Eq '(^|[^[:alnum:]_])(npm|npx)([^[:alnum:]_]|$)' "$repo_root/skills/find-docs/SKILL.md"; then
  fail "the bundled find-docs skill must use pnpm"
fi

for portable_file in "${portable_files[@]}"; do
  if grep -nE '(^|[^[:alnum:]_-])stat[[:blank:]]+-c' "$repo_root/$portable_file"; then
    fail "$portable_file reads modes with a GNU-only stat flag; use the file_mode helper"
  fi
  if grep -nE '(^|[^[:alnum:]_-])sed[[:blank:]]+-i' "$repo_root/$portable_file"; then
    fail "$portable_file edits in place with a BSD-incompatible flag; rewrite through a temp file"
  fi
done

for prerequisite_file in "${prerequisite_files[@]}" "${installer_files[@]}"; do
  if grep -Eq 'curl[^[:cntrl:]]*\|[^[:cntrl:]]*(bash|sh)' "$repo_root/$prerequisite_file"; then
    fail "downloaded content must not be piped into a shell in $prerequisite_file"
  fi
done

for installer_file in "${installer_files[@]}"; do
  if grep -Fq 'danger-full-access' "$repo_root/$installer_file"; then
    fail "new Codex configs must use least-privilege defaults"
  fi
  if grep -Fq 'git config --global --unset' "$repo_root/$installer_file"; then
    fail "the installer must not silently change the user's Git identity"
  fi
done

for shell_file in shell/common.sh shell/bashrc.custom shell/zshrc.custom; do
  if grep -Eq 'git worktree remove (--force|-f)' "$repo_root/$shell_file"; then
    fail "git-sync must not force-remove worktrees"
  fi
done

if grep -Eq 'apt (upgrade|full-upgrade)' "$repo_root/scripts/install.sh"; then
  fail "the installer must not perform a full system upgrade"
fi

# The macOS installer must not take over machine-wide software update policy.
if grep -Eq 'defaults write /Library|softwareupdate' "$repo_root/scripts/install-macos.sh"; then
  fail "the macOS installer must leave Software Update settings to the user"
fi

# D0002: Homebrew publishes no pinned, signed artifact that stays valid (brew updates
# itself on first use), so the macOS installer runs Homebrew's official
# installer. It must detect an existing Homebrew before installing, and run the
# installer non-interactively from a file -- the generic curl|shell guard above
# forbids piping the download into a shell.
grep -Fq 'command -v brew' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must detect an existing Homebrew before installing"
grep -Fq 'NONINTERACTIVE=1' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must run Homebrew's installer non-interactively"
grep -Fq 'xcode-select -p' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must verify the Xcode Command Line Tools"

# The Ubuntu installer runs uv's installer only from a downloaded file whose
# checked-in checksum matched, and keeps it away from rc files, which the
# managed shell block owns.
grep -Eq '^UV_INSTALLER_SHA256="[0-9a-f]{64}"$' "$repo_root/scripts/install.sh" ||
  fail "scripts/install.sh must pin uv's installer by SHA-256"
grep -Fq 'UV_NO_MODIFY_PATH=1' "$repo_root/scripts/install.sh" ||
  fail "uv's installer must not modify shell rc files"

# D0008: both installers install pnpm's standalone executable from one pinned release
# archive, verified by a checked-in SHA-256 for each platform, and keep pnpm's
# setup away from rc files, which the managed shell block owns. Corepack no
# longer manages pnpm.
grep -Eq '^PNPM_STANDALONE_VERSION="[0-9]+\.[0-9]+\.[0-9]+"$' "$repo_root/scripts/lib/common.sh" ||
  fail "scripts/lib/common.sh must pin the standalone pnpm release"
for pnpm_platform in linux-x64 linux-arm64 darwin-x64 darwin-arm64; do
  grep -Eq "^ +$pnpm_platform\) checksum=\"[0-9a-f]{64}\" ;;$" "$repo_root/scripts/lib/common.sh" ||
    fail "scripts/lib/common.sh must pin the $pnpm_platform pnpm archive by SHA-256"
done
grep -Fq 'pm setup --force --no-modify-path' "$repo_root/scripts/lib/common.sh" ||
  fail "pnpm's setup must not modify shell rc files"
for installer_file in scripts/install.sh scripts/install-macos.sh; do
  grep -Eq '^  install_pnpm$' "$repo_root/$installer_file" ||
    fail "$installer_file must install the standalone pnpm"
  if grep -Eq 'corepack' "$repo_root/$installer_file"; then
    fail "$installer_file must not install pnpm through Corepack"
  fi
done

# The imported engineering skills drop references to skills this bootstrap does
# not ship and every step that stops for the user, as docs/reference.md's Imported
# Engineering Skills section describes. The pattern list is best-effort: it
# catches known wordings, not every paraphrase.
imported_skills=(code-review codebase-design diagnosing-bugs
  improve-codebase-architecture prototype research tdd)
removed_concept_patterns='grill|domain-modeling|setup-matt-pocock|ask the user|which of these|once the user picks|want me to|offer an adr|open it for the user|open it for them'
for imported_skill in "${imported_skills[@]}"; do
  if grep -rniE "$removed_concept_patterns" "$repo_root/skills/$imported_skill"; then
    fail "imported skill $imported_skill still names a removed skill or user step"
  fi
done

for review_workflow in "$repo_root/.agents/skills/emi-dev-machines/workflows/mr-review-loop.md" "$repo_root/.agents/skills/emi-dev-machines/workflows/system-mr-review.md"; do
  grep -Fqi 'read-only' "$review_workflow" || fail "reviewers must remain read-only"
  grep -Fq 'Do not create, update, or remove worktrees' "$review_workflow" ||
    fail "reviewers must not manage worktrees"
  grep -Fqi 'do not checkout, reset, or edit files' "$review_workflow" ||
    fail "reviewers must not change the checkout"
done

review_iterator="$repo_root/.agents/skills/emi-dev-machines/workflows/mr-review-loop.md"
grep -Fq 'fresh independent reviewer' "$review_iterator" ||
  fail "missing fresh-reviewer iterator contract"
grep -Fq 'at most 5 review iterations per design' "$review_iterator" ||
  fail "missing bounded review-iteration limit"
grep -Fq 'at most 3 redesigns per round' "$review_iterator" ||
  fail "missing bounded redesign limit"
grep -Fq 'at most 3 narrowings' "$review_iterator" ||
  fail "missing bounded narrowing limit"
grep -Fq 'would undo an earlier fix' "$review_iterator" ||
  fail "missing flip-flop rule for unclear requirements"
grep -Fq '## Staleness cleanup' "$review_iterator" ||
  fail "missing end-of-loop staleness cleanup"
grep -Fq 'Only issues are actionable' "$review_iterator" ||
  fail "missing issue threshold for the review loop"
grep -Fq 'ACTIONABLE_FEEDBACK' "$review_iterator" ||
  fail "missing actionable-review verdict"
grep -Fq 'NO_ACTIONABLE_FEEDBACK' "$review_iterator" ||
  fail "missing clean-review verdict"

# The one place allowed to spell platform-specific stat flags must still cover
# both userlands, since the installer tests read file modes on all of them.
grep -Fq "stat -f '%Lp'" "$repo_root/scripts/lib/common.sh" ||
  fail "file_mode is missing the BSD branch"
grep -Fq "stat -c '%a'" "$repo_root/scripts/lib/common.sh" ||
  fail "file_mode is missing the GNU and busybox branch"

grep -Fq 'approval_policy = "on-request"' "$repo_root/scripts/lib/common.sh" ||
  fail "missing Codex approval default"
grep -Fq 'sandbox_mode = "workspace-write"' "$repo_root/scripts/lib/common.sh" ||
  fail "missing Codex sandbox default"
# D0032: Node comes from fnm on both platforms. Ubuntu's fnm is a release zip
# pinned by SHA-256 per architecture, not a system package repository with
# sudo; macOS's fnm comes from Homebrew, and nvm is gone.
grep -Eq '^FNM_X64_ZIP_SHA256="[0-9a-f]{64}"$' "$repo_root/scripts/install.sh" &&
  grep -Eq '^FNM_ARM64_ZIP_SHA256="[0-9a-f]{64}"$' "$repo_root/scripts/install.sh" ||
  fail "scripts/install.sh must pin both fnm release zips by SHA-256"
if grep -Eqi 'nodesource|sudo [^ ]*npm' "$repo_root/scripts/install.sh"; then
  fail "the Ubuntu installer must install Node with fnm, not NodeSource or sudo npm"
fi
grep -Fq 'brew install fnm' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must install fnm with Homebrew"
if grep -Eqi 'nvm' "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh" \
  "$repo_root/scripts/lib/common.sh" "$repo_root/shell/bashrc.custom" "$repo_root/shell/zshrc.custom"; then
  fail "the installers and shell entrypoints must not install or load nvm"
fi
grep -Eq '^NODE_MAJOR="[0-9]+"$' "$repo_root/scripts/lib/common.sh" ||
  fail "scripts/lib/common.sh must name the Node major line fnm installs"
# D0034: macOS uses auto permission mode through its settings overlay, while
# the shared seed keeps bypass mode for Ubuntu.
grep -Fq '"defaultMode": "auto"' "$repo_root/claude/config/settings.macos.json" ||
  fail "the macOS settings overlay must set auto permission mode"
grep -Fq '"defaultMode": "bypassPermissions"' "$repo_root/claude/config/settings.json" ||
  fail "the shared settings seed must keep bypass permission mode for Ubuntu"

# This project is hosted on GitHub only. GitLab assets, the GitLab-hosted
# read-only CLIs, and their skills were removed from this repository and must
# not come back to it. A tool installed from its own project is unaffected.
for removed_asset in .gitlab-ci.yml .gitlab .gitlab-mr.toml skills/gitlab-mr \
  bin/gitlab-ssh-key-rotate skills/vercel-read-only skills/shopify-read-only \
  skills/neon-read-only; do
  [[ ! -e "$repo_root/$removed_asset" ]] ||
    fail "$removed_asset was removed with GitLab and must not come back"
done
if grep -Eq 'READ_ONLY_(REPO|COMMIT)=|install_read_only_cli|install_gitlab_mr_config|install_github_pr_config' \
  "$repo_root/scripts/lib/common.sh" "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh"; then
  fail "the read-only CLIs and the gitlab-mr and github-pr configs were removed"
fi

# The BWS workflow lives in the bws-agent project. It is either not pinned yet
# (both values empty, local checkout) or pinned to a repository and a full
# commit.
grep -Eq '^BWS_AGENT_COMMIT="([0-9a-f]{40})?"$' "$repo_root/scripts/lib/common.sh" ||
  fail "bws-agent must be unpinned or pinned to a full commit"
bws_agent_repo="$(sed -n 's/^BWS_AGENT_REPO="\(.*\)"$/\1/p' "$repo_root/scripts/lib/common.sh")"
bws_agent_commit="$(sed -n 's/^BWS_AGENT_COMMIT="\(.*\)"$/\1/p' "$repo_root/scripts/lib/common.sh")"
if [[ -n "$bws_agent_repo" && -z "$bws_agent_commit" ]] ||
  [[ -z "$bws_agent_repo" && -n "$bws_agent_commit" ]]; then
  fail "set BWS_AGENT_REPO and BWS_AGENT_COMMIT together"
fi
for moved_asset in bin/bws-secret-run bin/project-devctl claude/hooks/bws-guard.mjs \
  skills/bws-env tests/bws-secret-run.test.mjs; do
  [[ ! -e "$repo_root/$moved_asset" ]] ||
    fail "$moved_asset belongs in the bws-agent project, not this bootstrap"
done
for prerequisite_file in "${prerequisite_files[@]}"; do
  if grep -Eq 'BWS_VERSION=|install_bws|seed_bws_env' "$repo_root/$prerequisite_file"; then
    fail "$prerequisite_file must leave the bws CLI and env file to bws-agent"
  fi
done

"$repo_root/scripts/install.sh" --check
"$repo_root/scripts/install-macos.sh" --check
"$repo_root/tests/test-install.sh"

if command -v node >/dev/null 2>&1; then
  node -e 'JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"))' \
    "$repo_root/claude/config/settings.json" ||
    fail "the seeded Claude settings must be valid JSON"
  node -e 'JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"))' \
    "$repo_root/claude/config/settings.macos.json" ||
    fail "the macOS Claude settings overlay must be valid JSON"
  node -e 'JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"))' \
    "$repo_root/.codex/hooks.json" ||
    fail "the Codex project hooks must be valid JSON"
  # The repository's own decision and bug records (AGENTS.md, "Decision And
  # Bug Records"). This repository holds the tool's source, so it runs that
  # copy rather than the installed command (D0030). The tests below compare
  # the shared constitution with the tool's principle list (D0051).
  (cd "$repo_root" && INIT_CWD="$repo_root" node skills/records/scripts/agent-records.mjs check) ||
    fail "the decision and bug records check failed"
  node --test "$repo_root"/hooks/*.test.mjs "$repo_root"/tests/*.test.mjs \
    "$repo_root"/hooks/project/*.test.mjs
else
  printf 'skipping Node.js hook tests, tool tests, and the records check: node is not installed\n'
fi

# Codex refuses to load a rules file whose match examples fail, so loading it
# is itself a test. Skipped where the Codex CLI is not installed.
if command -v codex >/dev/null 2>&1; then
  codex_rules="$repo_root/codex/rules/pnpm-only.rules"
  for forbidden in "npm install" "npm ci" "npx create-vite"; do
    # shellcheck disable=SC2086 # split the sample into command tokens
    codex execpolicy check --rules "$codex_rules" -- $forbidden |
      grep -Fq '"decision":"forbidden"' ||
      fail "Codex rules must forbid $forbidden"
  done
  if codex execpolicy check --rules "$codex_rules" -- npm run build |
    grep -Fq '"decision"'; then
    fail "Codex rules must allow npm run build"
  fi
else
  printf 'skipping Codex rules check: codex is not installed\n'
fi

if git -C "$repo_root" grep -nE '[[:blank:]]+$'; then
  fail "tracked files contain trailing whitespace"
fi

git -C "$repo_root" diff --check
git -C "$repo_root" diff --check --cached

# The PR diff decides whether behavior changed. A path alone cannot show it.
printf '%s\n' 'Installer watch: if installer behavior or the set of installed files changed, run ./scripts/watch-install.sh on the committed tip before publishing. See "Installer watch" in rules/verification.md.' || true
printf 'emi-dev-machines checks passed.\n'
