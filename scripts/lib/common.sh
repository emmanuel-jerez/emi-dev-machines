#!/usr/bin/env bash
# Platform-neutral emi-dev-machines installer helpers.
#
# Sourced by scripts/install.sh (Ubuntu) and scripts/install-macos.sh (macOS).
# Anything that needs apt, brew, or another platform package manager belongs in
# the platform entrypoint instead of this file.
#
# Every function here must behave identically on GNU, busybox, and BSD
# userland, because ./scripts/check.sh runs the installer tests on Ubuntu, on
# Alpine, and on macOS. In particular: no `sed -i`, no `stat -c`, no
# unguarded `sha256sum`, and no multi-line `awk -v` value. Use `file_mode`,
# temporary-file rewrites, the platform checksum tool, and `ENVIRON` instead.
#
# The sourcing script must define `repo_root` and `timestamp` first.

: "${repo_root:?scripts/lib/common.sh requires repo_root}"
: "${timestamp:?scripts/lib/common.sh requires timestamp}"

# The BWS workflow (the bws CLI, bws-secret-run, the bws guard hook, and the
# bws-env skill) lives in the bws-agent project. Set the
# repository and a full commit together once bws-agent is published. While both
# are empty, the installer uses a local checkout; see install_bws_agent.
BWS_AGENT_REPO=""
BWS_AGENT_COMMIT=""

# The Python minor version uv installs on both platforms. uv picks the newest
# patch release it knows and verifies the download against checksums built into
# uv. It is not made the default `python3`: the system interpreter keeps that
# name, and projects select a version with `uv python pin` or `.python-version`.
UV_PYTHON_VERSION="3.14"

# The Node major line fnm installs on both platforms (D0032). Every full run
# installs the newest release of this line and makes it fnm's default.
NODE_MAJOR="26"

# pnpm's standalone executable for one release: the same GitHub release archive
# pnpm's own installer (get.pnpm.io/install.sh) unpacks. It needs no Node.js.
# Bump the version and all four hashes in install_pnpm together; the release's
# GitHub page lists each asset's SHA-256.
PNPM_STANDALONE_VERSION="12.18.0"

# BSD `stat` spells the permission bits `-f '%Lp'`; GNU and busybox spell them
# `-c '%a'`. GNU `stat -f` means `--file-system`, so this must branch on the
# kernel rather than probing.
file_mode() {
  local path="$1"

  case "$(uname -s)" in
    Darwin|*BSD)
      stat -f '%Lp' "$path"
      ;;
    *)
      stat -c '%a' "$path"
      ;;
  esac
}

validate_repository() {
  local required_path
  local required_paths=(
    "$repo_root/AGENTS.md"
    "$repo_root/CLAUDE.md"
    "$repo_root/.agents/skills/emi-dev-machines/SKILL.md"
    "$repo_root/.agents/skills/emi-dev-machines/rules/git.md"
    "$repo_root/.agents/skills/emi-dev-machines/rules/security-env.md"
    "$repo_root/.agents/skills/emi-dev-machines/rules/docs.md"
    "$repo_root/.agents/skills/emi-dev-machines/rules/verification.md"
    "$repo_root/skills/find-docs/SKILL.md"
    "$repo_root/claude/config/settings.json"
    "$repo_root/claude/config/settings.macos.json"
    "$repo_root/claude/config/CLAUDE.md"
    "$repo_root/agents/config/AGENTS.md"
    "$repo_root/hooks/git-guard.mjs"
    "$repo_root/hooks/npm-guard.mjs"
    "$repo_root/codex/rules/pnpm-only.rules"
    "$repo_root/scripts/check.sh"
    "$repo_root/scripts/install.sh"
    "$repo_root/scripts/install-macos.sh"
    "$repo_root/scripts/prerequisites.sh"
    "$repo_root/scripts/prerequisites-macos.sh"
    "$repo_root/scripts/lib/common.sh"
    "$repo_root/shell/common.sh"
    "$repo_root/shell/bashrc.custom"
    "$repo_root/shell/zshrc.custom"
    "$repo_root/shell/profile.custom"
  )

  # Check the entry's pointers too. A missing topic is invisible to the install glob.
  local guide
  while IFS= read -r guide; do
    required_paths+=("$repo_root/agents/config/${guide##*/}")
  done < <(grep -oE '~/\.agents/[[:alnum:]_.-]+\.md' "$repo_root/agents/config/AGENTS.md")

  for required_path in "${required_paths[@]}"; do
    if [[ ! -f "$required_path" ]]; then
      printf 'Required bootstrap asset is missing: %s\n' "$required_path" >&2
      return 1
    fi
  done

  if [[ -e "$repo_root/cursor" ]]; then
    printf 'Cursor assets are unsupported and must not be present in this bootstrap.\n' >&2
    return 1
  fi

  if grep -Eq '(^|[^[:alnum:]_])(npm|npx)([^[:alnum:]_]|$)' "$repo_root/skills/find-docs/SKILL.md"; then
    printf 'The bundled find-docs skill must use pnpm, not npm or npx.\n' >&2
    return 1
  fi
}

backup_if_exists() {
  local path="$1"
  local backup_path="$path.backup-$timestamp"
  local counter=1

  last_backup_path=""
  if [[ -e "$path" || -L "$path" ]]; then
    while [[ -e "$backup_path" || -L "$backup_path" ]]; do
      backup_path="$path.backup-$timestamp-$counter"
      counter=$((counter + 1))
    done
    cp -a "$path" "$backup_path" || return 1
    last_backup_path="$backup_path"
  fi
}

copy_file() {
  local source="$1"
  local destination="$2"
  mkdir -p "$(dirname "$destination")"
  if [[ -f "$destination" ]] && cmp -s "$source" "$destination"; then
    return 0
  fi
  backup_if_exists "$destination"
  cp "$source" "$destination"
}

# Skill roots are scanned one level deep by both clients, so a sibling
# `<name>.backup-<timestamp>` directory would be loaded as a duplicate skill.
# Back skill directories up outside the scanned root instead.
copy_skill_dir() {
  local source="$1"
  local destination="$2"
  local backup_root="$3"
  local backup_path
  local counter=1

  mkdir -p "$(dirname "$destination")"
  if [[ -d "$destination" ]] && diff -qr "$source" "$destination" >/dev/null; then
    return 0
  fi

  if [[ -e "$destination" || -L "$destination" ]]; then
    mkdir -p "$backup_root"
    backup_path="$backup_root/$(basename "$destination").backup-$timestamp"
    while [[ -e "$backup_path" || -L "$backup_path" ]]; do
      backup_path="$backup_root/$(basename "$destination").backup-$timestamp-$counter"
      counter=$((counter + 1))
    done
    cp -a "$destination" "$backup_path"
  fi

  rm -rf -- "$destination"
  cp -R "$source" "$destination"
}

install_agent_skills() {
  local skill_dir
  local skill_name

  mkdir -p "$HOME/.codex/skills" "$HOME/.claude/skills"
  for skill_dir in "$repo_root"/skills/*; do
    [[ -d "$skill_dir" ]] || continue
    skill_name="$(basename "$skill_dir")"
    copy_skill_dir "$skill_dir" "$HOME/.codex/skills/$skill_name" \
      "$HOME/.codex/skills-backup"
    copy_skill_dir "$skill_dir" "$HOME/.claude/skills/$skill_name" \
      "$HOME/.claude/skills-backup"
  done
}

# Copy the shared guards for Claude Code. The settings seed enables both.
install_claude_hooks() {
  local hook_file

  mkdir -p "$HOME/.claude/hooks"
  for hook_file in "$repo_root"/hooks/*.mjs; do
    case "$hook_file" in
      *.test.mjs) continue ;;
    esac
    copy_file "$hook_file" "$HOME/.claude/hooks/$(basename "$hook_file")"
  done
  copy_file "$repo_root/claude/hooks/README.md" "$HOME/.claude/hooks/README.md"
}

prepend_path() {
  local path="$1"

  case ":$PATH:" in
    *":$path:"*) ;;
    *) export PATH="$path:$PATH" ;;
  esac
}

install_codex_config() {
  local config_file="$HOME/.codex/config.toml"
  local temp_file mode

  mkdir -p "$HOME/.codex"
  if [[ -L "$config_file" ]] ||
    [[ -e "$config_file" && ! -f "$config_file" ]]; then
    return 0
  fi

  if [[ -f "$config_file" ]]; then
    # This line editor is deliberately not a TOML parser. Reject unsupported
    # syntax anywhere in the file before creating a temporary file or backup;
    # in particular, table-looking text inside multiline strings, multiline
    # containers, or a leading UTF-8 BOM can mislead line-based scope tracking.
    if ! LC_ALL=C awk '
      NR == 1 && /^\357\273\277/ { exit 1 }
      /"""|\047\047\047/ { exit 1 }
      /["\047](model_verbosity|features|memories|omit_skill_descriptions)["\047]/ { exit 1 }
      {
        stripped = $0
        gsub(/"([^"\\]|\\.)*"|\047[^\047]*\047/, "", stripped)
        sub(/#.*/, "", stripped)
        n = length(stripped)
        for (i = 1; i <= n; i++) {
          c = substr(stripped, i, 1)
          if (c == "{") brace_depth++
          else if (c == "}") {
            brace_depth--
            if (brace_depth < 0) exit 1
          } else if (c == "[") bracket_depth++
          else if (c == "]") {
            bracket_depth--
            if (bracket_depth < 0) exit 1
          }
        }
        if (brace_depth != 0 || bracket_depth != 0) exit 1
      }
      /^[[:space:]]*\[/ {
        in_table = 1
        in_features = 0
        if ($0 ~ /^[[:space:]]*\[+[[:space:]]*features([[:space:].]|\]|$)/) {
          if ($0 !~ /^[[:space:]]*\[[[:space:]]*features[[:space:]]*\][[:space:]]*(#.*)?$/) exit 1
          if (seen_features || seen_dotted) exit 1
          in_features = 1
          seen_features = 1
        }
        next
      }
      /^[[:space:]]*features[[:space:]]*[.=]/ {
        if (in_table) exit 1
        if ($0 ~ /^[[:space:]]*features[[:space:]]*\.[[:space:]]*memories[[:space:]]*=[[:space:]]*(true|false)[[:space:]]*(#.*)?$/) {
          if (seen_dotted_memories) exit 1
          seen_dotted_memories = 1
          seen_dotted = 1
        } else if ($0 ~ /^[[:space:]]*features[[:space:]]*\.[[:space:]]*omit_skill_descriptions[[:space:]]*=[[:space:]]*(true|false)[[:space:]]*(#.*)?$/) {
          if (seen_dotted_omit) exit 1
          seen_dotted_omit = 1
          seen_dotted = 1
        } else {
          exit 1
        }
      }
      in_features && $0 !~ /^[[:space:]]*(#.*)?$/ {
        if ($0 !~ /^[[:space:]]*[A-Za-z0-9_-]+[[:space:]]*=[[:space:]]*(true|false)[[:space:]]*(#.*)?$/) exit 1
        key = $0
        sub(/^[[:space:]]*/, "", key)
        sub(/[[:space:]]*=.*/, "", key)
        if (seen_feature_key[key]++) exit 1
      }
      /^[[:space:]]*model_verbosity[[:space:]]*=/ {
        if ($0 !~ /^[[:space:]]*model_verbosity[[:space:]]*=[[:space:]]*("([^"\\]|\\.)*"|\047[^\047]*\047)[[:space:]]*(#.*)?$/) exit 1
        if (!in_table && seen_root_verbosity++) exit 1
      }
    ' "$config_file"; then
      printf 'Warning: leaving %s unchanged: unsupported TOML syntax; managed keys were not applied.\n' "$config_file" >&2
      return 0
    fi
    mode="$(file_mode "$config_file")"
    temp_file="$(mktemp "$config_file.tmp.XXXXXX")"
    # Only top-level model_verbosity (removed so Codex uses its default),
    # features.memories, and features.omit_skill_descriptions are managed on
    # reinstall. Track table scope so similarly named keys in other tables
    # remain user-owned, and track actual edits so semantic no-ops (including
    # files without a trailing newline) stay untouched without a backup.
    local awk_status=0
    LC_ALL=C awk '
      function flush_features() {
        if (in_features) {
          if (!seen_memories) {
            print "memories = false"
            seen_memories = 1
            changed = 1
          }
          if (!seen_omit) {
            print "omit_skill_descriptions = false"
            seen_omit = 1
            changed = 1
          }
        }
      }
      function flush_dotted() {
        if (seen_dotted) {
          if (!seen_dotted_memories) {
            print "features.memories = false"
            seen_dotted_memories = 1
            printed = 1
            changed = 1
          }
          if (!seen_dotted_omit) {
            print "features.omit_skill_descriptions = false"
            seen_dotted_omit = 1
            printed = 1
            changed = 1
          }
        }
      }
      /^[[:space:]]*\[/ {
        if (!in_table) flush_dotted()
        flush_features()
        in_table = 1
        in_features = ($0 ~ /^[[:space:]]*\[[[:space:]]*features[[:space:]]*\][[:space:]]*(#.*)?$/)
        if (in_features) seen_features = 1
      }
      !in_table && /^[[:space:]]*model_verbosity[[:space:]]*=/ {
        changed = 1
        next
      }
      !in_table && /^[[:space:]]*features[[:space:]]*\.[[:space:]]*memories[[:space:]]*=/ {
        if ($0 ~ /^[[:space:]]*features[[:space:]]*\.[[:space:]]*memories[[:space:]]*=[[:space:]]*true([[:space:]]*(#.*)?)?$/) {
          sub(/=[[:space:]]*true/, "= false")
          changed = 1
        }
        seen_dotted = 1
        seen_dotted_memories = 1
      }
      !in_table && /^[[:space:]]*features[[:space:]]*\.[[:space:]]*omit_skill_descriptions[[:space:]]*=/ {
        if ($0 ~ /^[[:space:]]*features[[:space:]]*\.[[:space:]]*omit_skill_descriptions[[:space:]]*=[[:space:]]*true([[:space:]]*(#.*)?)?$/) {
          sub(/=[[:space:]]*true/, "= false")
          changed = 1
        }
        seen_dotted = 1
        seen_dotted_omit = 1
      }
      in_features && /^[[:space:]]*memories[[:space:]]*=/ {
        if ($0 ~ /^[[:space:]]*memories[[:space:]]*=[[:space:]]*true([[:space:]]*(#.*)?)?$/) {
          sub(/=[[:space:]]*true/, "= false")
          changed = 1
        }
        seen_memories = 1
      }
      in_features && /^[[:space:]]*omit_skill_descriptions[[:space:]]*=/ {
        if ($0 ~ /^[[:space:]]*omit_skill_descriptions[[:space:]]*=[[:space:]]*true([[:space:]]*(#.*)?)?$/) {
          sub(/=[[:space:]]*true/, "= false")
          changed = 1
        }
        seen_omit = 1
      }
      {
        print
        printed = 1
      }
      END {
        if (!in_table) flush_dotted()
        flush_features()
        if (!seen_features && !seen_dotted) {
          printf "%s[features]\nmemories = false\nomit_skill_descriptions = false\n", (printed ? "\n" : "")
          changed = 1
        }
        if (!changed) exit 10
      }
    ' "$config_file" > "$temp_file" || awk_status=$?
    if [[ "$awk_status" -eq 10 ]]; then
      rm -f "$temp_file"
      return 0
    fi
    if [[ "$awk_status" -ne 0 ]]; then
      rm -f "$temp_file"
      return 1
    fi
    if cmp -s "$config_file" "$temp_file"; then
      rm -f "$temp_file"
      return 0
    fi
    if ! backup_if_exists "$config_file" ||
      ! chmod "$mode" "$temp_file" || ! mv "$temp_file" "$config_file"; then
      rm -f "$temp_file"
      return 1
    fi
    return 0
  fi

  install -m 600 /dev/null "$config_file"
  {
    printf 'model_reasoning_effort = "medium"\n'
    printf 'approval_policy = "on-request"\n'
    printf 'sandbox_mode = "workspace-write"\n'
    printf '\n'
    printf '[features]\n'
    printf 'memories = false\n'
    printf 'omit_skill_descriptions = false\n'
    printf '\n'
    printf '[agents]\n'
    printf 'max_concurrent_threads_per_session = 3\n'
    printf '\n'
    printf '[sandbox_workspace_write]\n'
    printf 'network_access = false\n'
    printf '\n'
    printf '[notice]\n'
    printf 'fast_default_opt_out = true\n'
  } > "$config_file"
}

# git_guard_enabled FILE GUARD: whether FILE, a Claude Code settings or Codex
# hooks file, runs GUARD before shell commands. Anything it cannot tell counts
# as not enabled, which costs at most a second run of the guard.
git_guard_enabled() {
  node - "$1" "$2" <<'NODE'
const fs = require('node:fs');
const os = require('node:os');
try {
  const [file, guard] = process.argv.slice(2);
  const config = JSON.parse(fs.readFileSync(file, 'utf8'));
  const only = (object, keys) => Object.keys(object).every(key => keys.includes(key));
  const commands = [guard, guard.replace(os.homedir(), '$HOME')].map(path => `node "${path}"`);
  const enabled = !(file.endsWith('settings.json') && config.disableAllHooks === true) && config.hooks.PreToolUse.some(group =>
    ['Bash', '^Bash$', '*', '', undefined].includes(group?.matcher) && Array.isArray(group?.hooks) &&
    only(group, ['matcher', 'hooks']) &&
    group.hooks.some(hook => hook?.type === 'command' && commands.includes(hook.command) &&
      only(hook, ['type', 'command', 'timeout', 'statusMessage'])));
  process.exitCode = enabled ? 0 : 1;
} catch {
  // Do not print parser errors, which may contain private settings content.
  process.exitCode = 1;
}
NODE
}

# The npm and Git guards are the only hooks this bootstrap enables machine-wide
# (D0035). Codex runs a new or changed user-level hook only after the user
# trusts it with /hooks, so seeding the file never runs code nobody reviewed. An
# existing hooks.json is user-owned: it gains only a missing Git guard, last, so
# the trust Codex records for each hook by position still matches.
install_codex_hooks() {
  local hooks_file="$HOME/.codex/hooks.json"
  local npm_guard="$HOME/.codex/hooks/npm-guard.mjs"
  local git_guard="$HOME/.codex/hooks/git-guard.mjs"
  local guard separator=''
  local temp_file mode

  mkdir -p "$HOME/.codex/hooks"
  copy_file "$repo_root/hooks/npm-guard.mjs" "$npm_guard"
  copy_file "$repo_root/hooks/git-guard.mjs" "$git_guard"

  if [[ ! -e "$hooks_file" && ! -L "$hooks_file" ]]; then
    install -m 600 /dev/null "$hooks_file"
    {
      printf '{\n'
      printf '  "hooks": {\n'
      printf '    "PreToolUse": [\n'
      for guard in "$npm_guard" "$git_guard"; do
        printf '%s' "$separator"
        printf '      {\n'
        printf '        "matcher": "^Bash$",\n'
        printf '        "hooks": [\n'
        printf '          {\n'
        printf '            "type": "command",\n'
        printf '            "command": "node \\"%s\\""\n' "$guard"
        printf '          }\n'
        printf '        ]\n'
        printf '      }'
        separator=$',\n'
      done
      printf '\n    ]\n'
      printf '  }\n'
      printf '}\n'
    } > "$hooks_file"
    return 0
  fi

  if [[ -L "$hooks_file" || ! -f "$hooks_file" ]]; then
    return 0
  fi
  if ! command -v node >/dev/null 2>&1; then
    printf 'Warning: leaving %s unchanged: node is unavailable.\n' "$hooks_file" >&2
    return 0
  fi
  if git_guard_enabled "$hooks_file" "$git_guard"; then
    return 0
  fi
  mode="$(file_mode "$hooks_file")"
  temp_file="$(mktemp "$hooks_file.tmp.XXXXXX")"
  if ! node - "$hooks_file" "$git_guard" > "$temp_file" <<'NODE'
const fs = require('node:fs');
const isObject = value => value !== null && typeof value === 'object' && !Array.isArray(value);
try {
  const config = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  if (!isObject(config)) throw new Error('hooks must be an object');
  const hooks = config.hooks ?? {};
  if (!isObject(hooks)) throw new Error('hooks must be an object');
  const groups = hooks.PreToolUse ?? [];
  if (!Array.isArray(groups)) throw new Error('PreToolUse must be an array');
  const group = {
    matcher: '^Bash$',
    hooks: [{ type: 'command', command: `node "${process.argv[3]}"` }],
  };
  const merged = { ...config, hooks: { ...hooks, PreToolUse: [...groups, group] } };
  process.stdout.write(JSON.stringify(merged, null, 2) + '\n');
} catch {
  // Do not print parser errors, which may contain private settings content.
  process.exitCode = 1;
}
NODE
  then
    rm -f "$temp_file"
    printf 'Warning: leaving %s unchanged: could not add the Git guard.\n' "$hooks_file" >&2
    return 0
  fi
  if ! backup_if_exists "$hooks_file" ||
    ! chmod "$mode" "$temp_file" || ! mv "$temp_file" "$hooks_file"; then
    rm -f "$temp_file"
    return 1
  fi
}

# Claude Code and Codex run a command unguarded when a guard is missing or its
# hook is off, so say so during an install instead of leaving it unseen.
check_git_guard_enabled() {
  local client config_file guard

  if ! command -v node >/dev/null 2>&1; then
    printf 'Warning: the Git guard cannot run: node is unavailable.\n' >&2
    return 0
  fi
  for client in claude codex; do
    if [[ "$client" == claude ]]; then
      config_file="$HOME/.claude/settings.json"
    else
      config_file="$HOME/.codex/hooks.json"
    fi
    guard="$HOME/.$client/hooks/git-guard.mjs"
    if [[ ! -f "$guard" ]]; then
      printf 'Warning: the Git guard is missing: %s\n' "$guard" >&2
    elif ! git_guard_enabled "$config_file" "$guard"; then
      printf 'Warning: the Git guard is not enabled in %s\n' "$config_file" >&2
    fi
  done
  printf 'If Codex reports hooks that need review, run /hooks in it and trust the guards.\n'
}

# Codex loads every *.rules file in ~/.codex/rules. The file is
# bootstrap-managed and refreshed on every run; a replaced copy is backed up as
# pnpm-only.rules.backup-<timestamp>, which Codex does not load.
install_codex_rules() {
  copy_file "$repo_root/codex/rules/pnpm-only.rules" \
    "$HOME/.codex/rules/pnpm-only.rules"
}

# Merge the shared settings seed into ~/.claude/settings.json: managed values
# win, user-only keys remain. An optional platform overlay, such as macOS's
# auto permission mode (D0034), is merged over the seed first, so its values
# win too. Without an overlay a missing file is a plain copy of the seed; with
# one, the file is written through the same merge, which needs node.
install_claude_settings() {
  local overlay="${1:-}"
  local settings_file="$HOME/.claude/settings.json"
  local temp_file

  mkdir -p "$HOME/.claude"
  if [[ -L "$settings_file" ]] ||
    [[ -e "$settings_file" && ! -f "$settings_file" ]]; then
    return 0
  fi
  if [[ ! -f "$settings_file" && -z "$overlay" ]]; then
    install -m 600 "$repo_root/claude/config/settings.json" "$settings_file"
    return 0
  fi
  if ! command -v node >/dev/null 2>&1; then
    if [[ -f "$settings_file" ]]; then
      printf 'Warning: leaving %s unchanged: node is unavailable.\n' "$settings_file" >&2
    else
      printf 'Warning: did not create %s: node is unavailable.\n' "$settings_file" >&2
    fi
    return 0
  fi

  temp_file="$(mktemp "$settings_file.tmp.XXXXXX")"
  if ! node - "$settings_file" "$repo_root/claude/config/settings.json" ${overlay:+"$overlay"} \
    > "$temp_file" <<'NODE'
const fs = require('node:fs');
const { isDeepStrictEqual } = require('node:util');
const isObject = value => value !== null && typeof value === 'object' && !Array.isArray(value);
function merge(current, seed) {
  if (Array.isArray(current) && Array.isArray(seed)) {
    const result = [...current];
    for (const entry of seed) {
      if (!result.some(existing => isDeepStrictEqual(existing, entry))) result.push(entry);
    }
    return result;
  }
  if (isObject(current) && isObject(seed)) {
    return { ...current, ...Object.fromEntries(Object.entries(seed).map(([key, value]) =>
      [key, merge(Object.hasOwn(current, key) ? current[key] : undefined, value)])) };
  }
  return seed;
}
try {
  const original = fs.existsSync(process.argv[2]) ? fs.readFileSync(process.argv[2], 'utf8') : null;
  const current = original === null ? {} : JSON.parse(original);
  let seed = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
  if (process.argv[4]) seed = merge(seed, JSON.parse(fs.readFileSync(process.argv[4], 'utf8')));
  if (!isObject(current)) throw new Error('settings must be an object');
  const merged = merge(current, seed);
  process.stdout.write(original !== null && isDeepStrictEqual(current, merged) ?
    original : JSON.stringify(merged, null, 2) + '\n');
} catch {
  // Do not print parser errors, which may contain private settings content.
  process.exitCode = 1;
}
NODE
  then
    rm -f "$temp_file"
    printf 'Warning: leaving %s unchanged: could not merge JSON settings.\n' "$settings_file" >&2
    return 0
  fi
  if [[ -f "$settings_file" ]] && cmp -s "$settings_file" "$temp_file"; then
    rm -f "$temp_file"
    return 0
  fi
  if ! backup_if_exists "$settings_file" ||
    ! chmod 600 "$temp_file" || ! mv "$temp_file" "$settings_file"; then
    rm -f "$temp_file"
    return 1
  fi
}

# Refresh the global instructions on full installs, backing up differing files.
# Leave identical files, symlinks (including dangling ones), and non-files alone.
install_instructions_seed() {
  local seed="$1"
  local instructions_file="$2"

  mkdir -p "$(dirname "$instructions_file")" || return 1
  if [[ -L "$instructions_file" ]] ||
    [[ -e "$instructions_file" && ! -f "$instructions_file" ]]; then
    return 0
  fi
  if [[ -f "$instructions_file" ]] &&
    cmp -s "$seed" "$instructions_file"; then
    return 0
  fi

  backup_if_exists "$instructions_file" || return 1
  install -m 644 "$seed" "$instructions_file" || return 1
  if [[ -n "$last_backup_path" ]]; then
    printf 'Replaced %s; backup saved to %s.\n' "$instructions_file" "$last_backup_path" >&2
  fi
}

# Both clients read the shared entry file and follow its topic pointers.
install_agents_instructions() {
  local seed
  for seed in "$repo_root"/agents/config/*.md; do
    install_instructions_seed "$seed" "$HOME/.agents/${seed##*/}" || return 1
  done
}

# Codex reads global instructions only from ~/.codex/AGENTS.md, or from a
# non-empty AGENTS.override.md beside it, and cannot import another file. Link
# that path to the shared file instead of keeping a second copy that drifts. A
# regular file is backed up and replaced; any symlink, live or dangling, and any
# non-file are user-owned and left alone.
install_codex_instructions_link() {
  local link="$HOME/.codex/AGENTS.md"
  local override="$HOME/.codex/AGENTS.override.md"
  local target="$HOME/.agents/AGENTS.md"
  local current temp_dir

  mkdir -p "$HOME/.codex" || return 1
  if [[ -e "$override" || -L "$override" ]]; then
    printf 'Warning: Codex reads %s instead of %s while it exists and is not empty.\n' \
      "$override" "$target" >&2
  fi
  if [[ -L "$link" ]]; then
    current="$(readlink "$link")" || return 1
    if [[ "$current" != "$target" ]]; then
      printf 'Leaving %s unchanged: it links to %s, not %s.\n' "$link" "$current" "$target" >&2
    fi
    return 0
  fi
  if [[ -e "$link" && ! -f "$link" ]]; then
    return 0
  fi

  backup_if_exists "$link" || return 1
  # Stage the link beside its destination so replacing a file is one rename.
  temp_dir="$(mktemp -d "$HOME/.codex/.agents-link.XXXXXX")" || return 1
  if ! ln -s "$target" "$temp_dir/AGENTS.md" || ! mv -f "$temp_dir/AGENTS.md" "$link"; then
    rm -rf -- "$temp_dir"
    return 1
  fi
  rmdir "$temp_dir" || return 1
  if [[ -n "$last_backup_path" ]]; then
    printf 'Replaced %s with a link to %s; backup saved to %s.\n' \
      "$link" "$target" "$last_backup_path" >&2
  fi
}

install_claude_instructions() {
  install_instructions_seed "$repo_root/claude/config/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
}

configure_pnpm_security() {
  local config_dir
  local config_file
  local legacy_file
  local pnpm_major
  local temp_file

  pnpm_major="$(pnpm --version | cut -d. -f1)"
  if [[ "$pnpm_major" -lt 11 ]]; then
    printf 'pnpm 11 or newer is required for supply-chain hardening defaults; found %s\n' "$(pnpm --version)" >&2
    return 1
  fi

  # Ask pnpm which global config file it reads instead of assuming one: it is
  # ~/Library/Preferences/pnpm on macOS, ~/.config/pnpm on Linux, and moves with
  # PNPM_CONFIG_HOME or XDG_CONFIG_HOME (B0027). Run from / so no project's
  # settings apply.
  config_file="$(cd / && pnpm config get globalconfig)" || return 1
  if [[ "$config_file" != /*/config.yaml ]]; then
    printf 'pnpm reported an unexpected global config file: %s\n' "$config_file" >&2
    return 1
  fi
  config_dir="$(dirname "$config_file")"

  # Releases before this check wrote the settings to ~/.config/pnpm on every
  # platform, where pnpm on macOS never reads them. That file may hold user
  # edits, so leave it and say so.
  legacy_file="${XDG_CONFIG_HOME:-$HOME/.config}/pnpm/config.yaml"
  if [[ "$legacy_file" != "$config_file" && -f "$legacy_file" ]]; then
    printf 'Notice: pnpm does not read %s on this machine; its settings file is %s. Move any settings you still want, then remove it.\n' \
      "$legacy_file" "$config_file"
  fi

  mkdir -p "$config_dir"
  touch "$config_file"
  chmod 700 "$config_dir"
  chmod 600 "$config_file"

  # `sed -i` takes an argument on BSD and none on GNU or busybox, so rewrite
  # through a private temporary file to keep one code path on every platform.
  temp_file="$config_file.emi-dev-machines-$timestamp"
  install -m 600 /dev/null "$temp_file"
  grep -Ev '^(minimumReleaseAge|minimumReleaseAgeStrict|blockExoticSubdeps|strictDepBuilds):' \
    "$config_file" >> "$temp_file" || true
  {
    printf 'minimumReleaseAge: 10080\n'
    printf 'minimumReleaseAgeStrict: true\n'
    printf 'blockExoticSubdeps: true\n'
    printf 'strictDepBuilds: true\n'
  } >> "$temp_file"
  mv "$temp_file" "$config_file"
  chmod 600 "$config_file"
}

# Make `git pull` rebase local commits onto the remote branch instead of
# creating a merge commit, matching the rebase-not-merge rule in the shared
# agent instructions. The global Git config is user-owned, so a pull.rebase
# value the user already chose is reported and left alone.
configure_git_rebase() {
  local current

  current="$(git config --global --get pull.rebase || true)"
  if [[ -z "$current" ]]; then
    git config --global pull.rebase true
  elif [[ "$current" != true ]]; then
    printf 'Leaving git pull.rebase=%s as configured; set it to true to rebase on pull.\n' "$current"
  fi
}

# Put pnpm's home and global bin directory on PATH behind ~/.local/bin, in the
# managed shell block's order, so the standalone pnpm, and the commands it
# installs globally, are found by the steps that follow.
prepare_pnpm_path() {
  export PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"
  mkdir -p "$HOME/.local/bin" "$PNPM_HOME/bin"
  prepend_path "$PNPM_HOME"
  prepend_path "$PNPM_HOME/bin"
  prepend_path "$HOME/.local/bin"
}

# Install Codex with pnpm, running the same command as codex-update, so it
# lives in pnpm's global bin directory outside every Node version: switching
# or uninstalling a Node leaves it in place, and codex-update moves this copy
# forward. Its launcher runs whichever `node` is on PATH. Only a codex already
# in pnpm's global bin skips the install; a codex elsewhere on PATH, such as one
# npm put inside a Node version, would vanish with that Node. pnpm runs from /
# so no project's packageManager field or settings apply. The release-age
# override bypasses the saved delay for this one install, which would otherwise
# refuse a Codex release under a week old. Codex ships no install scripts, so
# strictDepBuilds lets it through without an approval.
install_codex() {
  local global_bin

  global_bin="$(cd / && pnpm bin -g)" || return 1
  if [[ -f "$global_bin/codex" && -x "$global_bin/codex" ]]; then
    return 0
  fi
  (cd / && pnpm --config.minimum-release-age=0 add -g @openai/codex@latest)
}

# Earlier releases installed an npm wrapper into ~/.local/bin. Being first on
# PATH, it also refused npm for programs that need it, such as T3 Code's remote
# launcher. Interactive shells and agents are now guarded separately, so remove
# the wrapper, but only when it is byte-for-byte a copy this bootstrap shipped.
# `cksum` is POSIX, so the CRC and size match on GNU, busybox, and BSD.
remove_legacy_npm_wrapper() {
  local wrapper="$HOME/.local/bin/npm"
  local checksum

  [[ -f "$wrapper" ]] || return 0
  checksum="$(cksum < "$wrapper" | awk '{ print $1, $2 }')"
  case "$checksum" in
    '3573043086 1080'|'2557083324 249')
      rm -f -- "$wrapper"
      ;;
    *)
      printf 'Left %s in place: it differs from the npm wrapper earlier releases installed.\n' "$wrapper" >&2
      ;;
  esac
}

# Earlier releases enabled Corepack's pnpm and pnpx shims in ~/.local/bin, which
# the managed shell block puts ahead of $PNPM_HOME/bin, so they would shadow the
# standalone pnpm. Remove each one only while it is still Corepack's own
# symlink; `corepack enable pnpm` recreates them. Anything else stays.
remove_corepack_pnpm_shims() {
  local name shim target

  for name in pnpm pnpx; do
    shim="$HOME/.local/bin/$name"
    if [[ -L "$shim" ]]; then
      target="$(readlink "$shim")"
      case "$target" in
        */corepack/dist/"$name".js)
          rm -f -- "$shim"
          printf 'Removed the Corepack %s shim from %s.\n' "$name" "$HOME/.local/bin"
          continue
          ;;
      esac
    fi
    if [[ "$name" == pnpm && ( -e "$shim" || -L "$shim" ) ]]; then
      printf 'Left %s in place: it is not the Corepack shim earlier releases installed, and it comes before %s on PATH.\n' \
        "$shim" "${PNPM_HOME:-$HOME/.local/share/pnpm}/bin" >&2
    fi
  done
}

# Install pnpm's standalone executable into $PNPM_HOME/bin the way pnpm's own
# installer does: unpack the release archive and run its built-in setup. An
# executable already there is kept, because pnpm-update (`pnpm self-update`)
# moves it forward and this pinned release may be older. The managed shell
# block owns PATH, so setup must not edit rc files.
install_pnpm() (
  set -e
  local pnpm_home="${PNPM_HOME:-$HOME/.local/share/pnpm}"
  local platform architecture checksum actual temp_dir

  if [[ ! -f "$pnpm_home/bin/pnpm" || ! -x "$pnpm_home/bin/pnpm" ]]; then
    case "$(uname -s)" in
      Linux) platform=linux ;;
      Darwin) platform=darwin ;;
      *) printf 'Unsupported pnpm operating system.\n' >&2; return 1 ;;
    esac
    case "$(uname -m)" in
      x86_64|amd64) architecture=x64 ;;
      aarch64|arm64) architecture=arm64 ;;
      *) printf 'Unsupported pnpm architecture.\n' >&2; return 1 ;;
    esac
    platform="$platform-$architecture"
    case "$platform" in
      linux-x64) checksum="3726060e236c0db3e7124c0a5af123c840ba0cb76682149b63ea0baf290017c2" ;;
      linux-arm64) checksum="700bd1aa4028465b80e62b7c5bec8455be60bbafaf53a3262a4ab8e2057712ac" ;;
      darwin-x64) checksum="34cc90fbaa060c458b587fbdb1f3f9477e97e3fd3f8e9ffb2d43ca45c0c9b005" ;;
      darwin-arm64) checksum="9b647f634d7e8f23162c9d3d1d0e0950d1152402ca0f4c331583ed7c75cd3706" ;;
    esac

    temp_dir="$(mktemp -d)" || return 1
    trap 'rm -rf -- "$temp_dir"' EXIT
    trap 'exit 1' HUP INT TERM
    curl --fail --location --proto '=https' --tlsv1.2 \
      --output "$temp_dir/pnpm.tar.gz" \
      "https://github.com/pnpm/pnpm/releases/download/v$PNPM_STANDALONE_VERSION/pnpm-$platform.tar.gz" || return 1
    if [[ "$platform" == darwin-* ]]; then
      actual="$(shasum -a 256 "$temp_dir/pnpm.tar.gz" | awk '{print $1}')"
    else
      actual="$(sha256sum "$temp_dir/pnpm.tar.gz" | awk '{print $1}')"
    fi
    if [[ "$actual" != "$checksum" ]]; then
      printf 'pnpm checksum verification failed for %s.\n' "$platform" >&2
      return 1
    fi
    mkdir "$temp_dir/package" || return 1
    tar -xzf "$temp_dir/pnpm.tar.gz" -C "$temp_dir/package" || return 1
    # Run from the unpacked archive, outside any project. The `pm` prefix forces
    # pnpm's built-in setup even where a project defines a `setup` script.
    (cd "$temp_dir/package" && PNPM_HOME="$pnpm_home" ./pnpm pm setup --force --no-modify-path) || return 1
    if [[ ! -f "$pnpm_home/bin/pnpm" || ! -x "$pnpm_home/bin/pnpm" ]]; then
      printf 'pnpm setup did not install %s.\n' "$pnpm_home/bin/pnpm" >&2
      return 1
    fi
  fi

  remove_corepack_pnpm_shims
)

# Installation and first use must agree before the shell reloads (B0010, B0035).
# Let Bash search PATH for a disk file, ignoring functions. Treat that result
# and the install location alike, including when either path is relative.
installed_tool() {
  local candidate
  for candidate in "$(type -P "$1")" "$2"; do
    if [[ -f "$candidate" && -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

installed_uv() {
  installed_tool uv "$HOME/.local/bin/uv"
}

install_python_runtime() {
  local uv_bin
  uv_bin="$(installed_uv)" || { printf 'Cannot find an executable uv.\n' >&2; return 1; }
  "$uv_bin" python install "$UV_PYTHON_VERSION"
}

# fnm's data directory on Ubuntu, where install_fnm puts the binary and where
# the managed shell block loads it from. macOS installs fnm with Homebrew, which
# puts it on PATH instead.
fnm_install_dir() {
  printf '%s\n' "${FNM_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/fnm}"
}

installed_fnm() {
  installed_tool fnm "$(fnm_install_dir)/fnm"
}

# Node comes from fnm on both platforms (D0032). Every run installs the newest
# Node $NODE_MAJOR release (fnm only warns when it is already installed) and
# points fnm's `default` alias at the newest installed $NODE_MAJOR, replacing
# any earlier default. fnm does not checksum the Node archive it downloads
# (D0033). The rest of the install then runs with that Node first on PATH, as
# the shell block arranges for new shells.
install_node_runtime() {
  local fnm_bin

  fnm_bin="$(installed_fnm)" || { printf 'Cannot find an executable fnm.\n' >&2; return 1; }
  "$fnm_bin" install "$NODE_MAJOR" || return 1
  "$fnm_bin" default "$NODE_MAJOR" || return 1
  node_bin_dir="$("$fnm_bin" exec --using=default -- \
    node -p 'require("node:path").dirname(process.execPath)')" || return 1
  : "${node_bin_dir:?fnm did not report the default Node bin directory}"
  prepend_path "$node_bin_dir"
}

install_local_bin_commands() {
  local command_name

  mkdir -p "$HOME/.local/bin"
  remove_legacy_npm_wrapper
  for command_name in git-proceed agent-records integration-branch suite-slot codex-update pnpm-update machine-update; do
    copy_file "$repo_root/bin/$command_name" "$HOME/.local/bin/$command_name"
    chmod +x "$HOME/.local/bin/$command_name"
  done
}

# bws-agent installs the bws CLI, bws-secret-run, the bws guard hook, and the
# bws-env skill through its own installer. The checkout comes from, in order: BWS_AGENT_DIR when set, the
# pinned repository and commit above when set, and otherwise
# ~/projects/bws-agent. Only the pinned form is reproducible; the local forms
# run whatever that directory holds.
install_bws_agent() (
  local checkout="${BWS_AGENT_DIR:-}"
  local temp_dir="" head_commit phase="locate checkout" status
  trap '
    status=$?
    if [[ "$status" -ne 0 ]]; then
      printf "Failed to install bws-agent during %s.\n" "$phase" >&2
    fi
    if [[ -n "$temp_dir" ]]; then rm -rf -- "$temp_dir"; fi
    exit "$status"
  ' EXIT
  trap 'exit 1' HUP INT TERM

  if [[ -z "$checkout" && -n "$BWS_AGENT_REPO" ]]; then
    temp_dir="$(mktemp -d)" || return 1
    phase="clone"
    git clone --quiet "$BWS_AGENT_REPO" "$temp_dir/source" || return 1
    phase="checkout"
    git -C "$temp_dir/source" checkout --quiet --detach "$BWS_AGENT_COMMIT" || return 1
    phase="commit verification"
    head_commit="$(git -C "$temp_dir/source" rev-parse HEAD)" || return 1
    if [[ "$head_commit" != "$BWS_AGENT_COMMIT" ]]; then
      printf 'Unexpected bws-agent commit: expected %s, got %s\n' \
        "$BWS_AGENT_COMMIT" "$head_commit" >&2
      return 1
    fi
    checkout="$temp_dir/source"
  fi
  if [[ -z "$checkout" ]]; then
    checkout="$HOME/projects/bws-agent"
  fi

  phase="locate checkout"
  if [[ ! -f "$checkout/scripts/install.sh" ]]; then
    printf 'No bws-agent checkout at %s. Clone bws-agent there or set BWS_AGENT_DIR.\n' \
      "$checkout" >&2
    return 1
  fi
  phase="bws-agent install"
  bash "$checkout/scripts/install.sh" || return 1
)

# Both rc snippets are installed on every platform so a machine that switches
# login shells keeps the same commands. Only the platform entrypoint decides
# which rc file gets the guarded source block.
install_shell_files() {
  local shell_file

  mkdir -p "$HOME/.config/emi-dev-machines"
  for shell_file in common.sh bashrc.custom zshrc.custom profile.custom; do
    copy_file "$repo_root/shell/$shell_file" \
      "$HOME/.config/emi-dev-machines/$shell_file"
  done

  # Releases before the rename to Emi Dev Machines installed the shell files
  # here. The directory may hold user edits, so leave it and say so.
  if [[ -d "$HOME/.config/machine-bootstrap" ]]; then
    printf 'Notice: %s is no longer used; shell files now live in %s. Remove it once you have checked it.\n' \
      "$HOME/.config/machine-bootstrap" "$HOME/.config/emi-dev-machines"
  fi
}

shell_rc_source_block() {
  local custom_file="$1"
  printf '# emi-dev-machines custom commands start\n'
  printf 'if [ -f "$HOME/.config/emi-dev-machines/%s" ]; then\n' "$custom_file"
  printf '  . "$HOME/.config/emi-dev-machines/%s"\n' "$custom_file"
  printf 'fi\n'
  printf '# emi-dev-machines custom commands end\n'
}

install_shell_rc_source() {
  local rc_file="$1"
  local custom_file="$2"
  local marker_start="# emi-dev-machines custom commands start"
  # The block releases before the rename wrote. It is migrated in place.
  local legacy_start="# machine-bootstrap custom commands start"
  local legacy_end="# machine-bootstrap custom commands end"
  local block temp_file

  touch "$rc_file"
  if grep -Fq "$marker_start" "$rc_file"; then
    return 0
  fi

  block="$(shell_rc_source_block "$custom_file")"

  if grep -Fxq "$legacy_start" "$rc_file"; then
    if ! grep -Fxq "$legacy_end" "$rc_file"; then
      printf 'Warning: %s has "%s" without its end marker; left unchanged. Fix the block by hand.\n' \
        "$rc_file" "$legacy_start" >&2
      return 0
    fi
    backup_if_exists "$rc_file" || return 1
    temp_file="$(mktemp "$rc_file.XXXXXX")" || return 1
    # Replace the legacy block where it stands. Rewriting through a temporary
    # file and copying back with cat keeps the rc file's inode and mode. The
    # multi-line block goes through the environment, not `awk -v`: macOS awk
    # rejects a newline in a -v value (B0026).
    if ! EMI_DEV_MACHINES_RC_BLOCK="$block" awk -v start="$legacy_start" -v end="$legacy_end" '
      $0 == start && !done { print ENVIRON["EMI_DEV_MACHINES_RC_BLOCK"]; skipping = 1; next }
      skipping { if ($0 == end) { skipping = 0; done = 1 }; next }
      { print }
    ' "$rc_file" > "$temp_file" || ! cat "$temp_file" > "$rc_file"; then
      rm -f -- "$temp_file"
      return 1
    fi
    rm -f -- "$temp_file"
    printf 'Migrated the machine-bootstrap source block in %s to emi-dev-machines; backup at %s\n' \
      "$rc_file" "$last_backup_path"
    return 0
  fi

  backup_if_exists "$rc_file"
  printf '\n%s\n' "$block" >> "$rc_file"
}

# Pins from Anthropic's 2.1.282 manifest. Bump the version and all four hashes
# together: https://downloads.claude.ai/claude-code-releases/2.1.282/manifest.json
install_claude_cli() (
  set -e
  local version="2.1.282"
  local platform architecture checksum actual temp_dir existing launcher_temp_dir=""
  local publication_started=false
  local destination="$HOME/.local/bin/claude"
  local versions_dir="${XDG_DATA_HOME:-$HOME/.local/share}/claude/versions"
  local version_file="$versions_dir/$version"

  # bash's `command -v` also reports a non-executable file on PATH.
  existing="$(command -v claude 2>/dev/null)" || existing=""
  if [[ "$existing" == /* && -f "$existing" && -x "$existing" ]] ||
    [[ -f "$destination" && -x "$destination" ]]; then
    return 0
  fi
  if [[ -e "$destination" || -L "$destination" ]]; then
    printf 'Refusing to replace existing path %s\n' "$destination" >&2
    return 1
  fi

  case "$(uname -s)" in
    Linux) platform=linux ;;
    Darwin) platform=darwin ;;
    *) printf 'Unsupported Claude Code operating system.\n' >&2; return 1 ;;
  esac
  case "$(uname -m)" in
    x86_64|amd64) architecture=x64 ;;
    aarch64|arm64) architecture=arm64 ;;
    *) printf 'Unsupported Claude Code architecture.\n' >&2; return 1 ;;
  esac
  platform="$platform-$architecture"
  case "$platform" in
    linux-x64) checksum="3afe8535c0cc33f0e24f7b25dab7a1727b8b592196f8496a8bc302ba2161eed3" ;;
    linux-arm64) checksum="6764ffc39e9fed425a493ff61ea28506d1ba83996ce81a48d1177dbb393419c9" ;;
    darwin-x64) checksum="5c34b00b5c0f3862b76011015c334e91904c4593afea7a5451e00746ad7934c1" ;;
    darwin-arm64) checksum="fcfd837103965c64de34a6b9b94370d77a347ea71819715a27d5f0ef01775ea4" ;;
  esac

  # Stage on the destination filesystem so publication is a rename. A failed
  # copy must not leave a partial CLI that blocks the next bootstrap attempt.
  if [[ -e "$version_file" || -L "$version_file" ]]; then
    printf 'Refusing to replace existing path %s\n' "$version_file" >&2
    return 1
  fi
  mkdir -p "$HOME/.local/bin" "$versions_dir" || return 1
  temp_dir="$(mktemp -d "$versions_dir/.claude-install.XXXXXX")" || return 1
  trap '
    if [[ "$publication_started" == true ]] &&
      ! { [[ -L "$destination" ]] && [[ "$(readlink "$destination")" == "$version_file" ]]; }; then
      rm -f -- "$version_file"
    fi
    rm -rf -- "$temp_dir"
    if [[ -n "$launcher_temp_dir" ]]; then rm -rf -- "$launcher_temp_dir"; fi
  ' EXIT
  trap 'exit 1' HUP INT TERM
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/claude" \
    "https://downloads.claude.ai/claude-code-releases/$version/$platform/claude" || return 1
  if [[ "$platform" == darwin-* ]]; then
    actual="$(shasum -a 256 "$temp_dir/claude" | awk '{print $1}')"
  else
    actual="$(sha256sum "$temp_dir/claude" | awk '{print $1}')"
  fi
  if [[ "$actual" != "$checksum" ]]; then
    printf 'Claude Code checksum verification failed for %s.\n' "$platform" >&2
    return 1
  fi
  if [[ "$platform" == darwin-* ]]; then
    # codesign reads an unprefixed -R value as a file path.
    codesign --verify --strict --verbose \
      -R '=anchor apple generic and certificate leaf[subject.OU] = "Q6L2SF6YDW"' \
      "$temp_dir/claude" || return 1
  fi
  install -m 755 "$temp_dir/claude" "$temp_dir/installed" || return 1
  # Stage the launcher on its own filesystem too (XDG_DATA_HOME may differ).
  # If publication fails, the EXIT trap removes our newly published version.
  launcher_temp_dir="$(mktemp -d "$HOME/.local/bin/.claude-install.XXXXXX")" || return 1
  ln -s "$version_file" "$launcher_temp_dir/launcher" || return 1
  publication_started=true
  mv "$temp_dir/installed" "$version_file" || return 1
  mv "$launcher_temp_dir/launcher" "$destination"
)
