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

# Each pattern runs against its examples first (D0057). The first sample lists
# the lines it should select, the second a similar input it must leave out.
# A required pattern fails on the second input, a forbidden one on the first.
matches() {
  [[ -n ${3-} && -n ${4-} && ( ${5-} == --tracked || ( ${5-} == -- && $# -ge 6 ) ) ]] ||
    fail "missing examples for ${2:-pattern}"
  local flags=$1 expression=$2 expected=$3 source=$5 actual status=0
  actual=$(printf '%s\n%s\n' "$expected" "$4" | grep "$flags" -e "$expression" -) ||
    fail "pattern missed its example: $expression"
  [[ "$actual" == "$expected" ]] || fail "pattern selected the wrong lines: $expression"
  shift 5
  if [[ $source == --tracked ]]; then
    git -C "$repo_root" grep -n "$flags" -e "$expression" -- "$@" || status=$?
  else
    grep "$flags" -e "$expression" "$@" || status=$?
  fi
  [[ $status -le 1 ]] || fail "could not search for $expression"
  return "$status"
}

# Structured inputs need both a successful read and a rejected input.
checked_read() {
  [[ $# -ge 5 && $4 == -- && -n $1 && -n $2 ]] || fail "missing reader examples"
  local valid=$1 invalid=$2 expected=$3 actual
  shift 4
  actual=$("$@" <<<"$valid") && [[ "$actual" == "$expected" ]] || fail "$1 rejected the valid example"
  if "$@" <<<"$invalid" >/dev/null; then fail "$1 accepted the invalid example"; fi
  "$@"
}

# Fixed text is data. Exercise the shared operation once with punctuation
# that would match the wrong filename as a regular expression (D0056).
literal() {
  local status=0
  grep -F -e "$1" "$2" >/dev/null || status=$?
  [[ $status -le 1 ]] || fail "could not search $2 for $1"
  return "$status"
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
seed_hooks=$(matches -oE 'hooks/[[:alnum:]_.-]+' 'hooks/git-guard.mjs' 'hooks/' -- "$repo_root/claude/config/settings.json") ||
  fail "the seeded Claude settings must enable the npm and Git guards"
if matches -vxE 'hooks/(npm|git)-guard\.mjs' 'hooks/other.mjs' $'hooks/npm-guard.mjs\nhooks/git-guard.mjs' -- - <<<"$seed_hooks"; then
  fail "the seeded Claude settings may enable only the npm and Git guards machine-wide"
fi
checked_read 'hooks/git-guard.mjs' 'hooks/git-guard-mjs' '' -- literal 'hooks/git-guard.mjs' - \
  < "$repo_root/claude/config/settings.json" || fail "the seeded Claude settings must enable git-guard"
literal 'hooks/npm-guard.mjs' "$repo_root/claude/config/settings.json" ||
  fail "the seeded Claude settings must enable npm-guard"
# An allow rule or project setting cannot lift a deny, so a deny on main would
# cancel the owner's exemption for a clone (D0035).
if matches -E 'Bash\(git [^)]*main' 'Bash(git push origin main)' 'Bash(git push origin topic)' -- "$repo_root/claude/config/settings.json"; then
  fail "the seeded Claude settings must leave pushes to main to git-guard"
fi
# The shared seed keeps bypass-permissions mode for Ubuntu (D0034) and the
# default Claude Code output style (D0061).
for managed_setting in '"autoMemoryEnabled": false' '"autoDreamEnabled": false' '"outputStyle": "default"' \
  '"defaultMode": "bypassPermissions"' '"skipDangerousModePermissionPrompt": true'; do
  literal "$managed_setting" "$repo_root/claude/config/settings.json" ||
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
  literal "\"$required_deny\"" "$repo_root/claude/config/settings.json" ||
    fail "the seeded Claude settings must deny $required_deny"
done

# A single leading slash anchors a path rule at the settings source, so a
# user-scope deny rule only applies in every project when it is written as a
# `//` filesystem path or a `~/` home path.
path_rules=$(matches -E '"(Read|Edit|Write)\(' $'"Read(/a)\n"Edit(/a)\n"Write(/a)' '"Bash(git)' -- "$repo_root/claude/config/settings.json" || :)
if [[ -n $path_rules ]] && matches -vE '"(Read|Edit|Write)\((//|~/)' '"Read(/a)' $'"Read(//a)\n"Edit(~/a)\n"Write(//a)' -- - <<<"$path_rules"; then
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

# Codex truncates skill descriptions past 1,024 characters, matching the Agent
# Skills specification (D0065). Parse YAML frontmatter `description:` values
# across the scalar styles used by skills (plain, single-quoted, double-quoted,
# and `>-`, `>`, `|-`, `|` block scalars) and print the Unicode character count.
skill_description_chars() {
  LC_ALL=C awk '
    function parse_single_quoted(raw,    i, n, c, out) {
      n = length(raw)
      out = ""
      for (i = 2; i <= n; i++) {
        c = substr(raw, i, 1)
        if (c == "\047") {
          if (i < n && substr(raw, i + 1, 1) == "\047") {
            out = out "\047"
            i++
          } else if (i == n) {
            return out
          } else {
            failed = 1
            exit 1
          }
        } else {
          out = out c
        }
      }
      failed = 1
      exit 1
    }
    function parse_double_quoted(raw,    i, n, c, nxt, out) {
      n = length(raw)
      out = ""
      for (i = 2; i <= n; i++) {
        c = substr(raw, i, 1)
        if (c == "\"") {
          if (i == n) return out
          failed = 1
          exit 1
        }
        if (c == "\\") {
          if (i == n) {
            failed = 1
            exit 1
          }
          i++
          nxt = substr(raw, i, 1)
          if (index("\"\\/nrtbf0ave ", nxt) > 0) {
            out = out "X"
          } else {
            failed = 1
            exit 1
          }
        } else {
          out = out c
        }
      }
      failed = 1
      exit 1
    }
    function finish_block(    res, i, sep, blanks) {
      if (!has_block_content) {
        failed = 1
        exit 1
      }
      while (blk_count > 0 && blk_blank[blk_count]) blk_count--
      if (blk_count == 0) {
        failed = 1
        exit 1
      }
      res = ""
      if (block_style == ">" || block_style == ">-") {
        blanks = 0
        for (i = 1; i <= blk_count; i++) {
          if (blk_blank[i]) {
            blanks++
          } else {
            if (res != "") {
              if (blanks == 0) {
                res = res " "
              } else {
                for (sep = 1; sep <= blanks; sep++) res = res "\n"
              }
            }
            res = res blk_line[i]
            blanks = 0
          }
        }
        if (block_style == ">") res = res "\n"
      } else {
        for (i = 1; i <= blk_count; i++) {
          if (i > 1) res = res "\n"
          if (!blk_blank[i]) res = res blk_line[i]
        }
        if (block_style == "|") res = res "\n"
      }
      desc = res
      in_block = 0
    }
    {
      sub(/\r$/, "")
    }
    NR == 1 {
      if ($0 !~ /^---[[:space:]]*$/) {
        failed = 1
        exit 1
      }
      in_fm = 1
      next
    }
    in_fm && /^---[[:space:]]*$/ {
      if (in_block) finish_block()
      closed = 1
      exit 0
    }
    in_fm && in_block {
      if ($0 == "") {
        if (!has_block_content) {
          failed = 1
          exit 1
        }
        blk_count++
        blk_blank[blk_count] = 1
        blk_line[blk_count] = ""
        next
      }
      if ($0 ~ /^[[:space:]]+$/) {
        failed = 1
        exit 1
      }
      if ($0 ~ /^ *\t/) {
        failed = 1
        exit 1
      }
      if ($0 !~ /^ /) {
        finish_block()
      } else {
        match($0, /^ +/)
        lead = RLENGTH
        if (!has_block_content) {
          block_indent = lead
          has_block_content = 1
        } else if (lead < block_indent) {
          failed = 1
          exit 1
        }
        if ((block_style == ">" || block_style == ">-") && lead > block_indent) {
          failed = 1
          exit 1
        }
        blk_count++
        blk_blank[blk_count] = 0
        blk_line[blk_count] = substr($0, block_indent + 1)
        next
      }
    }
    in_fm && expect_no_continuation {
      if ($0 ~ /^[[:space:]]*$/) next
      if ($0 ~ /^[[:space:]]+/) {
        failed = 1
        exit 1
      }
      expect_no_continuation = 0
    }
    in_fm && /^description:([[:space:]]+|$)/ {
      if (seen_desc) {
        failed = 1
        exit 1
      }
      seen_desc = 1
      val = $0
      sub(/^description:[[:space:]]*/, "", val)
      sub(/[[:space:]]+$/, "", val)
      if (val == "") {
        failed = 1
        exit 1
      }
      if (val == ">-" || val == ">" || val == "|-" || val == "|") {
        in_block = 1
        block_style = val
        block_indent = 0
        has_block_content = 0
        blk_count = 0
        next
      }
      first = substr(val, 1, 1)
      if (first == "\047") {
        desc = parse_single_quoted(val)
        next
      }
      if (first == "\"") {
        desc = parse_double_quoted(val)
        next
      }
      if (index(">|&*!%@`#[]{}-?:", first) > 0 || val ~ /[[:space:]]#/) {
        failed = 1
        exit 1
      }
      desc = val
      expect_no_continuation = 1
      next
    }
    END {
      if (failed || !closed || !seen_desc) exit 1
      gsub(/[\200-\277]/, "", desc)
      chars = length(desc)
      if (chars == 0) exit 1
      printf "%d\n", chars
    }
  '
}

SKILL_DESCRIPTION_MAX_CHARS=1024

fits_skill_description_limit() {
  local chars
  chars="$(skill_description_chars)" && [[ "$chars" -ge 1 && "$chars" -le "$1" ]]
}

# Exercise each supported YAML description form and boundary against its closest
# invalid input, then route every skill file through the same tested helper
# (D0057, D0065).
checked_read $'---\ndescription: ab\n---' $'---\ndescription: ab\n  cd\n---' '2' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed plain-scalar self-test"
checked_read $'---\ndescription: \x27a\x27\x27b\x27\n---' $'---\ndescription: \x27ab\n---' '3' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed single-quoted self-test"
checked_read $'---\ndescription: "a\\"b"\n---' $'---\ndescription: "\\u0041"\n---' '3' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed double-quoted self-test"
checked_read $'---\ndescription: >-\n  ab\n  cd\n\n  ef\n---' $'---\ndescription: >2-\n  ab\n---' '8' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed folded-strip self-test"
checked_read $'---\ndescription: >\n  ab\n  cd\n---' $'---\ndescription: >-\n  ab\n    \n  cd\n---' '6' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed folded-clip and whitespace-only-line self-test"
checked_read $'---\ndescription: |-\n  ab\n  cd\n---' $'---\ndescription: |\n  ab\n  \n  cd\n---' '5' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed literal-strip self-test"
checked_read $'---\ndescription: |\n  ab\n  cd\n---' $'---\nname: no-desc\n---' '6' \
  -- skill_description_chars >/dev/null <<<$'---\ndescription: x\n---' ||
  fail "skill description reader failed literal-clip self-test"

desc_at_limit="$(awk -v limit="$SKILL_DESCRIPTION_MAX_CHARS" 'BEGIN { for (i = 0; i < limit; i++) printf "é" }')"
checked_read $'---\ndescription: '"$desc_at_limit"$'\n---' $'---\ndescription: '"$desc_at_limit"$'é\n---' '' \
  -- fits_skill_description_limit "$SKILL_DESCRIPTION_MAX_CHARS" <<<$'---\ndescription: x\n---' ||
  fail "skill description limit check failed $SKILL_DESCRIPTION_MAX_CHARS-character boundary self-test"

check_skill_description_limit() {
  local skill_file="$1" limit="$2" chars
  fits_skill_description_limit "$limit" < "$skill_file" && return 0
  if chars="$(skill_description_chars < "$skill_file")"; then
    fail "${skill_file#"$repo_root"/} description is $chars characters (limit $limit for Codex and Agent Skills)"
  fi
  fail "${skill_file#"$repo_root"/} has a missing or unsupported YAML description; use plain, single/double-quoted, or >-, >, |-, | block syntax"
}

for skill_file in "$repo_root"/skills/*/SKILL.md; do
  [[ -f "$skill_file" ]] || fail "missing skill files under skills/*/SKILL.md"
  check_skill_description_limit "$skill_file" "$SKILL_DESCRIPTION_MAX_CHARS"
done

# The seed names the local tool and the search rule. The service guide
# points back to that rule before reporting missing access (B0029).
for local_tool_text in '## Local service tools' '`vercel-read-only`' \
  'search the folders on `PATH`' '~/.agents/tools.md'; do
  literal "$local_tool_text" "$repo_root/agents/config/AGENTS.md" ||
    fail "the shared seed must contain $local_tool_text"
done
for local_tool_text in '`vercel-read-only build-logs`' '"Local service tools" before'; do
  literal "$local_tool_text" "$repo_root/agents/config/tools.md" ||
    fail "the service guide must contain $local_tool_text"
done

# A seed names a skill's section by its exact heading (B0021), so the
# pointer must resolve: `name` skill's "Heading" needs `## Heading` in
# skills/name/SKILL.md. A renamed heading otherwise leaves agents following a
# section that no longer exists.
for seed in "$repo_root"/agents/config/*.md "$repo_root/claude/config/CLAUDE.md"; do
  pointers=$(tr '\n' ' ' < "$seed" |
    { matches -oE '`[a-z0-9-]+` skill'"'"'s "[^"]+"' "\`git-proceed\` skill's \"Workflow\"" '`git-proceed` skill' -- - || :; })
  while IFS= read -r pointer; do
    [[ -n $pointer ]] || continue
    skill_name="${pointer#\`}"
    skill_name="${skill_name%%\`*}"
    heading="${pointer#*\"}"
    heading="${heading%\"}"
    matches -Fx "## $heading" "## $heading" "### $heading" -- "$repo_root/skills/$skill_name/SKILL.md" >/dev/null ||
      fail "$seed points to the $skill_name skill's \"$heading\" section, which skills/$skill_name/SKILL.md lacks"
  done <<<"$pointers"
done

# Installed files travel without this repository's records, so a record ID in
# one points nowhere (D0027; AGENTS.md "Decision And Bug Records"). The records
# skill is exempt: its IDs are format examples. Keep the
# paths in step with what scripts/lib/common.sh copies onto a machine.
if matches -wE '[BD][0-9]{4}' $'D0001\nB0001' 'ID0001' --tracked agents/config claude/config claude/hooks skills \
  'hooks/*.mjs' shell bin codex ':!skills/records' ':!hooks/*.test.mjs' ':!hooks/project'; then
  fail "installed files must not cite this repository's record IDs"
fi

# Every MR/PR entrypoint must route to the shared description skill.
for description_entrypoint in skills/github-pr/SKILL.md \
  skills/git-proceed/SKILL.md agents/config/AGENTS.md; do
  literal 'mr-pr-description' "$repo_root/$description_entrypoint" ||
    fail "$description_entrypoint must reference mr-pr-description"
done

# The shared template and repository copy need the same headings and closing order.
description_headings() {
  awk -v fenced="$1" '
    fenced && /^```markdown$/ { in_template = 1; next }
    fenced && in_template && /^```$/ { exit }
    fenced && !in_template { next }
    /^## / { print; before_merge = after_merge = 0 }
    /^Before merge:/ { before_merge = 1 }
    /^After merge:/ && before_merge { after_merge = 1 }
    END { exit !(before_merge && after_merge) }
  '
}

valid=$'## Proof\nBefore merge: none\nAfter merge: none'
invalid=$'## Proof\nAfter merge: none\nBefore merge: none'
fence=$'```markdown\n'
shared_description_headings=$(checked_read "$fence$valid" "$fence$invalid" '## Proof' -- description_headings 1 < "$repo_root/skills/mr-pr-description/SKILL.md") ||
  fail "the shared mr-pr-description template must have Before merge: followed by After merge: after the last heading"
repo_description_headings=$(checked_read "$valid" "$invalid" '## Proof' -- description_headings 0 < "$repo_root/.github/pull_request_template.md") ||
  fail ".github/pull_request_template.md must have Before merge: followed by After merge: after the last heading"
[[ "$repo_description_headings" == "$shared_description_headings" ]] ||
  fail ".github/pull_request_template.md headings must match the shared mr-pr-description template"

# Claude Code imports the shared instructions rather than keeping a copy (D0009).
first_line() {
  local line
  IFS= read -r line || [[ -n "$line" ]] || return 1
  [[ $line == "$1" ]]
}
check_import() {
  checked_read "$2" "# Title"$'\n'"$2" '' -- first_line "$2" < "$repo_root/$1" ||
    fail "$1 must start with $2"
}
check_import 'CLAUDE.md' '@AGENTS.md'
check_import 'claude/config/CLAUDE.md' '@~/.agents/AGENTS.md'

shared_headings=$(matches -E '^# ' '# Shared' '## Shared' -- "$repo_root/agents/config/AGENTS.md") ||
  fail "the shared instructions have no top-level headings"
if matches -Fx "$shared_headings" "$shared_headings" "${shared_headings//# /## }" -- "$repo_root/claude/config/CLAUDE.md"; then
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

if matches -E '(^|[^[:alnum:]_])(npm|npx)([^[:alnum:]_]|$)' $'npm install\nnpx tool' 'pnpm install' -- "$repo_root/skills/find-docs/SKILL.md"; then
  fail "the bundled find-docs skill must use pnpm"
fi

for portable_file in "${portable_files[@]}"; do
  if matches -E '(^|[^[:alnum:]_-])stat[[:blank:]]+-c' 'stat -c %a' 'stat -f %Lp' -- "$repo_root/$portable_file"; then
    fail "$portable_file reads modes with a GNU-only stat flag; use the file_mode helper"
  fi
  if matches -E '(^|[^[:alnum:]_-])sed[[:blank:]]+-i' 'sed -i' 'sed -n' -- "$repo_root/$portable_file"; then
    fail "$portable_file edits in place with a BSD-incompatible flag; rewrite through a temp file"
  fi
done

for prerequisite_file in "${prerequisite_files[@]}" "${installer_files[@]}"; do
  if matches -E 'curl[^[:cntrl:]]*\|[^[:cntrl:]]*(bash|sh)' $'curl url | bash\ncurl url | sh' 'curl url -o install.sh' -- "$repo_root/$prerequisite_file"; then
    fail "downloaded content must not be piped into a shell in $prerequisite_file"
  fi
done

for installer_file in "${installer_files[@]}"; do
  if literal 'danger-full-access' "$repo_root/$installer_file"; then
    fail "new Codex configs must use least-privilege defaults"
  fi
  if literal 'git config --global --unset' "$repo_root/$installer_file"; then
    fail "the installer must not silently change the user's Git identity"
  fi
done

for shell_file in shell/common.sh shell/bashrc.custom shell/zshrc.custom; do
  if matches -E 'git worktree remove (--force|-f)' $'git worktree remove -f dir\ngit worktree remove --force dir' 'git worktree remove dir' -- "$repo_root/$shell_file"; then
    fail "git-sync must not force-remove worktrees"
  fi
done

if matches -E 'apt (upgrade|full-upgrade)' $'apt upgrade\napt full-upgrade' 'apt update' -- "$repo_root/scripts/install.sh"; then
  fail "the installer must not perform a full system upgrade"
fi

# The macOS installer must not take over machine-wide software update policy.
if matches -E 'defaults write /Library|softwareupdate' $'defaults write /Library/a\nsoftwareupdate --install' 'defaults read /Library/a' -- "$repo_root/scripts/install-macos.sh"; then
  fail "the macOS installer must leave Software Update settings to the user"
fi

# D0002: Homebrew publishes no pinned, signed artifact that stays valid (brew updates
# itself on first use), so the macOS installer runs Homebrew's official
# installer. It must detect an existing Homebrew before installing, and run the
# installer non-interactively from a file -- the generic curl|shell guard above
# forbids piping the download into a shell.
literal 'command -v brew' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must detect an existing Homebrew before installing"
literal 'NONINTERACTIVE=1' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must run Homebrew's installer non-interactively"
literal 'xcode-select -p' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must verify the Xcode Command Line Tools"

# The Ubuntu installer runs uv's installer only from a downloaded file whose
# checked-in checksum matched, and keeps it away from rc files, which the
# managed shell block owns.
sha=$(printf '%064d' 1)
for pin in UV_INSTALLER_SHA256 FNM_X64_ZIP_SHA256 FNM_ARM64_ZIP_SHA256; do
  matches -E "^${pin}=\"[0-9a-f]{64}\"$" "$pin=\"$sha\"" "$pin=\"${sha%?}\"" -- "$repo_root/scripts/install.sh" >/dev/null ||
    fail "scripts/install.sh must pin $pin by SHA-256"
done

literal 'UV_NO_MODIFY_PATH=1' "$repo_root/scripts/install.sh" ||
  fail "uv's installer must not modify shell rc files"

# D0008: both installers install pnpm's standalone executable from one pinned release
# archive, verified by a checked-in SHA-256 for each platform, and keep pnpm's
# setup away from rc files, which the managed shell block owns. Corepack no
# longer manages pnpm.
matches -E '^PNPM_STANDALONE_VERSION="[0-9]+\.[0-9]+\.[0-9]+"$' 'PNPM_STANDALONE_VERSION="1.2.3"' 'PNPM_STANDALONE_VERSION="1.2"' -- "$repo_root/scripts/lib/common.sh" >/dev/null ||
  fail "scripts/lib/common.sh must pin the standalone pnpm release"
for pnpm_platform in linux-x64 linux-arm64 darwin-x64 darwin-arm64; do
  matches -E "^ +$pnpm_platform\) checksum=\"[0-9a-f]{64}\" ;;$" "  $pnpm_platform) checksum=\"$sha\" ;;" "  $pnpm_platform) checksum=\"${sha%?}\" ;;" -- "$repo_root/scripts/lib/common.sh" >/dev/null ||
    fail "scripts/lib/common.sh must pin the $pnpm_platform pnpm archive by SHA-256"
done
literal 'pm setup --force --no-modify-path' "$repo_root/scripts/lib/common.sh" ||
  fail "pnpm's setup must not modify shell rc files"
for installer_file in scripts/install.sh scripts/install-macos.sh; do
  matches -E '^  install_pnpm$' '  install_pnpm' '  install_pnpm_update' -- "$repo_root/$installer_file" >/dev/null ||
    fail "$installer_file must install the standalone pnpm"
  if literal 'corepack' "$repo_root/$installer_file"; then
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
  if matches -riE "$removed_concept_patterns" $'grill\ndomain-modeling\nsetup-matt-pocock\nAsk the user\nwhich of these\nonce the user picks\nwant me to\noffer an adr\nopen it for the user\nopen it for them' 'report to the user' -- "$repo_root/skills/$imported_skill"; then
    fail "imported skill $imported_skill still names a removed skill or user step"
  fi
done

for review_workflow in "$repo_root/.agents/skills/emi-dev-machines/workflows/mr-review-loop.md" "$repo_root/.agents/skills/emi-dev-machines/workflows/system-mr-review.md"; do
  matches -Fi 'read-only' 'Read-only' 'read and write' -- "$review_workflow" >/dev/null || fail "reviewers must remain read-only"
  literal 'Do not create, update, or remove worktrees' "$review_workflow" ||
    fail "reviewers must not manage worktrees"
  matches -Fi 'do not checkout, reset, or edit files' 'Do not checkout, reset, or edit files' 'Do not edit files' -- "$review_workflow" >/dev/null ||
    fail "reviewers must not change the checkout"
done

review_iterator="$repo_root/.agents/skills/emi-dev-machines/workflows/mr-review-loop.md"
literal 'fresh independent reviewer' "$review_iterator" ||
  fail "missing fresh-reviewer iterator contract"
literal 'at most 5 review iterations per design' "$review_iterator" ||
  fail "missing bounded review-iteration limit"
literal 'at most 3 redesigns per round' "$review_iterator" ||
  fail "missing bounded redesign limit"
literal 'at most 3 narrowings' "$review_iterator" ||
  fail "missing bounded narrowing limit"
literal 'would undo an earlier fix' "$review_iterator" ||
  fail "missing flip-flop rule for unclear requirements"
literal '## Staleness cleanup' "$review_iterator" ||
  fail "missing end-of-loop staleness cleanup"
literal 'Only issues are actionable' "$review_iterator" ||
  fail "missing issue threshold for the review loop"
# Match whole verdicts because one name contains the other (B0043).
matches -Fw ACTIONABLE_FEEDBACK ACTIONABLE_FEEDBACK NO_ACTIONABLE_FEEDBACK -- "$review_iterator" >/dev/null ||
  fail "missing actionable-review verdict"
matches -Fw NO_ACTIONABLE_FEEDBACK NO_ACTIONABLE_FEEDBACK ACTIONABLE_FEEDBACK -- "$review_iterator" >/dev/null ||
  fail "missing clean-review verdict"

# The one place allowed to spell platform-specific stat flags must still cover
# both userlands, since the installer tests read file modes on all of them.
literal "stat -f '%Lp'" "$repo_root/scripts/lib/common.sh" ||
  fail "file_mode is missing the BSD branch"
literal "stat -c '%a'" "$repo_root/scripts/lib/common.sh" ||
  fail "file_mode is missing the GNU and busybox branch"

literal 'approval_policy = "on-request"' "$repo_root/scripts/lib/common.sh" ||
  fail "missing Codex approval default"
literal 'sandbox_mode = "workspace-write"' "$repo_root/scripts/lib/common.sh" ||
  fail "missing Codex sandbox default"
# D0032: Node comes from fnm on both platforms. Ubuntu's fnm is a release zip
# pinned by SHA-256 per architecture, not a system package repository with
# sudo; macOS's fnm comes from Homebrew, and nvm is gone.

if matches -Ei 'nodesource|sudo [^ ]*npm' $'NodeSource\nsudo npm' 'fnm install' -- "$repo_root/scripts/install.sh"; then
  fail "the Ubuntu installer must install Node with fnm, not NodeSource or sudo npm"
fi
literal 'brew install fnm' "$repo_root/scripts/install-macos.sh" ||
  fail "the macOS installer must install fnm with Homebrew"
if matches -Ei 'nvm' 'nvm use' 'fnm use' -- "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh" \
  "$repo_root/scripts/lib/common.sh" "$repo_root/shell/bashrc.custom" "$repo_root/shell/zshrc.custom"; then
  fail "the installers and shell entrypoints must not install or load nvm"
fi
matches -E '^NODE_MAJOR="[0-9]+"$' 'NODE_MAJOR="26"' 'NODE_MAJOR="26.0"' -- "$repo_root/scripts/lib/common.sh" >/dev/null ||
  fail "scripts/lib/common.sh must name the Node major line fnm installs"
# D0034: macOS uses auto permission mode through its settings overlay, while
# the shared seed keeps bypass mode for Ubuntu.
literal '"defaultMode": "auto"' "$repo_root/claude/config/settings.macos.json" ||
  fail "the macOS settings overlay must set auto permission mode"
literal '"defaultMode": "bypassPermissions"' "$repo_root/claude/config/settings.json" ||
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
if matches -E 'READ_ONLY_(REPO|COMMIT)=|install_read_only_cli|install_gitlab_mr_config|install_github_pr_config' $'READ_ONLY_REPO=\nREAD_ONLY_COMMIT=\ninstall_read_only_cli\ninstall_gitlab_mr_config\ninstall_github_pr_config' 'install_config' -- \
  "$repo_root/scripts/lib/common.sh" "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh"; then
  fail "the read-only CLIs and the gitlab-mr and github-pr configs were removed"
fi

# The BWS workflow lives in the bws-agent project. It is either not pinned yet
# (both values empty, local checkout) or pinned to a repository and a full
# commit.
matches -E '^BWS_AGENT_COMMIT="([0-9a-f]{40})?"$' $'BWS_AGENT_COMMIT=""\nBWS_AGENT_COMMIT="0123456789abcdef0123456789abcdef01234567"' 'BWS_AGENT_COMMIT="0123456"' -- "$repo_root/scripts/lib/common.sh" >/dev/null ||
  fail "bws-agent must be unpinned or pinned to a full commit"
paired_source() {
  awk '
    /^BWS_AGENT_REPO=".*"$/ { repo = ($0 != "BWS_AGENT_REPO=\"\"") }
    /^BWS_AGENT_COMMIT=".*"$/ { pin = ($0 != "BWS_AGENT_COMMIT=\"\"") }
    END { exit !(repo == pin) }
  '
}
repo_example='BWS_AGENT_REPO="org/tool"'
checked_read "$repo_example"$'\nBWS_AGENT_COMMIT="0123456789abcdef0123456789abcdef01234567"' \
  "$repo_example"$'\nBWS_AGENT_COMMIT=""' '' -- paired_source < "$repo_root/scripts/lib/common.sh" ||
  fail "set BWS_AGENT_REPO and BWS_AGENT_COMMIT together"
for moved_asset in bin/bws-secret-run bin/project-devctl claude/hooks/bws-guard.mjs \
  skills/bws-env tests/bws-secret-run.test.mjs; do
  [[ ! -e "$repo_root/$moved_asset" ]] ||
    fail "$moved_asset belongs in the bws-agent project, not this bootstrap"
done
for prerequisite_file in "${prerequisite_files[@]}"; do
  if matches -E 'BWS_VERSION=|install_bws|seed_bws_env' $'BWS_VERSION=\ninstall_bws\nseed_bws_env' 'install_go' -- "$repo_root/$prerequisite_file"; then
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
  # AGENTS.md "Decision And Bug Records" explains why we run the in-tree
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
      literal '"decision":"forbidden"' - ||
      fail "Codex rules must forbid $forbidden"
  done
  if codex execpolicy check --rules "$codex_rules" -- npm run build |
    literal '"decision"' -; then
    fail "Codex rules must allow npm run build"
  fi
else
  printf 'skipping Codex rules check: codex is not installed\n'
fi

if matches -E '[[:blank:]]+$' 'word ' 'word' --tracked; then
  fail "tracked files contain trailing whitespace"
fi

git -C "$repo_root" diff --check
git -C "$repo_root" diff --check --cached

# The PR diff decides whether behavior changed. A path alone cannot show it.
printf '%s\n' 'Installer watch: if installer behavior or the set of installed files changed, run ./scripts/watch-install.sh on the committed tip before publishing. See .agents/skills/emi-dev-machines/rules/verification.md "Installer watch".' || true
printf 'emi-dev-machines checks passed.\n'
