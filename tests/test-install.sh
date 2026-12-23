#!/usr/bin/env bash
# Installer behavior tests. These run against a temporary HOME and never touch
# the real machine, so they are safe on Ubuntu, on Alpine, and on macOS.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
temp_root="$(mktemp -d)"
# Git reports physical paths. macOS's TMPDIR sits under /var, a symlink to
# /private/var, so resolve it once or path assertions compare two spellings
# of the same directory.
temp_root="$(cd "$temp_root" && pwd -P)"
timestamp="$(date +%Y%m%d%H%M%S)"
real_uname="$(command -v uname)"

cleanup() {
  rm -rf -- "$temp_root"
}
trap cleanup EXIT

fail() {
  printf 'install test failed: %s\n' "$1" >&2
  exit 1
}

assert_line() {
  local expected="$1"
  local file="$2"

  grep -Fxq "$expected" "$file" || fail "missing $expected in $file"
}

export HOME="$temp_root/home"
mkdir -p "$HOME"

# Keep the config locations deterministic no matter how the host is configured.
unset XDG_CONFIG_HOME XDG_DATA_HOME
# An empty FNM_DIR keeps the shell snippets and installer steps away from the
# real user's fnm and its Node versions.
export FNM_DIR="$temp_root/no-fnm"
unset FNM_MULTISHELL_PATH

# shellcheck source=scripts/lib/common.sh
source "$repo_root/scripts/lib/common.sh"

assert_mode() {
  local expected="$1"
  local path="$2"
  local actual

  actual="$(file_mode "$path")"
  [[ "$actual" == "$expected" ]] || fail "expected mode $expected on $path, got $actual"
}

# Validate a guide named by the entry before it exists in the install glob.
(
  checkout="$temp_root/checkout"
  mkdir -p "$checkout/agents/config"
  for asset in "$repo_root"/* "$repo_root/.agents"; do
    [[ "$asset" == "$repo_root/agents" ]] || ln -s "$asset" "$checkout/"
  done
  repo_root="$checkout"
  printf 'Read `~/.agents/new-guide.md`.\n' > "$repo_root/agents/config/AGENTS.md"
  if validate_repository 2>"$temp_root/error"; then fail "accepted a missing shared guide"; fi
  assert_line "Required bootstrap asset is missing: $repo_root/agents/config/new-guide.md" "$temp_root/error"
  touch "$repo_root/agents/config/new-guide.md"
  validate_repository
)

# --- narrow skill-refresh entrypoints ---------------------------------------

for installer in "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh"; do
  check_home="$temp_root/check-$(basename "$installer")"
  HOME="$check_home" "$installer" --check >/dev/null
  [[ ! -e "$check_home/.claude/CLAUDE.md" ]] ||
    fail "$(basename "$installer") --check created Claude instructions"
  [[ ! -e "$check_home/.codex/AGENTS.md" && ! -L "$check_home/.codex/AGENTS.md" ]] ||
    fail "$(basename "$installer") --check created Codex instructions"
  [[ ! -e "$check_home/.agents" ]] ||
    fail "$(basename "$installer") --check created shared agent instructions"

  skills_only_home="$temp_root/skills-only-$(basename "$installer")"
  HOME="$skills_only_home" "$installer" --skills-only >/dev/null

  for skills_root in "$skills_only_home/.codex/skills" "$skills_only_home/.claude/skills"; do
    for skill_dir in "$repo_root"/skills/*; do
      skill_name="$(basename "$skill_dir")"
      diff -r "$skill_dir" "$skills_root/$skill_name" >/dev/null ||
        fail "$(basename "$installer") --skills-only drifted $skill_name in $skills_root"
    done
  done

  [[ ! -e "$skills_only_home/.config" ]] ||
    fail "$(basename "$installer") --skills-only created unrelated configuration"
  [[ ! -e "$skills_only_home/.local" ]] ||
    fail "$(basename "$installer") --skills-only created unrelated commands or package state"
  [[ ! -e "$skills_only_home/.claude/settings.json" ]] ||
    fail "$(basename "$installer") --skills-only created Claude settings"
  [[ ! -e "$skills_only_home/.claude/CLAUDE.md" ]] ||
    fail "$(basename "$installer") --skills-only created Claude instructions"
  [[ ! -e "$skills_only_home/.codex/AGENTS.md" && ! -L "$skills_only_home/.codex/AGENTS.md" ]] ||
    fail "$(basename "$installer") --skills-only created Codex instructions"
  [[ ! -e "$skills_only_home/.agents" ]] ||
    fail "$(basename "$installer") --skills-only created shared agent instructions"
  [[ ! -e "$skills_only_home/.claude/hooks" ]] ||
    fail "$(basename "$installer") --skills-only installed Claude hooks"
done

# Full installation must request the Claude CLI and bws-agent on both
# platforms, and publish Ubuntu's system link after the launcher is installed.
# Stub every host mutation to exercise main without touching the host.
for installer in "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh"; do
  (
    source "$installer"
    installer_trace="$temp_root/installer-trace"
    : > "$installer_trace"
    for step in require_platform require_manual_prerequisites validate_repository \
      install_codex_config install_claude_settings install_agents_instructions \
      install_codex_instructions_link install_claude_instructions \
      install_system_packages install_go install_uv install_python_runtime install_pnpm configure_pnpm_security configure_git_rebase \
      install_homebrew install_homebrew_packages install_fnm install_node_runtime \
      prepare_pnpm_path install_codex install_agent_skills install_claude_hooks \
      install_codex_hooks check_git_guard_enabled install_codex_rules install_local_bin_commands \
      install_shell_integration install_claude_system_link; do
      eval "$step() { printf '%s\n' '$step' >> \"\$installer_trace\"; }"
    done
    settings_overlay=unset
    install_claude_settings() {
      settings_overlay="${1:-}"
      printf 'install_claude_settings\n' >> "$installer_trace"
    }
    cli_requested=false
    install_claude_cli() {
      cli_requested=true
      printf 'install_claude_cli\n' >> "$installer_trace"
    }
    bws_agent_status=0
    install_bws_agent() {
      printf 'install_bws_agent\n' >> "$installer_trace"
      return "$bws_agent_status"
    }
    # Minimal environments may omit USER. Exercise the completion message
    # under nounset even when the developer's shell normally supplies it.
    unset USER
    main > "$temp_root/installer-output"
    assert_line "Installed emi-dev-machines assets for $(id -un)" "$temp_root/installer-output"
    # The Codex link and the Claude import both read the shared file, so it is
    # installed first.
    [[ "$(grep -E '^install_(agents_instructions|codex_instructions_link|claude_instructions)$' "$installer_trace" |
      tr '\n' ' ')" == 'install_agents_instructions install_codex_instructions_link install_claude_instructions ' ]] ||
      fail "$(basename "$installer") must install the shared instructions, then the Codex link, then the Claude instructions"
    [[ "$cli_requested" == true ]] || fail "$(basename "$installer") did not install Claude CLI"
    assert_line install_python_runtime "$installer_trace"
    assert_line configure_git_rebase "$installer_trace"
    if [[ "$installer" == "$repo_root/scripts/install.sh" ]]; then
      [[ "$(awk '/^install_uv$/ { getline; print; exit }' "$installer_trace")" == install_python_runtime ]] ||
        fail 'Ubuntu must install uv immediately before the uv-managed Python'
    elif grep -Fxq install_uv "$installer_trace"; then
      fail 'macOS must install uv with Homebrew, not the standalone installer'
    fi
    [[ "$(awk '/^install_pnpm$/ { getline; print; exit }' "$installer_trace")" == configure_pnpm_security ]] ||
      fail "$(basename "$installer") must install pnpm immediately before configuring it"
    if [[ "$installer" == "$repo_root/scripts/install.sh" ]]; then
      [[ "$(awk '/^install_system_packages$/ { getline; print; exit }' "$installer_trace")" == install_go ]] ||
        fail 'Ubuntu must install Go right after the apt packages'
    elif grep -Fxq install_go "$installer_trace"; then
      fail 'macOS must install Go with Homebrew, not the go.dev archive'
    fi
    # Each platform installs fnm and the default Node, then puts pnpm on PATH,
    # installs and configures it, and only then installs Codex with it, so the
    # hardening defaults apply to that install. Ubuntu downloads fnm itself;
    # macOS gets it with its other Homebrew packages.
    if [[ "$installer" == "$repo_root/scripts/install.sh" ]]; then
      [[ "$(awk '/^install_fnm$/ { getline; print; exit }' "$installer_trace")" == install_node_runtime ]] ||
        fail 'Ubuntu must install fnm immediately before the default Node'
    else
      grep -Fxq install_fnm "$installer_trace" && fail 'macOS must install fnm with Homebrew'
      [[ "$(grep -nFx install_homebrew_packages "$installer_trace" | cut -d: -f1)" -lt \
        "$(grep -nFx install_node_runtime "$installer_trace" | cut -d: -f1)" ]] ||
        fail 'macOS must install its Homebrew packages, fnm among them, before Node'
    fi
    [[ "$(grep -Fx -A 4 install_node_runtime "$installer_trace" | tr '\n' ' ')" == \
      "install_node_runtime prepare_pnpm_path install_pnpm configure_pnpm_security install_codex " ]] ||
      fail "$(basename "$installer") must install Node, then pnpm, then Codex with pnpm"
    # The macOS settings overlay is merged with node, so on macOS the Claude
    # settings come after the default Node; Ubuntu copies or merges them first.
    if [[ "$installer" == "$repo_root/scripts/install-macos.sh" ]]; then
      [[ "$(grep -nFx install_node_runtime "$installer_trace" | cut -d: -f1)" -lt \
        "$(grep -nFx install_claude_settings "$installer_trace" | cut -d: -f1)" ]] ||
        fail 'macOS must merge the Claude settings after installing Node'
      [[ "$settings_overlay" == "$repo_root/claude/config/settings.macos.json" ]] ||
        fail "macOS must merge the macOS settings overlay, not '$settings_overlay'"
    else
      [[ -z "$settings_overlay" ]] || fail "Ubuntu must not merge a settings overlay: $settings_overlay"
    fi
    if [[ "$installer" == "$repo_root/scripts/install.sh" ]]; then
      [[ "$(awk '/^install_claude_cli$/ { getline; print; exit }' "$installer_trace")" == install_claude_system_link ]] ||
        fail 'Ubuntu must publish the system link immediately after installing Claude CLI'
    elif grep -Fxq install_claude_system_link "$installer_trace"; then
      fail 'macOS must not publish a privileged Claude system link'
    fi
    [[ "$(tail -n 1 "$installer_trace")" == install_bws_agent ]] ||
      fail "$(basename "$installer") must install bws-agent last"
    cp "$installer_trace" "$temp_root/installer-success-trace"
    : > "$installer_trace"
    bws_agent_status=1
    if main > "$temp_root/installer-output"; then
      fail "$(basename "$installer") ignored a bws-agent failure"
    fi
    cmp -s "$installer_trace" "$temp_root/installer-success-trace" ||
      fail "$(basename "$installer") skipped other setup before a bws-agent failure"
    if grep -Fq 'Installed emi-dev-machines assets' "$temp_root/installer-output"; then
      fail "$(basename "$installer") reported success after a bws-agent failure"
    fi
    for mode in --check --skills-only; do
      : > "$installer_trace"
      main "$mode" >/dev/null
      if grep -Fxq install_claude_system_link "$installer_trace"; then
        fail "$(basename "$installer") $mode requested the Claude system link"
      fi
    done
  )
done

# Ubuntu exposes the user launcher through a system PATH directory. Fake sudo
# permits only writes to the temporary directory, never privileged host changes.
(
  source "$repo_root/scripts/install.sh"
  export HOME="$temp_root/claude-link home"
  export EMI_DEV_MACHINES_SYSTEM_BIN_DIR="$temp_root/claude-system-bin"
  export CLAUDE_LINK_SUDO_LOG="$temp_root/claude-link-sudo.log"
  stub_dir="$temp_root/claude-link-stubs"
  mkdir -p "$HOME/.local/bin" "$stub_dir"
  cat > "$stub_dir/sudo" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$CLAUDE_LINK_SUDO_LOG"
case "${1:-}" in
  install)
    [[ "$#" == 5 && "$2" == -d && "$3" == -m && "$4" == 755 &&
      "$5" == "$EMI_DEV_MACHINES_SYSTEM_BIN_DIR" ]] || exit 90
    ;;
  ln)
    [[ "$#" == 4 && "$2" == -s && "$3" == "$HOME/.local/bin/claude" &&
      "$4" == "$EMI_DEV_MACHINES_SYSTEM_BIN_DIR/claude" ]] || exit 91
    ;;
  *) exit 92 ;;
esac
exec "$@"
EOF
  chmod 755 "$stub_dir/sudo"
  export PATH="$stub_dir:$EMI_DEV_MACHINES_SYSTEM_BIN_DIR:$PATH"
  : > "$CLAUDE_LINK_SUDO_LOG"
  printf '#!/bin/sh\necho Claude-link-fixture\n' > "$HOME/version-1"
  chmod 755 "$HOME/version-1"
  launcher="$HOME/.local/bin/claude"
  system_claude="$EMI_DEV_MACHINES_SYSTEM_BIN_DIR/claude"
  ln -s "$HOME/version-1" "$launcher"

  install_claude_system_link
  [[ -L "$system_claude" && "$(readlink "$system_claude")" == "$launcher" ]] ||
    fail 'Ubuntu did not link the system command to the user launcher'
  [[ "$(command -v claude)" == "$system_claude" && "$(claude)" == Claude-link-fixture ]] ||
    fail 'Claude is not runnable without adding the user bin directory to PATH'
  assert_mode 755 "$EMI_DEV_MACHINES_SYSTEM_BIN_DIR"
  [[ "$(wc -l < "$CLAUDE_LINK_SUDO_LOG")" -eq 2 ]] ||
    fail 'system link creation did not use sudo for directory and link creation'

  : > "$CLAUDE_LINK_SUDO_LOG"
  install_claude_system_link
  [[ ! -s "$CLAUDE_LINK_SUDO_LOG" && "$(readlink "$system_claude")" == "$launcher" ]] ||
    fail 'an identical system link must be preserved without sudo'

  # The updater may repoint the user launcher; the system link follows it.
  printf '#!/bin/sh\necho Claude-updated-fixture\n' > "$HOME/version-2"
  chmod 755 "$HOME/version-2"
  rm "$launcher"
  ln -s "$HOME/version-2" "$launcher"
  [[ "$(claude)" == Claude-updated-fixture ]] || fail 'system link did not follow an updated launcher'

  rm "$system_claude"
  for existing_path in file symlink dangling directory; do
    case "$existing_path" in
      file)
        printf 'user-owned Claude\n' > "$system_claude"
        chmod 640 "$system_claude"
        ;;
      symlink) ln -s "$HOME/version-1" "$system_claude" ;;
      dangling) ln -s "$HOME/missing" "$system_claude" ;;
      directory)
        mkdir "$system_claude"
        printf 'user-owned directory\n' > "$system_claude/sentinel"
        ;;
    esac
    : > "$CLAUDE_LINK_SUDO_LOG"
    if ! install_claude_system_link > "$temp_root/claude-link-output" 2> "$temp_root/claude-link-error"; then
      fail "existing $existing_path must not fail system link setup"
    fi
    [[ ! -s "$CLAUDE_LINK_SUDO_LOG" ]] || fail "existing $existing_path requested sudo"
    [[ ! -s "$temp_root/claude-link-output" && "$(wc -l < "$temp_root/claude-link-error")" -eq 1 ]] ||
      fail "existing $existing_path must produce a one-line notice on stderr"
    for notice in "$system_claude" 'source ~/.bashrc' '~/.local/bin/claude'; do
      grep -Fq "$notice" "$temp_root/claude-link-error" ||
        fail "existing $existing_path notice omitted $notice"
    done
    case "$existing_path" in
      file)
        [[ -f "$system_claude" && ! -L "$system_claude" ]] || fail 'replaced existing system file'
        assert_line 'user-owned Claude' "$system_claude"
        assert_mode 640 "$system_claude"
        rm "$system_claude"
        ;;
      symlink|dangling)
        if [[ "$existing_path" == symlink ]]; then expected_target="$HOME/version-1"; else expected_target="$HOME/missing"; fi
        [[ -L "$system_claude" && "$(readlink "$system_claude")" == "$expected_target" ]] ||
          fail "changed existing $existing_path"
        rm "$system_claude"
        ;;
      directory)
        [[ -d "$system_claude" && ! -L "$system_claude" && ! -e "$system_claude/claude" && ! -L "$system_claude/claude" ]] ||
          fail 'changed existing system directory'
        assert_line 'user-owned directory' "$system_claude/sentinel"
        rm "$system_claude/sentinel"
        rmdir "$system_claude"
        ;;
    esac
  done

  rm "$launcher"
  rmdir "$EMI_DEV_MACHINES_SYSTEM_BIN_DIR"
  for launcher_state in missing non-executable dangling; do
    case "$launcher_state" in
      non-executable)
        printf 'non-executable Claude\n' > "$launcher"
        chmod 644 "$launcher"
        ;;
      dangling) ln -s "$HOME/missing" "$launcher" ;;
    esac
    : > "$CLAUDE_LINK_SUDO_LOG"
    install_claude_system_link
    [[ ! -s "$CLAUDE_LINK_SUDO_LOG" && ! -e "$EMI_DEV_MACHINES_SYSTEM_BIN_DIR" ]] ||
      fail "a $launcher_state launcher must skip system link setup without sudo"
    if [[ "$launcher_state" != missing ]]; then rm "$launcher"; fi
  done
)


# Exercise the Ubuntu fnm installer with bounded download, checksum, and unzip
# stubs, so the test needs neither the network nor a zip tool.
(
  source "$repo_root/scripts/install.sh"
  export HOME="$temp_root/fnm-home"
  export FNM_DIR="$HOME/.local/share/fnm"
  export FNM_DOWNLOAD_LOG="$temp_root/fnm-download.log"
  mkdir -p "$HOME"
  : > "$FNM_DOWNLOAD_LOG"
  fnm_bin="$FNM_DIR/fnm"
  # Do not depend on whether the host already has fnm installed.
  type() { PATH="${test_fnm_path:+$test_fnm_path:}$FNM_DIR" builtin type "$@"; }
  uname() {
    if [[ "${1:-}" == -m ]]; then printf '%s\n' "$test_arch"; else "$real_uname" "$@"; fi
  }
  curl() {
    printf '%s\n' "${*: -1}" >> "$FNM_DOWNLOAD_LOG"
    [[ "$download_ok" == true ]] || return 1
    while [[ "$1" != --output ]]; do shift; done
    printf 'zip-fixture\n' > "$2"
  }
  sha256sum() { printf '%s  fixture\n' "$test_hash"; }
  unzip() {
    case "$1" in
      -Z1) printf '%s\n' "$test_zip_listing" ;;
      -p) printf '#!/bin/sh\necho fnm-fixture\n' ;;
      *) return 1 ;;
    esac
  }
  assert_no_staging_left() {
    if compgen -G "$FNM_DIR/.fnm-install.*" >/dev/null; then
      fail "$1 left a staging directory"
    fi
  }

  # An existing fnm elsewhere on PATH must prevent a download.
  existing_dir="$temp_root/fnm-existing"
  mkdir -p "$existing_dir"
  printf '#!/bin/sh\necho existing-fnm\n' > "$existing_dir/fnm"
  chmod 755 "$existing_dir/fnm"
  test_fnm_path="$existing_dir"
  download_ok=false
  install_fnm || fail "did not preserve fnm on PATH"
  [[ ! -e "$fnm_bin" && ! -s "$FNM_DOWNLOAD_LOG" ]] || fail "shadowed existing fnm on PATH"
  test_fnm_path=""

  for test_arch in x86_64 aarch64; do
    case "$test_arch" in
      x86_64) test_hash="$FNM_X64_ZIP_SHA256" archive=fnm-linux.zip ;;
      aarch64) test_hash="$FNM_ARM64_ZIP_SHA256" archive=fnm-arm64.zip ;;
    esac
    download_ok=true
    test_zip_listing=fnm
    : > "$FNM_DOWNLOAD_LOG"
    install_fnm || fail "fnm install failed on $test_arch"
    [[ "$("$fnm_bin")" == fnm-fixture ]] || fail "fnm was not installed into $FNM_DIR on $test_arch"
    assert_mode 755 "$fnm_bin"
    assert_line "https://github.com/Schniz/fnm/releases/download/v$FNM_VERSION/$archive" "$FNM_DOWNLOAD_LOG"
    assert_no_staging_left "fnm install on $test_arch"
    rm "$fnm_bin"
  done

  (
    cd "$HOME"
    FNM_DIR=./tools
    install_fnm
    install_node_runtime
    [[ "$node_bin_dir" == fnm-fixture ]] || fail "lost the relative fnm install path"
  )
  test_arch=aarch64
  test_hash="$FNM_ARM64_ZIP_SHA256"
  install_fnm
  download_ok=false
  : > "$FNM_DOWNLOAD_LOG"
  install_fnm || fail "existing fnm installation was not preserved"
  [[ ! -s "$FNM_DOWNLOAD_LOG" ]] || fail "downloaded fnm over an existing installation"
  rm "$fnm_bin"

  if (set -e; install_fnm) 2>/dev/null; then fail "accepted failed fnm download"; fi
  [[ ! -e "$fnm_bin" ]] || fail "failed download installed fnm"
  assert_no_staging_left 'failed fnm download'

  download_ok=true
  test_hash=invalid
  if (set -e; install_fnm) 2>/dev/null; then fail "accepted invalid fnm checksum"; fi
  [[ ! -e "$fnm_bin" ]] || fail "installed an fnm that failed verification"
  assert_no_staging_left 'invalid fnm checksum'
  test_hash="$FNM_ARM64_ZIP_SHA256"

  test_zip_listing=$'fnm\nextra'
  if (set -e; install_fnm) 2>/dev/null; then fail "accepted unexpected fnm archive contents"; fi
  [[ ! -e "$fnm_bin" ]] || fail "installed fnm from an unexpected archive"
  test_zip_listing=fnm

  test_arch=riscv64
  if (set -e; install_fnm) 2>/dev/null; then fail "accepted an unsupported fnm architecture"; fi
  test_arch=aarch64

  printf 'user file\n' > "$fnm_bin"
  chmod 644 "$fnm_bin"
  if (set -e; install_fnm) 2>/dev/null; then fail "replaced a non-executable user file"; fi
  assert_line 'user file' "$fnm_bin"
)

# Both platforms take Node from fnm (D0032). Every run installs the newest
# Node $NODE_MAJOR and points fnm's default at it, replacing an earlier default,
# and the default Node's bin ends up first on PATH for the rest of the install.
for installer in "$repo_root/scripts/install.sh" "$repo_root/scripts/install-macos.sh"; do
(
  source "$installer"
  [[ "$NODE_MAJOR" == 26 ]] || fail "expected Node 26, got NODE_MAJOR=$NODE_MAJOR"
  export HOME="$temp_root/fnm-node-home-$(basename "$installer" .sh)"
  export FNM_DIR="$HOME/.local/share/fnm"
  export FNM_LOG="$temp_root/fnm-node.log"
  export FNM_STATE="$temp_root/fnm-default-$(basename "$installer" .sh)"
  export FNM_NODE_BIN="$FNM_DIR/node-versions/v26.13.1/installation/bin"
  export FNM_FAIL=""
  mkdir -p "$FNM_DIR" "$FNM_NODE_BIN"
  type() { PATH="$FNM_DIR" builtin type "$@"; }
  cat > "$FNM_DIR/fnm" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FNM_LOG"
[[ "$1" == "$FNM_FAIL" ]] && exit 1
case "$*" in
  'install 26') ;;
  'default 26') printf '26\n' > "$FNM_STATE" ;;
  exec*)
    [[ "$(cat "$FNM_STATE" 2>/dev/null)" == 26 && "$2" == --using=default && "$3" == -- && "$4" == node ]] || exit 1
    printf '%s\n' "$FNM_NODE_BIN"
    ;;
  *) exit 1 ;;
esac
EOF
  chmod 755 "$FNM_DIR/fnm"

  : > "$FNM_LOG"
  install_node_runtime
  [[ "$(head -n 2 "$FNM_LOG" | tr '\n' ' ')" == 'install 26 default 26 ' ]] ||
    fail "install_node_runtime must install Node 26, then make it the default: $(cat "$FNM_LOG")"
  [[ "$node_bin_dir" == "$FNM_NODE_BIN" ]] || fail "install_node_runtime reported $node_bin_dir"
  [[ "${PATH%%:*}" == "$FNM_NODE_BIN" ]] || fail "the default Node bin is not first on PATH"

  # An earlier default, such as an older major, moves to the newest Node 26.
  printf '22\n' > "$FNM_STATE"
  : > "$FNM_LOG"
  install_node_runtime
  [[ "$(head -n 2 "$FNM_LOG" | tr '\n' ' ')" == 'install 26 default 26 ' ]] ||
    fail "a second run must install the newest Node 26 and move the default to it"
  [[ "$(cat "$FNM_STATE")" == 26 ]] || fail "the earlier fnm default was kept"

  # A non-executable fnm on PATH is skipped by every installer step that
  # locates fnm, so this step must skip it too and use the installed fnm.
  broken_fnm_dir="$temp_root/fnm-broken-path"
  mkdir -p "$broken_fnm_dir"
  printf 'not a program\n' > "$broken_fnm_dir/fnm"
  chmod 644 "$broken_fnm_dir/fnm"
  type() { PATH="$broken_fnm_dir" builtin type "$@"; }
  : > "$FNM_LOG"
  # Covers part of B0010: install_node_runtime skips a non-executable fnm; no
  # test runs install_fnm with one on PATH.
  install_node_runtime || fail "used a non-executable fnm from PATH"
  [[ "$node_bin_dir" == "$FNM_NODE_BIN" ]] || fail "did not fall back to the installed fnm"

  for FNM_FAIL in install default; do
    if (set -e; install_node_runtime) 2>/dev/null; then fail "accepted a failed fnm $FNM_FAIL"; fi
  done
)
done

# pnpm's home and global bin directory go on PATH behind ~/.local/bin, the
# order the managed shell block uses, so the pnpm steps that follow find the
# standalone pnpm. This needs no Node.
(
  export HOME="$temp_root/pnpm-path-home"
  unset PNPM_HOME node_bin_dir
  mkdir -p "$HOME"
  prepare_pnpm_path
  [[ "$PNPM_HOME" == "$HOME/.local/share/pnpm" ]] || fail "PNPM_HOME defaulted to $PNPM_HOME"
  [[ -d "$PNPM_HOME/bin" && -d "$HOME/.local/bin" ]] || fail "prepare_pnpm_path did not create its directories"
  [[ "$PATH" == "$HOME/.local/bin:$PNPM_HOME/bin:$PNPM_HOME:"* ]] ||
    fail "~/.local/bin, then pnpm's bin, then PNPM_HOME must lead PATH"
)

# Codex is installed with pnpm exactly as codex-update installs it, from / so no
# project applies, and never with npm or sudo. Only a codex in pnpm's global bin
# skips the install; a codex elsewhere on PATH, such as one npm put inside a
# Node version, does not count.
(
  export HOME="$temp_root/codex-install-home"
  export CODEX_INSTALL_LOG="$temp_root/codex-install.log"
  export CODEX_GLOBAL_BIN="$temp_root/codex-install-global-bin"
  stub_dir="$temp_root/codex-install-stubs"
  other_bin="$temp_root/codex-install-other-bin"
  mkdir -p "$HOME" "$stub_dir" "$CODEX_GLOBAL_BIN" "$other_bin"
  cat > "$stub_dir/pnpm" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == "bin -g" ]]; then
  [[ -z "${PNPM_BIN_FAIL:-}" ]] || exit 1
  printf '%s\n' "$CODEX_GLOBAL_BIN"
  exit 0
fi
printf '%s pnpm %s\n' "$PWD" "$*" >> "$CODEX_INSTALL_LOG"
[[ -z "${PNPM_ADD_FAIL:-}" ]]
EOF
  for tool in npm sudo; do
    printf '#!/usr/bin/env bash\nprintf "%%s %%s\\n" %s "$*" >> "$CODEX_INSTALL_LOG"\n' "$tool" > "$stub_dir/$tool"
  done
  printf '#!/bin/sh\nexit 0\n' > "$other_bin/codex"
  chmod 755 "$stub_dir"/* "$other_bin/codex"
  PATH="$stub_dir:$other_bin:$PATH"

  : > "$CODEX_INSTALL_LOG"
  install_codex || fail "install_codex failed"
  assert_line '/ pnpm --config.minimum-release-age=0 add -g @openai/codex@latest' "$CODEX_INSTALL_LOG"
  # Guards B0012: Codex installs with pnpm, never npm.
  [[ "$(wc -l < "$CODEX_INSTALL_LOG")" -eq 1 ]] || fail "install_codex ran more than the pnpm install"
  [[ "$(sed -n 2p "$repo_root/bin/codex-update")" == \
    'exec pnpm --config.minimum-release-age=0 add -g @openai/codex@latest' ]] ||
    fail "install_codex must run the same pnpm command as codex-update"

  # A non-executable codex in pnpm's global bin is not an installed Codex.
  printf 'not a program\n' > "$CODEX_GLOBAL_BIN/codex"
  : > "$CODEX_INSTALL_LOG"
  install_codex || fail "install_codex failed over a non-executable codex"
  [[ "$(wc -l < "$CODEX_INSTALL_LOG")" -eq 1 ]] || fail "skipped Codex over a non-executable codex"

  chmod 755 "$CODEX_GLOBAL_BIN/codex"
  : > "$CODEX_INSTALL_LOG"
  install_codex || fail "install_codex failed with Codex already installed"
  [[ ! -s "$CODEX_INSTALL_LOG" ]] || fail "reinstalled a Codex pnpm already has"

  rm "$CODEX_GLOBAL_BIN/codex"
  if PNPM_ADD_FAIL=1 install_codex 2>/dev/null; then fail "accepted a failed Codex install"; fi
  if PNPM_BIN_FAIL=1 install_codex 2>/dev/null; then fail "ignored a failed pnpm global bin lookup"; fi
)

# Exercise the Ubuntu uv installer with bounded download and checksum stubs.
(
  source "$repo_root/scripts/install.sh"
  export HOME="$temp_root/uv-home"
  export TMPDIR="$temp_root/uv-tmp"
  export UV_INSTALLER_LOG="$temp_root/uv-installer.log"
  mkdir -p "$HOME" "$TMPDIR"
  : > "$UV_INSTALLER_LOG"
  uv_bin="$HOME/.local/bin/uv"
  # Do not depend on whether the host already has uv installed.
  type() { PATH="${test_uv_path:+$test_uv_path:}$HOME/.local/bin" builtin type "$@"; }
  curl() {
    [[ "$*" == *"https://github.com/astral-sh/uv/releases/download/$UV_VERSION/uv-installer.sh" ]] || return 1
    [[ "$download_ok" == true ]] || return 1
    while [[ "$1" != --output ]]; do shift; done
    cat > "$2" <<'FIXTURE'
printf 'dir=%s no-modify-path=%s args=%s\n' "$UV_INSTALL_DIR" "$UV_NO_MODIFY_PATH" "$*" >> "$UV_INSTALLER_LOG"
printf '#!/bin/sh\necho uv-fixture "$@"\n' > "$UV_INSTALL_DIR/uv"
chmod 755 "$UV_INSTALL_DIR/uv"
FIXTURE
  }
  sha256sum() { printf '%s  fixture\n' "$test_hash"; }
  assert_no_temp_left() {
    [[ -z "$(ls -A "$TMPDIR")" ]] || fail "$1 left a temporary directory"
  }

  # An existing uv elsewhere on PATH must prevent a download.
  existing_dir="$temp_root/uv-existing"
  mkdir -p "$existing_dir"
  printf '#!/bin/sh\necho existing-uv\n' > "$existing_dir/uv"
  chmod 755 "$existing_dir/uv"
  test_uv_path="$existing_dir"
  download_ok=false
  install_uv || fail "did not preserve uv on PATH"
  [[ ! -e "$uv_bin" ]] || fail "shadowed existing uv on PATH"
  (
    cd "$temp_root"
    unset -f type
    PATH=uv-existing
    install_uv
    [[ "$(install_python_runtime)" == existing-uv ]] || fail "lost uv on a relative PATH"
  )
  test_uv_path=""

  download_ok=true
  test_hash="$UV_INSTALLER_SHA256"
  install_uv || fail "uv install failed"
  [[ "$("$uv_bin")" == uv-fixture ]] || fail "uv was not installed into ~/.local/bin"
  assert_line "dir=$HOME/.local/bin no-modify-path=1 args=--quiet" "$UV_INSTALLER_LOG"
  assert_no_temp_left 'uv install'
  # The installing shell has not reloaded its profile yet.
  (
    unset -f type
    PATH="$temp_root/empty"
    [[ "$(install_python_runtime)" == "uv-fixture python install $UV_PYTHON_VERSION" ]] ||
      fail "Python setup could not run the uv just installed outside PATH"
  )

  download_ok=false
  : > "$UV_INSTALLER_LOG"
  install_uv || fail "existing uv installation was not preserved"
  [[ ! -s "$UV_INSTALLER_LOG" ]] || fail "reinstalled an existing uv"

  rm "$uv_bin"
  if (set -e; install_uv) 2>/dev/null; then fail "accepted failed uv download"; fi
  [[ ! -e "$uv_bin" && ! -s "$UV_INSTALLER_LOG" ]] || fail "failed download installed uv"
  assert_no_temp_left 'failed uv download'

  download_ok=true
  test_hash=invalid
  if (set -e; install_uv) 2>/dev/null; then fail "accepted invalid uv installer checksum"; fi
  [[ ! -e "$uv_bin" && ! -s "$UV_INSTALLER_LOG" ]] || fail "ran a uv installer that failed verification"
  assert_no_temp_left 'invalid uv checksum'
  test_hash="$UV_INSTALLER_SHA256"

  printf 'user file\n' > "$uv_bin"
  chmod 644 "$uv_bin"
  if (set -e; install_uv) 2>/dev/null; then fail "replaced a non-executable user file"; fi
  assert_line 'user file' "$uv_bin"
  [[ ! -s "$UV_INSTALLER_LOG" ]] || fail "ran the uv installer over a user file"
)

# macOS keeps Homebrew's Go on the latest release unless the user pinned it,
# and installs fnm with Homebrew unless an fnm is already there.
(
  source "$repo_root/scripts/install-macos.sh"
  export HOME="$temp_root/brew-home"
  brew_log="$temp_root/brew.log"
  uv_state=on-path
  path_fnm="$temp_root/brew-test-fnm/fnm"
  mkdir -p "$(dirname "$path_fnm")"
  printf '#!/bin/sh\n' > "$path_fnm"
  chmod 755 "$path_fnm"
  type() {
    case "$2" in
      uv) [[ "$uv_state" == on-path ]] && printf '%s\n' /bin/sh ;;
      fnm) [[ "$fnm_state" == on-path ]] && printf '%s\n' "$path_fnm" ;;
    esac
  }
  brew() {
    case "$*" in
      'list --formula go') [[ "$go_state" != missing ]] ;;
      'list --formula jq') return 0 ;;
      'list --formula uv') return 1 ;;
      'list --formula fnm') [[ "$fnm_state" == formula ]] ;;
      'list --pinned --formula') if [[ "$go_state" == pinned ]]; then printf 'go\n'; fi ;;
      *) printf '%s\n' "$*" >> "$brew_log" ;;
    esac
  }
  fnm_state=on-path
  for go_state in missing installed pinned; do
    : > "$brew_log"
    install_homebrew_packages
    case "$go_state" in
      missing) expected='install go' ;;
      installed) expected='upgrade go' ;;
      pinned) expected='' ;;
    esac
    [[ "$(cat "$brew_log")" == "$expected" ]] ||
      fail "macOS Go with formula $go_state ran: $(cat "$brew_log")"
  done
  go_state=pinned
  for fnm_state in missing formula on-path; do
    : > "$brew_log"
    install_homebrew_packages
    case "$fnm_state" in
      missing) expected='install fnm' ;;
      *) expected='' ;;
    esac
    [[ "$(cat "$brew_log")" == "$expected" ]] ||
      fail "macOS fnm in state $fnm_state ran: $(cat "$brew_log")"
  done
  uv_state=missing
  fnm_state=missing
  export FNM_DIR="$HOME/.local/share/fnm"
  mkdir -p "$HOME/.local/bin/uv" "$FNM_DIR/fnm"
  : > "$brew_log"
  install_homebrew_packages
  assert_line 'install uv' "$brew_log"
  assert_line 'install fnm' "$brew_log"
)

# Exercise the Ubuntu Go installer with bounded download, signature, and sudo
# stubs. The toolchain lands in a temporary parent, never /usr/local.
(
  source "$repo_root/scripts/install.sh"
  export HOME="$temp_root/go-home"
  export TMPDIR="$temp_root/go-tmp"
  export EMI_DEV_MACHINES_GO_PARENT_DIR="$temp_root/go-parent"
  go_log="$temp_root/go-download.log"
  sudo_log="$temp_root/go-sudo.log"
  goroot="$EMI_DEV_MACHINES_GO_PARENT_DIR/go"
  fixture_dir="$temp_root/go-fixture"
  mkdir -p "$HOME" "$TMPDIR" "$fixture_dir"

  for pair in 'go1.27.4 go1.27.3' 'go1.28 go1.27.10' 'go1.28.1 go1.28' \
    'go1.28rc1 go1.27.4' 'go1.28 go1.28rc2' 'go1.28rc2 go1.28rc1' 'go1.27.10 go1.27.9' \
    'go1.28rc1 go1.28beta2' 'go1.28rc10 go1.28rc9' 'go1.28beta1 go1.27.4'; do
    go_version_newer ${pair% *} ${pair#* } || fail "expected ${pair% *} newer than ${pair#* }"
    if go_version_newer ${pair#* } ${pair% *}; then fail "expected ${pair#* } older than ${pair% *}"; fi
  done
  if go_version_newer go1.27.4 go1.27.4; then fail 'a version must not be newer than itself'; fi

  dpkg() { printf 'arm64\n'; }
  sudo() {
    printf '%s\n' "$*" >> "$sudo_log"
    if [[ "$fail_final_move" == true && "$1" == mv && "$2" == */.go-install.*/go ]]; then
      return 1
    fi
    "$@"
  }
  fail_final_move=false
  make_archive() {
    rm -rf "$fixture_dir/go"
    mkdir -p "$fixture_dir/go/bin"
    printf '%s\ntime 2026-11-02T20:36:20Z\n' "$1" > "$fixture_dir/go/VERSION"
    printf '#!/bin/sh\necho %s\n' "$1" > "$fixture_dir/go/bin/go"
    chmod 755 "$fixture_dir/go/bin/go"
    tar -C "$fixture_dir" -czf "$fixture_dir/archive.tar.gz" go
  }
  curl() {
    local url="${*: -1}" output
    while [[ "$1" != --output ]]; do shift; done
    output="$2"
    printf '%s\n' "$url" >> "$go_log"
    case "$url" in
      'https://go.dev/VERSION?m=text') printf '%s\ntime 2026-11-02T20:36:20Z\n' "$test_latest" > "$output" ;;
      "https://dl.google.com/go/$test_latest.linux-arm64.tar.gz") cp "$fixture_dir/archive.tar.gz" "$output" ;;
      "https://dl.google.com/go/$test_latest.linux-arm64.tar.gz.asc") printf 'signature\n' > "$output" ;;
      https://dl.google.com/dl/linux/linux_signing_key.pub) printf 'key\n' > "$output" ;;
      *) return 22 ;;
    esac
  }
  gpg() {
    case "$*" in
      *--import*) return 0 ;;
      *--verify*)
        [[ "$test_verify_ok" == true ]] || return 1
        printf '[GNUPG:] GOODSIG FD533C07C264648F Fixture\n'
        printf '[GNUPG:] VALIDSIG 0E22 2026-11-05 1 0 4 0 1 8 00 %s\n' "$test_signer"
        ;;
      *) return 2 ;;
    esac
  }
  reset_logs() { : > "$go_log"; : > "$sudo_log"; }
  assert_go_version() {
    [[ "$(head -n 1 "$goroot/VERSION")" == "$1" && "$("$goroot/bin/go")" == "$1" ]] ||
      fail "expected Go $1 in $goroot"
  }
  assert_no_go_temp_left() {
    [[ -z "$(ls -A "$TMPDIR")" ]] || fail "$1 left a temporary directory"
    [[ -z "$(find "$EMI_DEV_MACHINES_GO_PARENT_DIR" -maxdepth 1 -name '.go-install.*' 2>/dev/null)" ]] ||
      fail "$1 left a staging directory"
  }
  test_signer="$GO_SIGNING_KEY_FINGERPRINT"
  test_verify_ok=true

  # A fresh machine gets the latest release.
  test_latest=go1.27.4
  make_archive go1.27.4
  reset_logs
  install_go > "$temp_root/go-output" || fail 'fresh Go install failed'
  assert_go_version go1.27.4
  assert_line "Installed Go 1.27.4 in $goroot." "$temp_root/go-output"
  assert_mode 755 "$EMI_DEV_MACHINES_GO_PARENT_DIR"
  assert_no_go_temp_left 'fresh Go install'

  # The latest release already installed means no download and no sudo.
  reset_logs
  install_go || fail 'up-to-date Go install failed'
  [[ "$(cat "$go_log")" == 'https://go.dev/VERSION?m=text' && ! -s "$sudo_log" ]] ||
    fail 'an up-to-date Go was downloaded or touched with sudo'

  # A newer stable release replaces the older toolchain, leaving nothing of it.
  printf 'stale\n' > "$goroot/old-release-file"
  test_latest=go1.28.1
  make_archive go1.28.1
  reset_logs
  install_go > /dev/null || fail 'Go upgrade failed'
  assert_go_version go1.28.1
  [[ ! -e "$goroot/old-release-file" ]] || fail 'Go upgrade kept files from the previous release'
  assert_no_go_temp_left 'Go upgrade'

  # Failed verification leaves the previous toolchain in place.
  test_latest=go1.28.2
  for failure in signer verify version download; do
    make_archive go1.28.2
    test_signer="$GO_SIGNING_KEY_FINGERPRINT"
    test_verify_ok=true
    case "$failure" in
      signer) test_signer=0000000000000000000000000000000000000000 ;;
      verify) test_verify_ok=false ;;
      version) make_archive go1.28.0 ;;
      download) rm "$fixture_dir/archive.tar.gz" ;;
    esac
    if (install_go) 2>/dev/null; then fail "accepted a Go archive with a bad $failure"; fi
    assert_go_version go1.28.1
    assert_no_go_temp_left "rejected Go $failure"
  done
  test_signer="$GO_SIGNING_KEY_FINGERPRINT"
  test_verify_ok=true
  make_archive go1.28.2

  # A failure after the old toolchain moved aside puts it back.
  fail_final_move=true
  # Covers part of B0002: a failed final move restores the old toolchain; the
  # signal trap and the staging directory's mode are not tested.
  if (install_go) 2>/dev/null; then fail 'reported success when the new Go could not be moved in'; fi
  fail_final_move=false
  assert_go_version go1.28.1
  assert_no_go_temp_left 'failed Go swap'

  # Only a well-formed stable version from go.dev is trusted.
  for bad_latest in go1.29rc1 '<html>' ''; do
    test_latest="$bad_latest"
    if (install_go) 2>/dev/null; then fail "accepted latest Go version '$bad_latest'"; fi
  done
  assert_go_version go1.28.1

  # A newer toolchain, such as a release candidate, is not downgraded.
  rm -rf "$goroot"
  test_latest=go1.29rc1
  make_archive go1.29rc1
  mkdir -p "$goroot"
  tar -C "$EMI_DEV_MACHINES_GO_PARENT_DIR" -xzf "$fixture_dir/archive.tar.gz"
  test_latest=go1.28.2
  make_archive go1.28.2
  reset_logs
  install_go 2> "$temp_root/go-error" || fail 'a newer Go must not fail the install'
  assert_go_version go1.29rc1
  grep -Fq 'newer than the latest stable go1.28.2' "$temp_root/go-error" ||
    fail 'a newer Go was left without a notice'
  [[ ! -s "$sudo_log" ]] || fail 'a newer Go was touched with sudo'

  # A symlink and a directory that is not a Go toolchain are user-owned.
  rm -rf "$goroot"
  mkdir -p "$temp_root/user-go"
  ln -s "$temp_root/user-go" "$goroot"
  reset_logs
  install_go 2>/dev/null || fail 'a symlinked Go root must not fail the install'
  [[ -L "$goroot" && "$(readlink "$goroot")" == "$temp_root/user-go" && ! -s "$sudo_log" ]] ||
    fail 'replaced a symlinked Go root'
  rm "$goroot"
  mkdir -p "$goroot"
  printf 'user data\n' > "$goroot/sentinel"
  if (install_go) 2>/dev/null; then fail 'replaced a directory that is not a Go toolchain'; fi
  assert_line 'user data' "$goroot/sentinel"
  [[ ! -e "$goroot/bin" ]] || fail 'unpacked Go into a user directory'
)

# Exercise the real native installer with bounded download/hash/signature stubs.
(
  # Do not depend on whether the host already has Claude installed. Keep the
  # destination on PATH, as the shell integration does on real machines.
  command() {
    if [[ "${1:-}" == -v && "${2:-}" == claude ]]; then
      PATH="${test_claude_path:+$test_claude_path:}$HOME/.local/bin" builtin command "$@"
      return "$?"
    fi
    builtin command "$@"
  }
  test_claude_path=""
  uname() {
    case "$1" in
      -s) printf '%s\n' "$test_os" ;;
      -m) printf '%s\n' "$test_arch" ;;
    esac
  }
  curl() {
    [[ "$*" == *"/2.1.282/$test_platform/claude" ]] || return 1
    [[ "$download_ok" == true ]] || return 1
    while [[ "$1" != --output ]]; do shift; done
    printf '#!/bin/sh\necho Claude-fixture\n' > "$2"
  }
  sha256sum() { printf '%s  fixture\n' "$test_hash"; }
  shasum() { printf '%s  fixture\n' "$test_hash"; }
  codesign() {
    while [[ $# -gt 0 && "$1" != -R ]]; do shift; done
    [[ "${2:-}" == '=anchor apple generic and certificate leaf[subject.OU] = "Q6L2SF6YDW"' ]] || return 1
    [[ "$signature_ok" == true ]]
  }
  install() {
    if [[ "$copy_ok" != true ]]; then
      printf 'partial copy\n' > "${@: -1}"
      return 1
    fi
    builtin command install "$@"
  }
  fail_publication_once() {
    if [[ "${publication_failure:-}" == "$1" && -f "$HOME/fail-publication-once" ]]; then
      rm "$HOME/fail-publication-once"
      return 0
    fi
    return 1
  }
  ln() {
    if fail_publication_once ln; then return 1; fi
    builtin command ln "$@"
  }
  mv() {
    if [[ "${@: -1}" == "$version_file" ]] && fail_publication_once version-mv; then return 1; fi
    if [[ "${@: -1}" == "$HOME/.local/bin/claude" ]] && fail_publication_once launcher-mv; then return 1; fi
    builtin command mv "$@"
  }
  assert_no_claude() {
    [[ ! -e "$HOME/.local/bin/claude" && ! -L "$HOME/.local/bin/claude" ]] ||
      fail "$1 left a launcher"
    [[ ! -e "$version_file" && ! -L "$version_file" ]] ||
      fail "$1 left a version file"
  }
  for test_platform in linux-x64 linux-arm64 darwin-x64 darwin-arm64; do
    case "$test_platform" in
      linux-*) test_os=Linux ;;
      darwin-*) test_os=Darwin ;;
    esac
    case "$test_platform" in
      *-x64) test_arch=x86_64 ;;
      *-arm64) test_arch=arm64 ;;
    esac
    case "$test_platform" in
      linux-x64) test_hash=3afe8535c0cc33f0e24f7b25dab7a1727b8b592196f8496a8bc302ba2161eed3 ;;
      linux-arm64) test_hash=6764ffc39e9fed425a493ff61ea28506d1ba83996ce81a48d1177dbb393419c9 ;;
      darwin-x64) test_hash=5c34b00b5c0f3862b76011015c334e91904c4593afea7a5451e00746ad7934c1 ;;
      darwin-arm64) test_hash=fcfd837103965c64de34a6b9b94370d77a347ea71819715a27d5f0ef01775ea4 ;;
    esac
    # HOME is already the isolated test home; use a separate directory per case.
    export HOME="$temp_root/claude-$test_platform"
    version_file="$HOME/.local/share/claude/versions/2.1.282"
    # An existing installation elsewhere on PATH must prevent a download.
    existing_dir="$temp_root/existing-$test_platform"
    mkdir -p "$existing_dir"
    printf '#!/bin/sh\necho existing-Claude\n' > "$existing_dir/claude"
    chmod 755 "$existing_dir/claude"
    test_claude_path="$existing_dir"
    download_ok=false
    install_claude_cli || fail "did not preserve Claude on PATH"
    [[ ! -e "$HOME/.local/bin/claude" ]] || fail "shadowed existing Claude on PATH"
    test_claude_path=""
    download_ok=true
    signature_ok=true
    copy_ok=true
    install_claude_cli || fail "native CLI install failed"
    [[ -L "$HOME/.local/bin/claude" && "$(readlink "$HOME/.local/bin/claude")" == "$version_file" ]] ||
      fail "native launcher does not link to the version file"
    [[ -f "$version_file" && ! -L "$version_file" ]] || fail "version is not a regular file"
    (unset -f uname; assert_mode 755 "$version_file")
    [[ "$("$version_file")" == Claude-fixture ]] || fail "version file does not run"
    [[ "$("$HOME/.local/bin/claude")" == Claude-fixture ]] || fail "missing native CLI"
    download_ok=false
    install_claude_cli || fail "existing Claude installation was not preserved"
    rm "$HOME/.local/bin/claude" "$version_file"
    if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted failed download"; fi
    assert_no_claude 'failed download'
    download_ok=true
    saved_hash="$test_hash"
    test_hash=invalid
    if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted invalid checksum"; fi
    assert_no_claude 'invalid checksum'
    test_hash="$saved_hash"
    if [[ "$test_os" == Darwin ]]; then
      signature_ok=false
      if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted invalid signature"; fi
      assert_no_claude 'invalid signature'
    fi
    signature_ok=true
    copy_ok=false
    if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted failed binary copy"; fi
    assert_no_claude 'failed copy'
    copy_ok=true
    install_claude_cli
    [[ "$("$HOME/.local/bin/claude")" == Claude-fixture ]] || fail "could not retry failed copy"
    for publication_failure in ln version-mv launcher-mv; do
      rm "$HOME/.local/bin/claude" "$version_file"
      touch "$HOME/fail-publication-once"
      if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted failed $publication_failure"; fi
      [[ ! -e "$HOME/fail-publication-once" ]] || fail "publication failure was not exercised"
      assert_no_claude "failed $publication_failure"
      install_claude_cli || fail "could not retry failed $publication_failure"
      [[ -L "$HOME/.local/bin/claude" && "$(readlink "$HOME/.local/bin/claude")" == "$version_file" ]] ||
        fail "publication retry did not restore the launcher symlink"
      [[ "$("$version_file")" == Claude-fixture && "$("$HOME/.local/bin/claude")" == Claude-fixture ]] ||
        fail "publication retry did not leave a working pair"
    done
    publication_failure=""
    rm "$HOME/.local/bin/claude"
    if (set -e; install_claude_cli) 2>/dev/null; then fail "overwrote an existing version file"; fi
    [[ "$("$version_file")" == Claude-fixture ]] || fail "changed an existing version file"
    mkdir "$HOME/.local/bin/claude"
    if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted directory as installed Claude"; fi
    rmdir "$HOME/.local/bin/claude"
    ln -s "$existing_dir/claude" "$HOME/.local/bin/claude"
    download_ok=false
    install_claude_cli || fail "did not preserve existing Claude symlink"
    [[ -L "$HOME/.local/bin/claude" ]] || fail "replaced existing symlink"
    rm "$HOME/.local/bin/claude"
    ln -s "$existing_dir/missing" "$HOME/.local/bin/claude"
    if (set -e; install_claude_cli) 2>/dev/null; then fail "accepted broken Claude symlink"; fi
    [[ -L "$HOME/.local/bin/claude" ]] || fail "replaced broken symlink"
    rm "$HOME/.local/bin/claude"
    printf 'user file\n' > "$HOME/.local/bin/claude"
    if (set -e; install_claude_cli) 2>/dev/null; then fail "replaced user file"; fi
    assert_line 'user file' "$HOME/.local/bin/claude"
    # An executable flat install stays untouched.
    cp "$existing_dir/claude" "$HOME/.local/bin/claude"
    chmod 755 "$HOME/.local/bin/claude"
    install_claude_cli || fail "did not preserve flat Claude install"
    [[ ! -L "$HOME/.local/bin/claude" ]] || fail "installer migrated a flat install"

    rm "$HOME/.local/bin/claude"
    export XDG_DATA_HOME="$HOME/custom data"
    version_file="$XDG_DATA_HOME/claude/versions/2.1.282"
    download_ok=true
    install_claude_cli || fail "XDG data installation failed"
    [[ "$(readlink "$HOME/.local/bin/claude")" == "$version_file" ]] ||
      fail "installer ignored XDG_DATA_HOME"
    [[ "$("$version_file")" == Claude-fixture ]] || fail "XDG version file does not run"
    unset XDG_DATA_HOME
  done
)

# Exercise the standalone pnpm installer with bounded download and checksum
# stubs. The archive is a fixture whose `pnpm` records how setup was run.
(
  export PNPM_SETUP_LOG="$temp_root/pnpm-setup.log"
  fixture_dir="$temp_root/pnpm-archive"
  mkdir -p "$fixture_dir/dist"
  cat > "$fixture_dir/pnpm" <<'FIXTURE'
#!/bin/sh
printf 'home=%s args=%s dist=%s\n' "$PNPM_HOME" "$*" "$([ -d dist ] && echo yes)" >> "$PNPM_SETUP_LOG"
[ -n "${PNPM_SETUP_BROKEN:-}" ] && exit 0
mkdir -p "$PNPM_HOME/bin"
printf '#!/bin/sh\necho pnpm-fixture\n' > "$PNPM_HOME/bin/pnpm"
chmod 755 "$PNPM_HOME/bin/pnpm"
FIXTURE
  chmod 755 "$fixture_dir/pnpm"
  tar -czf "$temp_root/pnpm-fixture.tar.gz" -C "$fixture_dir" pnpm dist
  uname() {
    case "$1" in
      -s) printf '%s\n' "$test_os" ;;
      -m) printf '%s\n' "$test_arch" ;;
    esac
  }
  curl() {
    [[ "$*" == *"https://github.com/pnpm/pnpm/releases/download/v$PNPM_STANDALONE_VERSION/pnpm-$test_platform.tar.gz" ]] || return 1
    [[ "$download_ok" == true ]] || return 1
    while [[ "$1" != --output ]]; do shift; done
    cp "$temp_root/pnpm-fixture.tar.gz" "$2"
  }
  sha256sum() { printf '%s  fixture\n' "$test_hash"; }
  shasum() { printf '%s  fixture\n' "$test_hash"; }
  assert_no_temp_left() {
    [[ -z "$(ls -A "$TMPDIR")" ]] || fail "$1 left a temporary directory"
  }

  for test_platform in linux-x64 linux-arm64 darwin-x64 darwin-arm64; do
    case "$test_platform" in
      linux-*) test_os=Linux ;;
      darwin-*) test_os=Darwin ;;
    esac
    case "$test_platform" in
      *-x64) test_arch=x86_64 ;;
      *-arm64) test_arch=arm64 ;;
    esac
    case "$test_platform" in
      linux-x64) test_hash=3726060e236c0db3e7124c0a5af123c840ba0cb76682149b63ea0baf290017c2 ;;
      linux-arm64) test_hash=700bd1aa4028465b80e62b7c5bec8455be60bbafaf53a3262a4ab8e2057712ac ;;
      darwin-x64) test_hash=34cc90fbaa060c458b587fbdb1f3f9477e97e3fd3f8e9ffb2d43ca45c0c9b005 ;;
      darwin-arm64) test_hash=9b647f634d7e8f23162c9d3d1d0e0950d1152402ca0f4c331583ed7c75cd3706 ;;
    esac
    export HOME="$temp_root/pnpm-$test_platform"
    export TMPDIR="$temp_root/pnpm-tmp-$test_platform"
    unset PNPM_HOME
    pnpm_bin="$HOME/.local/share/pnpm/bin/pnpm"
    mkdir -p "$HOME" "$TMPDIR"
    : > "$PNPM_SETUP_LOG"

    download_ok=false
    if (set -e; install_pnpm) 2>/dev/null; then fail "accepted failed pnpm download"; fi
    [[ ! -e "$pnpm_bin" && ! -s "$PNPM_SETUP_LOG" ]] || fail "failed download installed pnpm"
    assert_no_temp_left 'failed pnpm download'

    download_ok=true
    real_hash="$test_hash"
    test_hash=invalid
    if (set -e; install_pnpm) 2>/dev/null; then fail "accepted invalid pnpm checksum"; fi
    [[ ! -e "$pnpm_bin" && ! -s "$PNPM_SETUP_LOG" ]] || fail "ran pnpm setup after failed verification"
    assert_no_temp_left 'invalid pnpm checksum'
    test_hash="$real_hash"

    if (set -e; PNPM_SETUP_BROKEN=1 install_pnpm) 2>/dev/null; then
      fail "accepted a pnpm setup that installed nothing"
    fi
    : > "$PNPM_SETUP_LOG"

    # Corepack shims from earlier releases would shadow the standalone pnpm.
    mkdir -p "$HOME/.local/bin"
    ln -s ../../node/lib/node_modules/corepack/dist/pnpm.js "$HOME/.local/bin/pnpm"
    ln -s ../../node/lib/node_modules/corepack/dist/pnpx.js "$HOME/.local/bin/pnpx"
    install_pnpm >/dev/null || fail "pnpm install failed on $test_platform"
    [[ "$("$pnpm_bin")" == pnpm-fixture ]] || fail "pnpm was not installed into PNPM_HOME"
    assert_line "home=$HOME/.local/share/pnpm args=pm setup --force --no-modify-path dist=yes" "$PNPM_SETUP_LOG"
    [[ ! -e "$HOME/.local/bin/pnpm" && ! -L "$HOME/.local/bin/pnpm" ]] ||
      fail "the Corepack pnpm shim was not removed"
    [[ ! -e "$HOME/.local/bin/pnpx" && ! -L "$HOME/.local/bin/pnpx" ]] ||
      fail "the Corepack pnpx shim was not removed"
    assert_no_temp_left 'pnpm install'

    # An existing standalone pnpm is never replaced by the pinned release.
    download_ok=false
    : > "$PNPM_SETUP_LOG"
    install_pnpm || fail "existing pnpm installation was not preserved"
    [[ ! -s "$PNPM_SETUP_LOG" ]] || fail "reinstalled an existing pnpm"

    # A pnpm in ~/.local/bin that Corepack did not create is left alone.
    printf '#!/bin/sh\n# user-owned pnpm\n' > "$HOME/.local/bin/pnpm"
    chmod 755 "$HOME/.local/bin/pnpm"
    install_pnpm 2> "$temp_root/pnpm-warning" || fail "a user-owned pnpm shim failed the install"
    assert_line '# user-owned pnpm' "$HOME/.local/bin/pnpm"
    grep -Fq 'Left' "$temp_root/pnpm-warning" || fail "did not warn about a shadowing pnpm"

    # PNPM_HOME chooses where setup installs.
    export PNPM_HOME="$HOME/custom pnpm"
    download_ok=true
    : > "$PNPM_SETUP_LOG"
    install_pnpm 2>/dev/null || fail "custom PNPM_HOME installation failed"
    [[ "$("$PNPM_HOME/bin/pnpm")" == pnpm-fixture ]] || fail "installer ignored PNPM_HOME"
  done
)

# --- platform-neutral configuration seeds ------------------------------------

install_codex_config
codex_config="$HOME/.codex/config.toml"
assert_mode 600 "$codex_config"
assert_line 'approval_policy = "on-request"' "$codex_config"
assert_line 'sandbox_mode = "workspace-write"' "$codex_config"
assert_line 'max_concurrent_threads_per_session = 3' "$codex_config"
assert_line 'network_access = false' "$codex_config"
! grep -q '^model_verbosity[[:space:]]*=' "$codex_config" ||
  fail "fresh Codex config should leave model_verbosity unset"
assert_line '[features]' "$codex_config"
assert_line 'memories = false' "$codex_config"
assert_line 'omit_skill_descriptions = false' "$codex_config"

tomllib_available=false
if command -v python3 >/dev/null 2>&1 && python3 -c 'import tomllib' 2>/dev/null; then
  tomllib_available=true
else
  printf 'skipping Codex TOML parse checks: python3 with tomllib is unavailable\n'
fi

assert_codex_values() {
  "$tomllib_available" || return 0
  python3 - "$1" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as config:
    values = tomllib.load(config)
assert "model_verbosity" not in values, values
assert values["features"]["memories"] is False, values
assert values["features"]["omit_skill_descriptions"] is False, values
if "custom" in values:
    assert values["custom"] is True
    assert values["model"] == "user-model"
    assert values["approval_policy"] == "never"
    assert values["sandbox_mode"] == "read-only"
if "user_feature" in values["features"]:
    assert values["features"]["user_feature"] is True
if "memories" in values.get("other", {}):
    assert values["other"]["memories"] is True
    assert values["other"]["omit_skill_descriptions"] is True
    assert values["other"]["model_verbosity"] == "high"
if "verbose" in values.get("profiles", {}):
    assert values["profiles"]["verbose"]["model_verbosity"] == "high"
if "inline" in values.get("profiles", {}):
    assert values["profiles"]["inline"]["model_verbosity"] == "high"
PY
}
assert_codex_values "$codex_config"

# A semantic no-op must not rewrite the file or call the backup helper.
assert_config_unchanged() {
  local installer="$1" config="$2"
  local snapshot="$temp_root/unchanged-snapshot"
  touch -t 200001010000 "$config"
  cp -p "$config" "$snapshot"
  (
    backup_if_exists() { fail "unchanged config requested a backup"; }
    "$installer" "${@:3}"
  ) || fail "unchanged config installation failed"
  cmp -s "$snapshot" "$config" || fail "unchanged config content changed"
  [[ ! "$config" -nt "$snapshot" && ! "$snapshot" -nt "$config" ]] ||
    fail "unchanged config was rewritten"
}

# Exercise absent keys, table insertion/replacement, dotted keys, legacy verbosity removal, and scope.
(
  for variant in absent absent-table table table-missing-omit table-missing-memories empty-table table-end dotted dotted-omit-only dotted-both basic escaped legacy-low only-verbosity; do
    export HOME="$temp_root/codex-$variant"
    mkdir -p "$HOME/.codex"
    config="$HOME/.codex/config.toml"
    if [[ "$variant" != only-verbosity ]]; then
      cat > "$config" <<'TOML'
# user comment
custom = true
model = "user-model"
approval_policy = "never"
sandbox_mode = "read-only"
TOML
    else
      : > "$config"
    fi
    case "$variant" in
      table)
        cat >> "$config" <<'TOML'
developer_instructions = "keep {brace} literal"
profiles.inline = { model_verbosity = "high" }
model_verbosity = 'high' # removed with line
[features] # keep feature comment
memories = true # keep memory comment
omit_skill_descriptions = true # keep omit comment
user_feature = true
[other]
memories = true
omit_skill_descriptions = true
model_verbosity = "high"
[profiles.verbose]
model_verbosity = "high"
TOML
        ;;
      table-missing-omit)
        printf '[features]\nmemories = false\n[other]\ncustom = 42\n' >> "$config"
        ;;
      table-missing-memories)
        printf '[features]\nomit_skill_descriptions = false\n[other]\ncustom = 42\n' >> "$config"
        ;;
      empty-table)
        printf '[features]\nuser_feature = true\n[other]\ncustom = 42\n' >> "$config"
        ;;
      table-end)
        printf '[features]\nuser_feature = true\n' >> "$config"
        ;;
      absent-table)
        printf '[other]\ncustom = 42\n' >> "$config"
        ;;
      dotted)
        printf 'features.memories = true # dotted\n[other]\ncustom = 42\n' >> "$config"
        ;;
      dotted-omit-only)
        printf 'features.omit_skill_descriptions = true # dotted omit\n' >> "$config"
        ;;
      dotted-both)
        printf 'features.omit_skill_descriptions = true # dotted omit\nfeatures.memories = true # dotted\n[other]\ncustom = 42\n' >> "$config"
        ;;
      basic)
        printf 'model_verbosity = "high" # removed with line\n' >> "$config"
        ;;
      escaped)
        cat >> "$config" <<'TOML'
model_verbosity = "h\"igh" # removed with line
TOML
        ;;
      legacy-low)
        cat >> "$config" <<'TOML'
model_verbosity = "low"
[features]
memories = false
TOML
        ;;
      only-verbosity)
        printf 'model_verbosity = "low"\n' > "$config"
        ;;
    esac
    cp "$config" "$temp_root/codex-original"
    chmod 640 "$config"
    install_codex_config
    assert_mode 640 "$config"
    if [[ "$variant" != only-verbosity ]]; then
      for line in '# user comment' 'custom = true' 'model = "user-model"' \
        'approval_policy = "never"' 'sandbox_mode = "read-only"'; do
        assert_line "$line" "$config"
      done
    else
      [[ "$(head -n 1 "$config")" == "[features]" ]] ||
        fail "only-verbosity config gained unexpected leading blank line"
    fi
    backups=("$config".backup-*)
    [[ "${#backups[@]}" -eq 1 && -f "${backups[0]}" ]] || fail "missing Codex backup"
    cmp -s "$temp_root/codex-original" "${backups[0]}" || fail "Codex backup changed"
    assert_mode 640 "${backups[0]}"
    awk '/^[[:space:]]*\[/ { exit } /^[[:space:]]*model_verbosity[[:space:]]*=/ { exit 1 }' "$config" ||
      fail "$variant: top-level model_verbosity was not removed"
    case "$variant" in
      dotted)
        assert_line 'features.memories = false # dotted' "$config"
        assert_line 'features.omit_skill_descriptions = false' "$config"
        ! grep -q '^\[features\]' "$config" || fail "dotted key gained conflicting table"
        ;;
      dotted-omit-only)
        assert_line 'features.omit_skill_descriptions = false # dotted omit' "$config"
        assert_line 'features.memories = false' "$config"
        ! grep -q '^\[features\]' "$config" || fail "dotted-omit-only gained conflicting table"
        ;;
      dotted-both)
        assert_line 'features.omit_skill_descriptions = false # dotted omit' "$config"
        assert_line 'features.memories = false # dotted' "$config"
        ! grep -q '^\[features\]' "$config" || fail "dotted-both gained conflicting table"
        ;;
      *)
        [[ "$(grep -c '^memories = false' "$config")" -eq 1 ]] || fail "$variant: duplicate/missing memories"
        [[ "$(grep -c '^omit_skill_descriptions = false' "$config")" -eq 1 ]] || fail "$variant: duplicate/missing omit_skill_descriptions"
        [[ "$(grep -c '^\[features\]' "$config")" -eq 1 ]] || fail "$variant: duplicate/missing features"
        awk '/^[[:space:]]*\[/ { features = ($0 ~ /^[[:space:]]*\[[[:space:]]*features[[:space:]]*\]/) }
          features && /^memories = false/ { seen_mem = 1 }
          features && /^omit_skill_descriptions = false/ { seen_omit = 1 }
          END { exit !(seen_mem && seen_omit) }' "$config" ||
          fail "$variant: managed feature keys were not placed in the features table"
        ;;
    esac
    if [[ "$variant" == table ]]; then
      assert_line 'memories = false # keep memory comment' "$config"
      assert_line 'omit_skill_descriptions = false # keep omit comment' "$config"
      assert_line 'memories = true' "$config"
      assert_line 'omit_skill_descriptions = true' "$config"
      assert_line 'profiles.inline = { model_verbosity = "high" }' "$config"
      [[ "$(grep -c '^model_verbosity = "high"$' "$config")" -eq 2 ]] ||
        fail "table/profile-scoped model_verbosity was not preserved"
    fi
    if [[ "$variant" == table || "$variant" == empty-table || "$variant" == table-end ]]; then
      assert_line 'user_feature = true' "$config"
    fi
    assert_codex_values "$config"
    assert_config_unchanged install_codex_config "$config"
    assert_codex_values "$config"
  done

  # Already-correct configs with non-default spacing, reversed dotted order,
  # comments containing `= true`, or no trailing newline must not be rewritten
  # or backed up.
  for clean_variant in spacing-table reversed-dotted no-newline-dotted no-newline-table; do
    export HOME="$temp_root/codex-clean-$clean_variant"
    mkdir -p "$HOME/.codex"
    config="$HOME/.codex/config.toml"
    case "$clean_variant" in
      spacing-table)
        cat > "$config" <<'TOML'
[features]
memories=false # = true
omit_skill_descriptions  =  false # = true
TOML
        ;;
      reversed-dotted)
        cat > "$config" <<'TOML'
features.omit_skill_descriptions=false # = true
features.memories  =  false # = true
[other]
custom = 42
TOML
        ;;
      no-newline-dotted)
        printf 'features.omit_skill_descriptions=false\nfeatures.memories=false' > "$config"
        ;;
      no-newline-table)
        printf '[features]\nmemories = false\nomit_skill_descriptions = false' > "$config"
        ;;
    esac
    assert_config_unchanged install_codex_config "$config"
    assert_codex_values "$config"
  done
)

# Unsupported TOML must be preserved in full, even when the managed keys occur
# inside instruction text. Each fixture gets a clean home to detect backups.
assert_codex_skipped() (
  local name="$1"
  export HOME="$temp_root/codex-skip-$name"
  mkdir -p "$HOME/.codex"
  local config="$HOME/.codex/config.toml"
  local warning="$temp_root/codex-warning"
  cat > "$config"
  chmod 640 "$config"
  (assert_config_unchanged install_codex_config "$config") 2> "$warning" || {
    cat "$warning" >&2
    fail "$name: unsupported Codex config was not preserved"
  }
  assert_mode 640 "$config"
  grep -Fq 'Warning:' "$warning" || fail "$name: missing warning"
  grep -Fq "$config" "$warning" || fail "$name: warning omitted path"
  grep -Fq 'managed keys were not applied' "$warning" || fail "$name: unclear warning"
  local backups=("$config".backup-*)
  [[ ! -e "${backups[0]}" ]] || fail "$name: skipped config gained a backup"
)

assert_codex_skipped multiline-basic <<'TOML'
developer_instructions = """
[features]
memories = true
"""
model_verbosity = "high"
TOML
assert_codex_skipped multiline-literal <<'TOML'
developer_instructions = '''
model_verbosity = 'high'
[features]
memories = true
'''
TOML
assert_codex_skipped verbosity-multiline-basic <<'TOML'
model_verbosity = """high"""
TOML
assert_codex_skipped verbosity-multiline-literal <<'TOML'
model_verbosity = '''high'''
TOML
assert_codex_skipped quoted-verbosity-basic <<'TOML'
"model_verbosity" = "high"
TOML
assert_codex_skipped quoted-verbosity-literal <<'TOML'
'model_verbosity' = 'high'
TOML
assert_codex_skipped quoted-features-basic <<'TOML'
["features"]
memories = true
TOML
assert_codex_skipped quoted-features-literal <<'TOML'
['features']
memories = true
TOML
assert_codex_skipped quoted-memories-basic <<'TOML'
[features]
"memories" = true
TOML
assert_codex_skipped quoted-memories-literal <<'TOML'
[features]
'memories' = true
TOML
assert_codex_skipped quoted-omit-basic <<'TOML'
[features]
"omit_skill_descriptions" = true
TOML
assert_codex_skipped quoted-omit-literal <<'TOML'
[features]
'omit_skill_descriptions' = true
TOML
assert_codex_skipped dotted-other <<'TOML'
features.shell_tool = true
TOML
assert_codex_skipped dotted-with-memories <<'TOML'
features.memories = true
features.user_feature = true
TOML
assert_codex_skipped dotted-nested <<'TOML'
[other]
features.memories = true
TOML
assert_codex_skipped dotted-omit-nested <<'TOML'
[other]
features.omit_skill_descriptions = true
TOML
assert_codex_skipped dotted-nonboolean <<'TOML'
features.memories = "true"
TOML
assert_codex_skipped dotted-omit-nonboolean <<'TOML'
features.omit_skill_descriptions = "false"
TOML
assert_codex_skipped dotted-subkey <<'TOML'
features.memories.foo = true
TOML
assert_codex_skipped dotted-duplicate-memories <<'TOML'
features.memories = true
features.memories = false
TOML
assert_codex_skipped dotted-duplicate-omit <<'TOML'
features.omit_skill_descriptions = true
features.omit_skill_descriptions = false
TOML
assert_codex_skipped dotted-and-table <<'TOML'
features.memories = false
[features]
omit_skill_descriptions = false
TOML
assert_codex_skipped table-duplicate-features <<'TOML'
[features]
memories = false
[features]
omit_skill_descriptions = false
TOML
assert_codex_skipped table-memories-nonboolean <<'TOML'
[features]
memories = "true"
TOML
assert_codex_skipped table-omit-nonboolean <<'TOML'
[features]
omit_skill_descriptions = "false"
TOML
assert_codex_skipped table-memories-subkey <<'TOML'
[features]
memories.foo = true
TOML
assert_codex_skipped table-omit-subkey <<'TOML'
[features]
omit_skill_descriptions.foo = true
TOML
assert_codex_skipped table-duplicate-memories <<'TOML'
[features]
memories = true
memories = false
TOML
assert_codex_skipped table-duplicate-omit <<'TOML'
[features]
omit_skill_descriptions = true
omit_skill_descriptions = false
TOML
assert_codex_skipped table-other-nonboolean <<'TOML'
[features]
shell_tool = "true"
TOML
assert_codex_skipped table-other-subkey <<'TOML'
[features]
shell_tool.enabled = true
TOML
assert_codex_skipped table-other-inline <<'TOML'
[features]
foo = { enabled = true }
TOML
assert_codex_skipped inline <<'TOML'
features = { memories = true }
TOML
assert_codex_skipped inline-empty <<'TOML'
features = {}
TOML
assert_codex_skipped features-subtable <<'TOML'
[features.extra]
enabled = true
TOML
assert_codex_skipped features-array <<'TOML'
[[features]]
memories = true
TOML
assert_codex_skipped verbosity-nonstring <<'TOML'
model_verbosity = 42
TOML
assert_codex_skipped verbosity-unterminated <<'TOML'
model_verbosity = "high
TOML
assert_codex_skipped duplicate-root-verbosity <<'TOML'
model_verbosity = "low"
model_verbosity = "high"
TOML
assert_codex_skipped profile-verbosity-nonstring <<'TOML'
[profiles.loud]
model_verbosity = 42
TOML
assert_codex_skipped profile-verbosity-unterminated <<'TOML'
[profiles.loud]
model_verbosity = "high
TOML
assert_codex_skipped multiline-inline-profile <<'TOML'
model_verbosity = "low"
profiles.verbose = {
  model_verbosity = "high"
}
[features]
memories = false
TOML
assert_codex_skipped multiline-array <<'TOML'
matrix = [
  [1, 2]
]
model_verbosity = "low"
[features]
memories = false
TOML
printf '\357\273\277[profiles.work]\nmodel_verbosity = "low"\n[features]\nmemories = false\n' |
  assert_codex_skipped utf8-bom-profile

# B0048: exercise watch-install.sh's Codex config assertion directly under
# `bash -se` on both failing and passing configs so a negated `errexit` bug
# cannot pass silently.
(
  watch_helper="$(awk '
    /^assert_codex_default_config\(\) \{/ { capture = 1 }
    capture { print }
    capture && /^\}$/ { exit }
  ' "$repo_root/scripts/watch-install.sh")"
  [[ -n "$watch_helper" ]] || fail "missing assert_codex_default_config in watch-install.sh"
  export HOME="$temp_root/watch-helper-test"
  mkdir -p "$HOME/.codex"
  run_watch_helper() {
    (cd "$HOME" && bash -se -c "$watch_helper"$'\nassert_codex_default_config') >/dev/null 2>&1
  }
  printf 'model_verbosity = "low"\n[features]\nmemories = false\nomit_skill_descriptions = false\n' > "$HOME/.codex/config.toml"
  if run_watch_helper; then
    fail "watch-install helper passed when top-level model_verbosity was present"
  fi
  printf '[features]\nmemories = false\nomit_skill_descriptions = false\n[profiles.loud]\nmodel_verbosity = "high"\n' > "$HOME/.codex/config.toml"
  run_watch_helper || fail "watch-install helper failed on clean config with profile verbosity"
  printf '[features]\nmemories = true\nomit_skill_descriptions = false\n' > "$HOME/.codex/config.toml"
  if run_watch_helper; then
    fail "watch-install helper passed when memories was not false"
  fi
  printf '[features]\nmemories = false\n' > "$HOME/.codex/config.toml"
  if run_watch_helper; then
    fail "watch-install helper passed when omit_skill_descriptions was missing"
  fi
  printf '[features]\nmemories = false\nomit_skill_descriptions = true\n' > "$HOME/.codex/config.toml"
  if run_watch_helper; then
    fail "watch-install helper passed when omit_skill_descriptions was true"
  fi
  printf '[features]\nmemories = false\n[other]\nomit_skill_descriptions = false\n' > "$HOME/.codex/config.toml"
  if run_watch_helper; then
    fail "watch-install helper passed when omit_skill_descriptions was outside [features]"
  fi

  # Exercise the shared YAML frontmatter description parser across block
  # chomping, escape decoding, whitespace collapsing, and rejected forms.
  (
    source "$repo_root/scripts/lib/skill-frontmatter.sh"
    [[ "$(skill_description 5 <<<$'---\ndescription: >-\n  ab\n  cd\n---')" == "ab cd" ]] ||
      fail "skill_description failed >- 5-char boundary"
    if skill_description 5 <<<$'---\ndescription: >\n  ab\n  cd\n---' >/dev/null; then
      fail "skill_description ignored trailing newline from > clip chomping"
    fi
    [[ "$(skill_description 6 <<<$'---\ndescription: >\n  ab\n  cd\n---')" == "ab cd" ]] ||
      fail "skill_description failed > clip form"
    [[ "$(skill_description 5 <<<$'---\ndescription: |-\n  ab\n  cd\n---')" == "ab cd" ]] ||
      fail "skill_description failed |- literal form"
    if skill_description 5 <<<$'---\ndescription: |\n  ab\n  cd\n---' >/dev/null; then
      fail "skill_description ignored trailing newline from | clip chomping"
    fi
    [[ "$(skill_description 6 <<<$'---\ndescription: |\n  ab\n  cd\n---')" == "ab cd" ]] ||
      fail "skill_description failed | clip form"
    [[ "$(skill_description 1024 <<<$'---\ndescription: "hello   \\t\\n\\"q\\" \\\\b"\n---')" == 'hello "q" \b' ]] ||
      fail "skill_description failed escape decoding and whitespace collapse"
    [[ "$(printf -- '---\ndescription: API\302\240references\342\200\257here\n---\n' | skill_description)" == "API references here" ]] ||
      fail "skill_description failed Unicode White_Space collapse"
    if printf -- '---\ndescription: "\302\240\342\200\257"\n---\n' | skill_description >/dev/null; then
      fail "skill_description accepted Unicode-whitespace-only description"
    fi
    for invalid_skill in \
      $'---\ndescription: >2-\n  ab\n---' \
      $'---\ndescription: |\n  ab\n  \n  cd\n---' \
      $'---\ndescription: \x27ab\x27\n  cd\n---' \
      $'---\ndescription: "ab"\n  cd\n---' \
      $'---\nname: missing-desc\n---' \
      $'---\ndescription: first\ndescription: second\n---' \
      $'---\ndescription: "   "\n---'; do
      if skill_description 1024 <<<"$invalid_skill" >/dev/null; then
        fail "skill_description accepted invalid frontmatter"
      fi
    done
  )

  if command -v jq >/dev/null 2>&1; then
    prompt_helper="$(awk '
      /^assert_codex_find_docs_prompt\(\) \{/ { capture = 1 }
      capture { print }
      capture && /^\}$/ { exit }
    ' "$repo_root/scripts/watch-install.sh")"
    [[ -n "$prompt_helper" ]] || fail "missing assert_codex_find_docs_prompt in watch-install.sh"
    source "$repo_root/scripts/lib/skill-frontmatter.sh"
    full_find_docs_desc="$(skill_description < "$repo_root/skills/find-docs/SKILL.md")"
    run_prompt_helper() {
      bash -se -c "source \"\$1\"
$prompt_helper
assert_codex_find_docs_prompt \"\$2\"" _ "$repo_root/scripts/lib/skill-frontmatter.sh" "$1" >/dev/null 2>&1
    }
    jq -n --arg line "- find-docs: $full_find_docs_desc (file: /home/u/.codex/skills/find-docs/SKILL.md)" '[{text: $line}]' |
      run_prompt_helper "$repo_root/skills/find-docs/SKILL.md" ||
      fail "watch-install prompt helper rejected exact full find-docs description"
    multi_para_skill="$temp_root/multi-para-SKILL.md"
    cat > "$multi_para_skill" <<'MD'
---
name: find-docs
description: >-
  First paragraph
  wrapped line.

  Second paragraph here.
---
# Test
MD
    jq -n --arg line "- find-docs: First paragraph wrapped line. Second paragraph here. (file: /home/u/.codex/skills/find-docs/SKILL.md)" '[{text: $line}]' |
      run_prompt_helper "$multi_para_skill" ||
      fail "watch-install prompt helper rejected valid multi-paragraph >- description"
    unicode_ws_skill="$temp_root/unicode-ws-SKILL.md"
    printf -- '---\nname: find-docs\ndescription: >-\n  API\302\240references and\342\200\257guides.\n---\n# Test\n' > "$unicode_ws_skill"
    jq -n --arg line "- find-docs: API references and guides. (file: /home/u/.codex/skills/find-docs/SKILL.md)" '[{text: $line}]' |
      run_prompt_helper "$unicode_ws_skill" ||
      fail "watch-install prompt helper rejected valid Unicode White_Space description"
    if jq -n --arg line "- find-docs: ${full_find_docs_desc:0:120}... (file: /home/u/.codex/skills/find-docs/SKILL.md)" '[{text: $line}]' |
      run_prompt_helper "$repo_root/skills/find-docs/SKILL.md"; then
      fail "watch-install prompt helper accepted truncated find-docs description"
    fi
    if jq -n --arg line "- find-docs: Retrieves current documentation. For a lasting, cited write-up, use the research skill. (file: /home/u/.codex/skills/find-docs/SKILL.md)" '[{text: $line}]' |
      run_prompt_helper "$repo_root/skills/find-docs/SKILL.md"; then
      fail "watch-install prompt helper accepted shortened find-docs description"
    fi
    if jq -n --arg line "- find-docs (file: /home/u/.codex/skills/find-docs/SKILL.md)" '[{text: $line}]' |
      run_prompt_helper "$repo_root/skills/find-docs/SKILL.md"; then
      fail "watch-install prompt helper accepted omitted find-docs description"
    fi
  else
    printf 'skipping watch-install prompt helper test: jq is unavailable\n'
  fi
)

install_codex_hooks
codex_hooks="$HOME/.codex/hooks.json"
assert_mode 600 "$codex_hooks"
[[ -f "$HOME/.codex/hooks/npm-guard.mjs" ]] || fail "missing Codex npm guard"
cmp -s "$repo_root/hooks/git-guard.mjs" "$HOME/.codex/hooks/git-guard.mjs" ||
  fail "missing Codex Git guard"
assert_line "            \"command\": \"node \\\"$HOME/.codex/hooks/npm-guard.mjs\\\"\"" "$codex_hooks"
assert_line "            \"command\": \"node \\\"$HOME/.codex/hooks/git-guard.mjs\\\"\"" "$codex_hooks"
if command -v node >/dev/null 2>&1; then
  node -e 'JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"))' \
    "$codex_hooks" || fail "the seeded Codex hooks file must be valid JSON"
fi

# D0035: an existing hooks file gains only a missing Git guard, last and with a
# backup; a file the installer cannot read is left alone with a warning.
assert_codex_hooks_unchanged() {
  cp "$codex_hooks" "$temp_root/codex-hooks-before"
  install_codex_hooks 2> "$temp_root/codex-hooks-warning"
  cmp -s "$temp_root/codex-hooks-before" "$codex_hooks" || fail "existing Codex hooks were replaced"
}
assert_codex_hooks_unchanged
if command -v node >/dev/null 2>&1; then
  printf '{"custom":true,"hooks":{"Stop":[],"PreToolUse":[{"matcher":"^Bash$","hooks":[{"type":"command","command":"mine"}]}]}}\n' > "$codex_hooks"
  cp "$codex_hooks" "$temp_root/codex-hooks-original"
  chmod 640 "$codex_hooks"
  install_codex_hooks
  assert_mode 640 "$codex_hooks"
  backups=("$codex_hooks".backup-*)
  [[ "${#backups[@]}" -eq 1 ]] || fail "missing Codex hooks backup"
  cmp -s "$temp_root/codex-hooks-original" "${backups[0]}" || fail "Codex hooks backup changed"
  node - "$codex_hooks" "$HOME/.codex/hooks/git-guard.mjs" <<'NODE'
const assert = require('node:assert/strict');
const config = JSON.parse(require('node:fs').readFileSync(process.argv[2], 'utf8'));
assert.equal(config.custom, true);
assert.deepEqual(config.hooks.Stop, []);
assert.deepEqual(config.hooks.PreToolUse, [
  { matcher: '^Bash$', hooks: [{ type: 'command', command: 'mine' }] },
  { matcher: '^Bash$', hooks: [{ type: 'command', command: `node "${process.argv[3]}"` }] },
]);
NODE
  assert_codex_hooks_unchanged
  printf '{ "custom": true }\n' > "$codex_hooks"
  install_codex_hooks
  grep -Fq 'git-guard.mjs' "$codex_hooks" || fail "Codex hooks without a hooks key gained no Git guard"
  for not_enabled in \
    '{"hooks":{"PreToolUse":[{"matcher":"^Write$","hooks":[{"type":"command","command":"GUARD"}]}]}}' \
    '{"hooks":{"PreToolUse":[{"matcher":"^Bash$","hooks":[{"type":"command","command":"GUARD","enabled":false}]}]}}' \
    '{"hooks":{"PreToolUse":[{"matcher":"^Bash$","hooks":[{"type":"command","command":"GUARD","if":"Bash(rm *)"}]}]}}' \
    '{"hooks":{"PreToolUse":[{"matcher":"^Bash$","hooks":[{"type":"command","command":"/nope/my-git-guard.mjs.disabled"}]}]}}' \
    '{"hooks":{"PreToolUse":[{"matcher":"^Bash$"},null]}}' '{"hooks":null}' \
    '{"disableAllHooks":true,"hooks":{}}'; do
    printf '%s\n' "${not_enabled//GUARD/node \\\"$HOME/.codex/hooks/git-guard.mjs\\\"}" > "$codex_hooks"
    ! git_guard_enabled "$codex_hooks" "$HOME/.codex/hooks/git-guard.mjs" || fail "counted as enabled: $not_enabled"
    install_codex_hooks
    git_guard_enabled "$codex_hooks" "$HOME/.codex/hooks/git-guard.mjs" || fail "Git guard not added to: $not_enabled"
  done
  for invalid in '{ invalid JSON' '[]' '{"hooks":[]}' '{"hooks":{"PreToolUse":{}}}'; do
    printf '%s\n' "$invalid" > "$codex_hooks"
    assert_codex_hooks_unchanged
    grep -q 'could not add the Git guard' "$temp_root/codex-hooks-warning" || fail "missing Codex hooks warning"
  done
fi
printf '{ "custom": true }\n' > "$codex_hooks"
(
  command() {
    if [[ "${1:-}" == -v && "${2:-}" == node ]]; then return 1; fi
    builtin command "$@"
  }
  assert_codex_hooks_unchanged
)
grep -q 'node is unavailable' "$temp_root/codex-hooks-warning" || fail "missing Codex Node warning"

install_codex_rules
cmp -s "$repo_root/codex/rules/pnpm-only.rules" "$HOME/.codex/rules/pnpm-only.rules" ||
  fail "Codex pnpm rules were not installed"

install_claude_settings
claude_settings="$HOME/.claude/settings.json"
assert_mode 600 "$claude_settings"
grep -Fq '"deny"' "$claude_settings" || fail "seeded Claude settings must deny secret reads"
grep -Fq '"Bash(npx:*)"' "$claude_settings" || fail "seeded Claude settings must deny npx"
for seeded_guard in npm-guard git-guard; do
  grep -Fq "hooks/$seeded_guard.mjs" "$claude_settings" ||
    fail "seeded Claude settings must enable $seeded_guard"
done

for setting in '"autoMemoryEnabled": false,' '"autoDreamEnabled": false,' '"outputStyle": "default",'; do
  assert_line "  $setting" "$claude_settings"
done

if command -v node >/dev/null 2>&1; then
  # Include an equivalent hook with different object-key order: JSON equality
  # must deduplicate it while preserving user entries and their ordering.
  node - "$claude_settings" <<'NODE'
const fs = require('node:fs');
const assert = require('node:assert/strict');
const settings = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
assert.equal(settings.permissions.defaultMode, 'bypassPermissions');
assert.equal(settings.skipDangerousModePermissionPrompt, true);
const hook = settings.hooks.PreToolUse[0];
fs.writeFileSync(process.argv[2], JSON.stringify({
  custom: { nested: true }, autoMemoryEnabled: true, autoDreamEnabled: true,
  outputStyle: 'Concise',
  permissions: { defaultMode: 'auto', custom: true, allow: ['user-command', settings.permissions.allow[0]], deny: ['user-deny'] },
  hooks: { Custom: [], PreToolUse: [{ matcher: 'user', hooks: [] }, { hooks: hook.hooks, matcher: hook.matcher }] },
}));
NODE
  cp "$claude_settings" "$temp_root/claude-original"
  chmod 644 "$claude_settings"
  install_claude_settings
  assert_mode 600 "$claude_settings"
  backups=("$claude_settings".backup-*)
  [[ "${#backups[@]}" -eq 1 && -f "${backups[0]}" ]] || fail "missing Claude settings backup"
  cmp -s "$temp_root/claude-original" "${backups[0]}" || fail "Claude backup changed"
  node - "$claude_settings" "$repo_root/claude/config/settings.json" <<'NODE'
const fs = require('node:fs');
const assert = require('node:assert/strict');
const settings = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const seed = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
assert.deepEqual(settings.custom, { nested: true });
assert.equal(settings.permissions.custom, true);
assert.equal(settings.permissions.defaultMode, 'bypassPermissions');
assert.equal(settings.skipDangerousModePermissionPrompt, true);
assert.equal(settings.autoMemoryEnabled, false);
assert.equal(settings.autoDreamEnabled, false);
assert.equal(settings.outputStyle, 'default');
assert.deepEqual(settings.permissions.allow, ['user-command', ...seed.permissions.allow]);
assert.deepEqual(settings.permissions.deny, ['user-deny', ...seed.permissions.deny]);
assert.deepEqual(settings.hooks.Custom, []);
assert.deepEqual(settings.hooks.PreToolUse, [{ matcher: 'user', hooks: [] }, ...seed.hooks.PreToolUse]);
// Change formatting without changing semantics; reinstall must retain the bytes.
fs.writeFileSync(process.argv[2], JSON.stringify(settings));
NODE
  assert_config_unchanged install_claude_settings "$claude_settings"
else
  printf 'skipping Claude JSON merge tests: node is not installed\n'
fi

# Invalid JSON and a non-object JSON document are preserved with a warning.
for invalid in '{ invalid JSON' '[]'; do
  printf '%s\n' "$invalid" > "$claude_settings"
  assert_config_unchanged install_claude_settings "$claude_settings" 2> "$temp_root/json-warning"
  grep -q 'Warning:' "$temp_root/json-warning" || fail "missing JSON warning"
done
printf '{ "custom": true }\n' > "$claude_settings"
(
  command() {
    if [[ "${1:-}" == -v && "${2:-}" == node ]]; then return 1; fi
    builtin command "$@"
  }
  assert_config_unchanged install_claude_settings "$claude_settings" 2> "$temp_root/node-warning"
)
grep -q 'node is unavailable' "$temp_root/node-warning" || fail "missing Node warning"

# macOS merges its overlay over the shared seed (D0034): auto permission mode
# and no skipped bypass prompt, enforced like every other managed value, on a
# fresh machine and on one whose user chose bypass mode.
macos_overlay="$repo_root/claude/config/settings.macos.json"
if command -v node >/dev/null 2>&1; then
  (
    export HOME="$temp_root/claude-macos-home"
    mkdir -p "$HOME"
    macos_settings="$HOME/.claude/settings.json"
    install_claude_settings "$macos_overlay"
    assert_mode 600 "$macos_settings"
    [[ -z "$(compgen -G "$macos_settings.backup-*")" ]] || fail "a fresh macOS settings file was backed up"
    node - "$macos_settings" "$repo_root/claude/config/settings.json" <<'NODE'
const fs = require('node:fs');
const assert = require('node:assert/strict');
const settings = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const seed = JSON.parse(fs.readFileSync(process.argv[3], 'utf8'));
assert.equal(settings.permissions.defaultMode, 'auto');
assert.equal(settings.skipDangerousModePermissionPrompt, false);
assert.deepEqual(settings.permissions.allow, seed.permissions.allow);
assert.deepEqual(settings.permissions.deny, seed.permissions.deny);
assert.deepEqual(settings.hooks, seed.hooks);
assert.equal(settings.outputStyle, 'default');
// The user switches to bypass mode and adds a key of their own.
settings.permissions.defaultMode = 'bypassPermissions';
settings.skipDangerousModePermissionPrompt = true;
settings.custom = true;
fs.writeFileSync(process.argv[2], JSON.stringify(settings));
NODE
    install_claude_settings "$macos_overlay"
    [[ -n "$(compgen -G "$macos_settings.backup-*")" ]] || fail "the macOS settings merge made no backup"
    node - "$macos_settings" <<'NODE'
const fs = require('node:fs');
const assert = require('node:assert/strict');
const settings = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
assert.equal(settings.permissions.defaultMode, 'auto');
assert.equal(settings.skipDangerousModePermissionPrompt, false);
assert.equal(settings.custom, true);
NODE
    assert_config_unchanged install_claude_settings "$macos_settings" "$macos_overlay"
    # Without node the fresh file cannot be merged, so none is created.
    rm -f "$macos_settings" "$macos_settings".backup-*
    command() {
      if [[ "${1:-}" == -v && "${2:-}" == node ]]; then return 1; fi
      builtin command "$@"
    }
    install_claude_settings "$macos_overlay" 2> "$temp_root/macos-node-warning"
    grep -q 'did not create' "$temp_root/macos-node-warning" || fail "missing macOS Node warning"
    [[ ! -e "$macos_settings" ]] || fail "created macOS settings without the overlay"
  )
else
  printf 'skipping macOS Claude settings overlay tests: node is not installed\n'
fi

# Both installers leave directories, live symlinks, and dangling symlinks alone.
(
  export HOME="$temp_root/config-special-files"
  mkdir -p "$HOME/.codex" "$HOME/.claude"
  for client in codex claude; do
    if [[ "$client" == codex ]]; then
      config="$HOME/.codex/config.toml"
      installer=install_codex_config
    else
      config="$HOME/.claude/settings.json"
      installer=install_claude_settings
    fi
    backup_if_exists() { fail "special file requested a backup"; }
    mkdir "$config"
    "$installer"
    [[ -d "$config" ]] || fail "config directory changed"
    rmdir "$config"
    target="$HOME/$client-target"
    printf 'user-owned\n' > "$target"
    ln -s "$target" "$config"
    "$installer"
    [[ -L "$config" && "$(readlink "$config")" == "$target" ]] || fail "config symlink changed"
    assert_line 'user-owned' "$target"
    rm "$target"
    "$installer"
    [[ -L "$config" && ! -e "$target" ]] || fail "dangling config symlink changed"
  done
)

for client in agents claude; do
  if [[ "$client" == agents ]]; then
    instructions="$HOME/.agents/AGENTS.md"
    seed="$repo_root/agents/config/AGENTS.md"
    installer=install_agents_instructions
    heading='# Global agent instructions'
  else
    instructions="$HOME/.claude/CLAUDE.md"
    seed="$repo_root/claude/config/CLAUDE.md"
    installer=install_claude_instructions
    heading='# Monitoring'
  fi
  instructions_stdout="$temp_root/instructions-stdout"
  instructions_stderr="$temp_root/instructions-stderr"
  [[ ! -e "$instructions" ]] || fail "$client instructions existed before seeding"
  "$installer" > "$instructions_stdout" 2> "$instructions_stderr"
  [[ -f "$instructions" ]] || fail "missing $client instructions"
  assert_mode 644 "$instructions"
  assert_line "$heading" "$instructions"
  cmp -s "$seed" "$instructions" || fail "$client instructions did not match the seed"
  [[ ! -s "$instructions_stdout" && ! -s "$instructions_stderr" ]] ||
    fail "fresh $client instructions install printed output"
  if [[ "$client" == agents ]]; then
    for guide in "$repo_root"/agents/config/*.md; do
      cmp -s "$guide" "$HOME/.agents/${guide##*/}" ||
        fail "missing or outdated shared guide $guide"
    done
  fi
  if [[ "$client" == claude ]]; then
    [[ "$(head -n 1 "$instructions")" == '@~/.agents/AGENTS.md' ]] ||
      fail "Claude instructions must import the shared instructions first"
  fi

  printf '# user-owned\n' > "$instructions"
  chmod 600 "$instructions"
  "$installer" > "$instructions_stdout" 2> "$instructions_stderr"
  cmp -s "$seed" "$instructions" || fail "existing $client instructions were not refreshed from the seed"
  instructions_backups=("$instructions".backup-*)
  [[ "${#instructions_backups[@]}" -eq 1 && -f "${instructions_backups[0]}" ]] ||
    fail "expected exactly one $client instructions backup"
  [[ "$(<"${instructions_backups[0]}")" == '# user-owned' ]] ||
    fail "$client instructions backup did not preserve the old content"
  assert_mode 600 "${instructions_backups[0]}"
  assert_mode 644 "$instructions"
  [[ ! -s "$instructions_stdout" ]] || fail "$client backup notice went to stdout"
  [[ "$(wc -l < "$instructions_stderr")" -eq 1 ]] || fail "expected one $client backup notice"
  grep -Fq "$instructions" "$instructions_stderr" || fail "$client notice omitted the replaced file"
  grep -Fq "${instructions_backups[0]}" "$instructions_stderr" || fail "$client notice omitted the backup path"

  "$installer" > "$instructions_stdout" 2> "$instructions_stderr"
  instructions_backups=("$instructions".backup-*)
  [[ "${#instructions_backups[@]}" -eq 1 && -f "${instructions_backups[0]}" ]] ||
    fail "identical $client instructions created an additional backup"
  [[ ! -s "$instructions_stdout" && ! -s "$instructions_stderr" ]] ||
    fail "identical $client instructions printed output"

  printf '# changed again\n' > "$instructions"
  "$installer" > "$instructions_stdout" 2> "$instructions_stderr"
  collision_backup="$instructions.backup-$timestamp-1"
  [[ -f "$collision_backup" ]] || fail "$client backup collision did not use a suffix"
  [[ "$(<"$collision_backup")" == '# changed again' ]] ||
    fail "$client collision backup did not preserve the old content"
  [[ "$(<"${instructions_backups[0]}")" == '# user-owned' ]] ||
    fail "$client backup collision overwrote the first backup"
  cmp -s "$seed" "$instructions" || fail "$client collision replacement did not match the seed"
  [[ ! -s "$instructions_stdout" && "$(wc -l < "$instructions_stderr")" -eq 1 ]] ||
    fail "expected one stderr notice for the $client backup collision"
  grep -Fq "$collision_backup" "$instructions_stderr" ||
    fail "$client notice omitted the suffixed backup path"

  rm "$instructions"
  ln -s "$HOME/dotfiles-missing/$(basename "$instructions")" "$instructions"
  "$installer"
  [[ -L "$instructions" ]] || fail "dangling $client instructions symlink was replaced"
  [[ "$(readlink "$instructions")" == "$HOME/dotfiles-missing/$(basename "$instructions")" ]] ||
    fail "dangling $client instructions symlink target changed"
  [[ ! -f "$instructions" ]] || fail "dangling $client instructions became a regular file"

  rm "$instructions"
  mkdir "$instructions"
  "$installer"
  [[ -d "$instructions" ]] || fail "$client instructions directory was replaced"
  rmdir "$instructions"
  mkfifo "$instructions"
  "$installer"
  [[ -p "$instructions" ]] || fail "$client instructions FIFO was replaced"
  rm "$instructions"
  instructions_target="$temp_root/$client-instructions-target"
  printf '# user-owned symlink target\n' > "$instructions_target"
  ln -s "$instructions_target" "$instructions"
  "$installer"
  [[ -L "$instructions" && "$(readlink "$instructions")" == "$instructions_target" ]] ||
    fail "live $client instructions symlink was changed"
  assert_line '# user-owned symlink target' "$instructions_target"
done

# Codex reads global instructions only from ~/.codex/AGENTS.md, so the installer
# links that path to the shared file instead of keeping a second copy.
(
  export HOME="$temp_root/codex-instructions-link"
  mkdir -p "$HOME"
  link="$HOME/.codex/AGENTS.md"
  shared="$HOME/.agents/AGENTS.md"
  link_stdout="$temp_root/codex-link-stdout"
  link_stderr="$temp_root/codex-link-stderr"

  assert_shared_link() {
    [[ -L "$link" && "$(readlink "$link")" == "$shared" ]] ||
      fail "$1: ~/.codex/AGENTS.md is not a symlink to ~/.agents/AGENTS.md"
  }

  # Fresh machine: no ~/.codex yet.
  install_agents_instructions
  install_codex_instructions_link > "$link_stdout" 2> "$link_stderr"
  assert_shared_link "fresh install"
  cmp -s "$repo_root/agents/config/AGENTS.md" "$link" ||
    fail "reading ~/.codex/AGENTS.md did not return the shared instructions"
  [[ ! -s "$link_stdout" && ! -s "$link_stderr" ]] || fail "fresh Codex link printed output"

  # Re-running keeps the link and makes no backup.
  install_codex_instructions_link > "$link_stdout" 2> "$link_stderr"
  assert_shared_link "rerun"
  link_backups=("$link".backup-*)
  [[ ! -e "${link_backups[0]}" ]] || fail "an existing Codex link was backed up"
  [[ ! -s "$link_stdout" && ! -s "$link_stderr" ]] || fail "unchanged Codex link printed output"

  # Refreshing the shared file keeps the link valid.
  printf '# user-owned\n' > "$shared"
  install_agents_instructions 2>/dev/null
  assert_shared_link "shared refresh"
  cmp -s "$repo_root/agents/config/AGENTS.md" "$link" ||
    fail "the Codex link did not follow a refreshed shared file"

  # An existing regular file is backed up, then replaced by the link.
  rm "$link"
  printf '# old codex instructions\n' > "$link"
  chmod 600 "$link"
  install_codex_instructions_link > "$link_stdout" 2> "$link_stderr"
  assert_shared_link "regular file migration"
  link_backups=("$link".backup-*)
  [[ "${#link_backups[@]}" -eq 1 && -f "${link_backups[0]}" && ! -L "${link_backups[0]}" ]] ||
    fail "expected exactly one regular-file backup of the old Codex instructions"
  [[ "$(<"${link_backups[0]}")" == '# old codex instructions' ]] ||
    fail "the Codex instructions backup did not preserve the old content"
  assert_mode 600 "${link_backups[0]}"
  [[ ! -s "$link_stdout" ]] || fail "Codex migration notice went to stdout"
  [[ "$(wc -l < "$link_stderr")" -eq 1 ]] || fail "expected one Codex migration notice"
  grep -Fq "${link_backups[0]}" "$link_stderr" || fail "Codex migration notice omitted the backup path"
  rm "${link_backups[0]}"

  # A symlink to somewhere else is user-owned: leave it, live or dangling, and say so.
  printf '# own\n' > "$temp_root/codex-own-instructions"
  for other_target in "$temp_root/codex-own-instructions" "$HOME/dotfiles-missing/AGENTS.md"; do
    rm "$link"
    ln -s "$other_target" "$link"
    install_codex_instructions_link > "$link_stdout" 2> "$link_stderr"
    [[ -L "$link" && "$(readlink "$link")" == "$other_target" ]] ||
      fail "a user-owned Codex instructions symlink was changed"
    link_backups=("$link".backup-*)
    [[ ! -e "${link_backups[0]}" ]] || fail "a user-owned Codex symlink was backed up"
    [[ ! -s "$link_stdout" && "$(wc -l < "$link_stderr")" -eq 1 ]] ||
      fail "expected one notice for a user-owned Codex symlink"
    grep -Fq "$other_target" "$link_stderr" || fail "Codex symlink notice omitted its target"
  done

  # Directories and other non-files are left alone.
  rm "$link"
  mkdir "$link"
  install_codex_instructions_link 2>/dev/null
  [[ -d "$link" && ! -L "$link" ]] || fail "a Codex instructions directory was replaced"
  rmdir "$link"

  # Codex prefers AGENTS.override.md, so warn that the shared file is shadowed.
  printf '# override\n' > "$HOME/.codex/AGENTS.override.md"
  install_codex_instructions_link > "$link_stdout" 2> "$link_stderr"
  assert_shared_link "override present"
  [[ "$(<"$HOME/.codex/AGENTS.override.md")" == '# override' ]] ||
    fail "the Codex override file was changed"
  [[ ! -s "$link_stdout" ]] || fail "Codex override warning went to stdout"
  grep -Fq "$HOME/.codex/AGENTS.override.md" "$link_stderr" ||
    fail "missing warning about the Codex override file"
)

# --- shared skills and hooks -------------------------------------------------

install_agent_skills
for skills_root in "$HOME/.codex/skills" "$HOME/.claude/skills"; do
  for skill_name in git-proceed github-pr mr-pr-description \
    code-review codebase-design diagnosing-bugs improve-codebase-architecture \
    prototype research tdd pnpm-only; do
    installed_skill="$skills_root/$skill_name/SKILL.md"
    [[ -f "$installed_skill" ]] || fail "missing $skill_name skill in $skills_root"
    diff -r "$repo_root/skills/$skill_name" "$skills_root/$skill_name" >/dev/null ||
      fail "$skill_name skill package drifted while installing to $skills_root"
  done
done

printf 'stale\n' >> "$HOME/.claude/skills/pnpm-only/SKILL.md"
install_agent_skills
if grep -Fq 'stale' "$HOME/.claude/skills/pnpm-only/SKILL.md"; then
  fail "a stale skill copy was not refreshed"
fi
backup_matches=("$HOME"/.claude/skills/*.backup-*)
[[ ! -e "${backup_matches[0]}" ]] ||
  fail "skill backups must not land inside the scanned skills root"
backup_matches=("$HOME"/.claude/skills-backup/pnpm-only.backup-*)
[[ -e "${backup_matches[0]}" ]] || fail "the replaced skill was not backed up"

install_claude_hooks
[[ -f "$HOME/.claude/hooks/git-guard.mjs" ]] || fail "missing git guard hook"
[[ ! -e "$HOME/.claude/hooks/bws-guard.mjs" ]] ||
  fail "the bws guard hook belongs to bws-agent, not this bootstrap"
[[ -f "$HOME/.claude/hooks/npm-guard.mjs" ]] || fail "missing npm guard hook"
# D0035: the install says when either client would run unguarded.
guard_home="$temp_root/guard-home"
(
  HOME="$guard_home"
  mkdir -p "$HOME/.claude/hooks" "$HOME/.codex/hooks"
  if ! command -v node >/dev/null 2>&1; then
    check_git_guard_enabled > /dev/null 2> "$temp_root/guard-warning"
    grep -Fq 'node is unavailable' "$temp_root/guard-warning" || fail "missing Node not reported"
    exit 0
  fi
  check_git_guard_enabled > /dev/null 2> "$temp_root/guard-warning"
  grep -Fq "missing: $HOME/.claude/hooks/git-guard.mjs" "$temp_root/guard-warning" || fail "missing guard not reported"
  touch "$HOME/.claude/hooks/git-guard.mjs" "$HOME/.codex/hooks/git-guard.mjs"
  printf '{ "custom": true }\n' > "$HOME/.claude/settings.json"
  check_git_guard_enabled > /dev/null 2> "$temp_root/guard-warning"
  for expected in "not enabled in $HOME/.claude/settings.json" "not enabled in $HOME/.codex/hooks.json"; do
    grep -Fq "$expected" "$temp_root/guard-warning" || fail "guard warning missing: $expected"
  done
  rm "$HOME/.claude/settings.json"
  install_codex_hooks
  install_claude_settings
  check_git_guard_enabled > /dev/null 2> "$temp_root/guard-warning"
  [[ ! -s "$temp_root/guard-warning" ]] || fail "an enabled guard was reported: $(<"$temp_root/guard-warning")"
  printf '{ "disableAllHooks": true,%s\n' "$(tail -c +2 "$HOME/.claude/settings.json")" > "$HOME/.claude/settings.json.new"
  mv "$HOME/.claude/settings.json.new" "$HOME/.claude/settings.json"
  check_git_guard_enabled > /dev/null 2> "$temp_root/guard-warning"
  grep -Fq "not enabled in $HOME/.claude/settings.json" "$temp_root/guard-warning" || fail "disabled hooks not reported"
)
hook_test_matches=("$HOME"/.claude/hooks/*.test.mjs)
[[ ! -e "${hook_test_matches[0]}" ]] || fail "hook tests must not be installed"

# --- bws-agent reference ------------------------------------------------------

# The fixture installer records what ran, so no real bws-agent code or network
# is involved. BWS_AGENT_DIR wins over the default ~/projects/bws-agent.
bws_agent_fixture="$temp_root/bws-agent-fixture"
mkdir -p "$bws_agent_fixture/scripts" "$HOME/projects/bws-agent/scripts"
printf '#!/usr/bin/env bash\nprintf "override\\n" > "$HOME/bws-agent-marker"\n' \
  > "$bws_agent_fixture/scripts/install.sh"
printf '#!/usr/bin/env bash\nprintf "default\\n" > "$HOME/bws-agent-marker"\n' \
  > "$HOME/projects/bws-agent/scripts/install.sh"

install_bws_agent
assert_line default "$HOME/bws-agent-marker"
BWS_AGENT_DIR="$bws_agent_fixture" install_bws_agent
assert_line override "$HOME/bws-agent-marker"

if BWS_AGENT_DIR="$temp_root/no-such-checkout" install_bws_agent 2> "$temp_root/bws-agent-missing"; then
  fail "a missing bws-agent checkout was ignored"
fi
grep -Fq 'No bws-agent checkout' "$temp_root/bws-agent-missing" ||
  fail "a missing bws-agent checkout was not explained"

printf '#!/usr/bin/env bash\nexit 3\n' > "$bws_agent_fixture/scripts/install.sh"
if BWS_AGENT_DIR="$bws_agent_fixture" install_bws_agent 2>/dev/null; then
  fail "a failing bws-agent installer was ignored"
fi

# A pinned repository is cloned at exactly the pinned commit and wins over the
# default local checkout. A commit that is not in the repository fails.
bws_agent_origin="$temp_root/bws-agent-origin"
mkdir -p "$bws_agent_origin/scripts"
git init --quiet -b main "$bws_agent_origin"
printf '#!/usr/bin/env bash\nprintf "pinned\\n" > "$HOME/bws-agent-marker"\n' \
  > "$bws_agent_origin/scripts/install.sh"
git -C "$bws_agent_origin" add scripts/install.sh
git -C "$bws_agent_origin" -c user.name=test -c user.email=test@example.com \
  commit --quiet -m 'add installer'
(
  BWS_AGENT_REPO="$bws_agent_origin"
  BWS_AGENT_COMMIT="$(git -C "$bws_agent_origin" rev-parse HEAD)"
  install_bws_agent
  assert_line pinned "$HOME/bws-agent-marker"

  BWS_AGENT_COMMIT="0000000000000000000000000000000000000000"
  if install_bws_agent 2>/dev/null; then
    fail "an unknown bws-agent commit was accepted"
  fi
)
rm -rf -- "$HOME/projects" "$HOME/bws-agent-marker"

# --- pnpm supply-chain hardening --------------------------------------------

pnpm_stub_dir="$temp_root/pnpm-stub"
mkdir -p "$pnpm_stub_dir"
# The stub reports its version, and for `pnpm config get globalconfig` the file
# in PNPM_TEST_GLOBALCONFIG, standing in for the platform's real location.
write_pnpm_stub() {
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'if [ "$*" = "config get globalconfig" ]; then printf "%s\n" "$PNPM_TEST_GLOBALCONFIG"; exit 0; fi'
    printf '%s\n' "printf '%s\\n' \"$1\""
  } > "$pnpm_stub_dir/pnpm"
  chmod +x "$pnpm_stub_dir/pnpm"
}

write_pnpm_stub 11.17.0
pnpm_config="$HOME/.config/pnpm/config.yaml"
export PNPM_TEST_GLOBALCONFIG="$pnpm_config"
mkdir -p "$(dirname "$pnpm_config")"
printf 'storeDir: /tmp/pnpm-store\n' > "$pnpm_config"

PATH="$pnpm_stub_dir:$PATH" configure_pnpm_security
assert_mode 600 "$pnpm_config"
assert_line 'minimumReleaseAge: 10080' "$pnpm_config"
assert_line 'minimumReleaseAgeStrict: true' "$pnpm_config"
assert_line 'blockExoticSubdeps: true' "$pnpm_config"
assert_line 'strictDepBuilds: true' "$pnpm_config"
assert_line 'storeDir: /tmp/pnpm-store' "$pnpm_config"

# A second run must refresh the managed keys instead of appending duplicates,
# and must preserve unrelated user-owned settings.
PATH="$pnpm_stub_dir:$PATH" configure_pnpm_security
managed_count="$(grep -c '^minimumReleaseAge:' "$pnpm_config")"
[[ "$managed_count" -eq 1 ]] ||
  fail "pnpm hardening keys were duplicated on re-run ($managed_count copies)"
assert_line 'storeDir: /tmp/pnpm-store' "$pnpm_config"

# Guards B0027: the settings go to the file pnpm says it reads, such as
# ~/Library/Preferences/pnpm/config.yaml on macOS, not to ~/.config/pnpm. The
# file earlier releases wrote there is reported and left alone.
cp "$pnpm_config" "$temp_root/pnpm-legacy-before"
export PNPM_TEST_GLOBALCONFIG="$HOME/Library/Preferences/pnpm/config.yaml"
PATH="$pnpm_stub_dir:$PATH" configure_pnpm_security > "$temp_root/pnpm-notice"
assert_mode 600 "$PNPM_TEST_GLOBALCONFIG"
assert_mode 700 "$(dirname "$PNPM_TEST_GLOBALCONFIG")"
assert_line 'minimumReleaseAge: 10080' "$PNPM_TEST_GLOBALCONFIG"
assert_line 'strictDepBuilds: true' "$PNPM_TEST_GLOBALCONFIG"
cmp -s "$pnpm_config" "$temp_root/pnpm-legacy-before" ||
  fail "configure_pnpm_security changed a config file pnpm does not read"
grep -Fq "pnpm does not read $pnpm_config" "$temp_root/pnpm-notice" ||
  fail "missing notice about the unused ~/.config/pnpm settings file"

# Output that is not a config.yaml path, such as an older pnpm's "undefined",
# stops the step instead of writing somewhere pnpm does not read.
export PNPM_TEST_GLOBALCONFIG=undefined
if PATH="$pnpm_stub_dir:$PATH" configure_pnpm_security 2>/dev/null; then
  fail "accepted an unexpected pnpm global config path"
fi
[[ ! -e undefined ]] || fail "wrote a pnpm config file named undefined"
export PNPM_TEST_GLOBALCONFIG="$pnpm_config"

write_pnpm_stub 10.15.0
if PATH="$pnpm_stub_dir:$PATH" configure_pnpm_security 2>/dev/null; then
  fail "pnpm older than 11 must be rejected"
fi

# --- git pull rebases instead of merging -------------------------------------

# Point git's global config at a private file so the test can never write the
# real user's ~/.gitconfig, even when the host exports GIT_CONFIG_GLOBAL.
git_rebase_config="$temp_root/git-rebase/gitconfig"
mkdir -p "$(dirname "$git_rebase_config")"
printf '[user]\n\tname = Existing User\n' > "$git_rebase_config"

GIT_CONFIG_GLOBAL="$git_rebase_config" configure_git_rebase > "$temp_root/git-rebase/output"
[[ "$(GIT_CONFIG_GLOBAL="$git_rebase_config" git config --global --get pull.rebase)" == true ]] ||
  fail "configure_git_rebase must set pull.rebase=true when it is unset"
[[ "$(GIT_CONFIG_GLOBAL="$git_rebase_config" git config --global --get user.name)" == 'Existing User' ]] ||
  fail "configure_git_rebase must keep unrelated global git settings"

# A user who chose a value keeps it, and the installer says so.
GIT_CONFIG_GLOBAL="$git_rebase_config" git config --global pull.rebase false
GIT_CONFIG_GLOBAL="$git_rebase_config" configure_git_rebase > "$temp_root/git-rebase/output"
[[ "$(GIT_CONFIG_GLOBAL="$git_rebase_config" git config --global --get pull.rebase)" == false ]] ||
  fail "configure_git_rebase must not replace a pull.rebase value the user set"
grep -Fq 'pull.rebase' "$temp_root/git-rebase/output" ||
  fail "configure_git_rebase must report a pull.rebase value it leaves alone"

# --- uv-managed Python ---------------------------------------------------------

uv_stub_dir="$temp_root/uv-stub"
mkdir -p "$uv_stub_dir"
export UV_LOG="$temp_root/uv.log"
cat > "$uv_stub_dir/uv" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >> "$UV_LOG"
exit "${UV_FAIL:-0}"
STUB
chmod +x "$uv_stub_dir/uv"
: > "$UV_LOG"
PATH="$uv_stub_dir:$PATH" install_python_runtime
assert_line 'python install 3.14' "$UV_LOG"
if PATH="$uv_stub_dir:$PATH" UV_FAIL=19 install_python_runtime; then
  fail "install_python_runtime swallowed a uv failure"
fi
: > "$UV_LOG"
if PATH="$temp_root/no-such-dir" install_python_runtime 2>/dev/null; then
  fail "install_python_runtime accepted a missing uv"
fi
[[ ! -s "$UV_LOG" ]] || fail "install_python_runtime ran without uv"

# --- local bin commands ------------------------------------------------------

# A copy of the npm wrapper earlier releases shipped is removed; a copy the
# user changed is left in place.
mkdir -p "$HOME/.local/bin"
cp "$repo_root/tests/fixtures/legacy-npm-wrapper" "$HOME/.local/bin/npm"
install_local_bin_commands
for command_name in git-proceed agent-records integration-branch suite-slot codex-update pnpm-update machine-update; do
  [[ -x "$HOME/.local/bin/$command_name" ]] || fail "missing $command_name in ~/.local/bin"
done
[[ ! -e "$HOME/.local/bin/npm" ]] || fail "the legacy npm wrapper was not removed"
[[ "$(SUITE_SLOT_TOKEN='' SUITE_SLOT_DIR="$temp_root/slot" "$HOME/.local/bin/suite-slot" echo ran)" == ran ]] ||
  fail "the installed suite-slot did not run its command"

# agent-records runs the tool the records skill installed, and says how to
# install it when no client has the skill.
if command -v node >/dev/null 2>&1; then
  records_home="$temp_root/records-home"
  mkdir -p "$records_home"
  if HOME="$records_home" "$HOME/.local/bin/agent-records" --help >/dev/null 2>&1; then
    fail "agent-records ran without the records skill installed"
  fi
  (HOME="$records_home" install_agent_skills)
  HOME="$records_home" "$HOME/.local/bin/agent-records" --help | grep -Fq 'agent-records check' ||
    fail "agent-records did not run the installed records skill's tool"
  # integration-branch runs the tool the git-proceed skill installed.
  HOME="$records_home" "$HOME/.local/bin/integration-branch" --help | grep -Fq 'Usage: integration-branch' ||
    fail "integration-branch did not run the installed git-proceed skill's tool"
  if HOME="$temp_root/no-skills-home" "$HOME/.local/bin/integration-branch" --help >/dev/null 2>&1; then
    fail "integration-branch ran without the git-proceed skill installed"
  fi
else
  printf 'skipping the agent-records and integration-branch shim tests: node is not installed\n'
fi

printf '#!/bin/sh\n# user-owned npm\n' > "$HOME/.local/bin/npm"
install_local_bin_commands 2>/dev/null
assert_line '# user-owned npm' "$HOME/.local/bin/npm"
rm "$HOME/.local/bin/npm"

# --- update commands (stubbed; no packages or machine state are changed) ------

update_stub_dir="$temp_root/update-stubs"
mkdir -p "$update_stub_dir"
export UPDATE_LOG="$temp_root/update.log"
for tool in pnpm sudo apt; do
  cat > "$update_stub_dir/$tool" <<'STUB'
#!/bin/sh
name="${0##*/}"
pwd > "$UPDATE_LOG.cwd"
printf '%s' "$name" >> "$UPDATE_LOG"
for arg in "$@"; do printf ' <%s>' "$arg" >> "$UPDATE_LOG"; done
printf '\n' >> "$UPDATE_LOG"
if [ "$name" = sudo ] && [ "${2:-}" = update ]; then
  exit "${UPDATE_FAIL:-0}"
fi
exit "${TOOL_FAIL:-0}"
STUB
  chmod +x "$update_stub_dir/$tool"
done

: > "$UPDATE_LOG"
PATH="$update_stub_dir" "$HOME/.local/bin/codex-update"
assert_line 'pnpm <--config.minimum-release-age=0> <add> <-g> <@openai/codex@latest>' "$UPDATE_LOG"
(cd "$temp_root" && PATH="$update_stub_dir" "$HOME/.local/bin/pnpm-update" >/dev/null)
assert_line 'pnpm <--config.minimum-release-age=0> <self-update>' "$UPDATE_LOG"
assert_line '/' "$UPDATE_LOG.cwd"

for name in codex-update pnpm-update; do
  if PATH="$update_stub_dir" TOOL_FAIL=17 "$HOME/.local/bin/$name" > "$temp_root/update-output" 2>&1; then
    fail "$name swallowed a package manager failure"
  else
    [[ "$?" -eq 17 ]] || fail "$name changed the failure exit status"
  fi
  if grep -q 'successfully' "$temp_root/update-output"; then
    fail "$name reported success after a failure"
  fi
done

: > "$UPDATE_LOG"
PATH="$update_stub_dir" "$HOME/.local/bin/machine-update"
printf 'sudo <apt> <update>\nsudo <apt> <upgrade> <-y>\n' > "$temp_root/update-expected"
cmp "$temp_root/update-expected" "$UPDATE_LOG" || fail "machine-update invocation or order changed"

: > "$UPDATE_LOG"
if PATH="$update_stub_dir" UPDATE_FAIL=23 "$HOME/.local/bin/machine-update"; then
  fail "machine-update swallowed an apt update failure"
else
  [[ "$?" -eq 23 ]] || fail "machine-update changed the failure exit status"
fi
printf 'sudo <apt> <update>\n' > "$temp_root/update-expected"
cmp "$temp_root/update-expected" "$UPDATE_LOG" || fail "upgrade ran after failed apt update"

if PATH="$update_stub_dir" TOOL_FAIL=29 "$HOME/.local/bin/machine-update"; then
  fail "machine-update swallowed an apt upgrade failure"
else
  [[ "$?" -eq 29 ]] || fail "machine-update changed the upgrade failure exit status"
fi

rm "$update_stub_dir/apt" "$update_stub_dir/pnpm"
: > "$UPDATE_LOG"
for name in machine-update pnpm-update; do
  if PATH="$update_stub_dir" "$HOME/.local/bin/$name" > "$temp_root/update-output" 2>&1; then
    fail "$name accepted a missing dependency"
  fi
done
[[ ! -s "$UPDATE_LOG" ]] || fail "update ran with a missing dependency"


# --- shell integration -------------------------------------------------------

install_shell_files
for shell_file in common.sh bashrc.custom zshrc.custom profile.custom; do
  [[ -f "$HOME/.config/emi-dev-machines/$shell_file" ]] ||
    fail "missing $shell_file in ~/.config/emi-dev-machines"
done

install_shell_rc_source "$HOME/.bashrc" bashrc.custom
install_shell_rc_source "$HOME/.zshrc" zshrc.custom
assert_line '  . "$HOME/.config/emi-dev-machines/bashrc.custom"' "$HOME/.bashrc"
assert_line '  . "$HOME/.config/emi-dev-machines/zshrc.custom"' "$HOME/.zshrc"

# Re-running must not add a second block.
install_shell_rc_source "$HOME/.bashrc" bashrc.custom
marker_count="$(grep -c '# emi-dev-machines custom commands start' "$HOME/.bashrc")"
[[ "$marker_count" -eq 1 ]] ||
  fail "the bashrc source block was added $marker_count times"

# An existing rc file must be backed up before the block is appended.
printf 'user_owned=1\n' > "$HOME/.zprofile"
install_shell_rc_source "$HOME/.zprofile" zshrc.custom
zprofile_backups=("$HOME"/.zprofile.backup-*)
[[ -e "${zprofile_backups[0]}" ]] || fail "an existing rc file was not backed up"
assert_line 'user_owned=1' "${zprofile_backups[0]}"
assert_line 'user_owned=1' "$HOME/.zprofile"

# A block from before the rename is replaced in place, keeping the rest of the
# file, its mode, and a backup of the old content. Guards B0026: on macOS this
# fails if the multi-line block reaches awk through -v.
legacy_rc="$HOME/.legacy-rc"
cat > "$legacy_rc" <<'EOF'
before=1

# machine-bootstrap custom commands start
if [ -f "$HOME/.config/machine-bootstrap/bashrc.custom" ]; then
  . "$HOME/.config/machine-bootstrap/bashrc.custom"
fi
# machine-bootstrap custom commands end
after=1
EOF
chmod 640 "$legacy_rc"
legacy_stdout="$(install_shell_rc_source "$legacy_rc" bashrc.custom)"
expected_legacy_rc='before=1

# emi-dev-machines custom commands start
if [ -f "$HOME/.config/emi-dev-machines/bashrc.custom" ]; then
  . "$HOME/.config/emi-dev-machines/bashrc.custom"
fi
# emi-dev-machines custom commands end
after=1'
[[ "$(<"$legacy_rc")" == "$expected_legacy_rc" ]] ||
  fail "the legacy rc block was not migrated in place"
assert_mode 640 "$legacy_rc"
legacy_backups=("$legacy_rc".backup-*)
[[ "${#legacy_backups[@]}" -eq 1 ]] || fail "expected one legacy rc backup"
assert_line '# machine-bootstrap custom commands start' "${legacy_backups[0]}"
[[ "$legacy_stdout" == *"backup at ${legacy_backups[0]}"* ]] ||
  fail "the legacy rc migration did not name its backup"
ls "$HOME"/.legacy-rc.?????? >/dev/null 2>&1 &&
  fail "the legacy rc migration left a temporary file"
install_shell_rc_source "$legacy_rc" bashrc.custom
[[ "$(<"$legacy_rc")" == "$expected_legacy_rc" ]] ||
  fail "re-running changed a migrated rc file"

# A legacy start marker without its end marker is left alone.
broken_rc="$HOME/.broken-rc"
printf '# machine-bootstrap custom commands start\nkeep=1\n' > "$broken_rc"
broken_before="$(<"$broken_rc")"
install_shell_rc_source "$broken_rc" bashrc.custom 2>/dev/null
[[ "$(<"$broken_rc")" == "$broken_before" ]] ||
  fail "an unterminated legacy rc block was changed"

# The old shell file directory is reported, never removed.
mkdir -p "$HOME/.config/machine-bootstrap"
legacy_dir_stdout="$(install_shell_files)"
[[ -d "$HOME/.config/machine-bootstrap" ]] ||
  fail "the legacy shell file directory was removed"
[[ "$legacy_dir_stdout" == *"is no longer used"* ]] ||
  fail "the legacy shell file directory was not reported"
rmdir "$HOME/.config/machine-bootstrap"

# --- interactive npm function ------------------------------------------------

# The managed shell block defines an `npm` function that refuses hand-typed
# installs and passes everything else to the real npm. Programs that run npm
# themselves never see the function, so a script run from the same shell
# reaches the real npm even for installs.
#
# The shell block loads Homebrew and fnm and then moves ~/.local/bin to the
# front of PATH, so a Homebrew or fnm npm on the host would shadow a fake npm
# placed anywhere else. Stage the fake in the scratch HOME's ~/.local/bin, and
# add a shadowing npm through a stub fnm so every host runs the case a Mac
# with Homebrew's node hit.
npm_home="$temp_root/npm-home"
npm_stub_dir="$npm_home/.local/bin"
npm_shadow_fnm="$temp_root/npm-shadow-fnm"
mkdir -p "$npm_stub_dir" "$npm_shadow_fnm/bin"
{
  printf '%s\n' '#!/usr/bin/env bash'
  printf '%s\n' 'printf "real-npm %s\n" "$*"'
} > "$npm_stub_dir/npm"
printf '#!/usr/bin/env bash\nprintf "shadow-npm\\n"\n' > "$npm_shadow_fnm/bin/npm"
cat > "$npm_shadow_fnm/fnm" <<EOF
#!/usr/bin/env bash
printf 'export PATH="%s":"\$PATH"\n' '$npm_shadow_fnm/bin'
EOF
chmod +x "$npm_stub_dir/npm" "$npm_shadow_fnm/bin/npm" "$npm_shadow_fnm/fnm"
printf '#!/usr/bin/env bash\nnpm install left-pad\n' > "$npm_home/child.sh"
chmod +x "$npm_home/child.sh"

assert_npm_function() {
  local shell_name="$1"
  local rc_file="$2"

  HOME="$npm_home" FNM_DIR="$npm_shadow_fnm" \
    PATH="/usr/bin:/bin" "$shell_name" -c "
    . '$repo_root/shell/$rc_file'
    for blocked in i install add ci update; do
      npm \"\$blocked\" >/dev/null 2>&1 && exit 1
    done
    [ \"\$(npm --version)\" = 'real-npm --version' ] || exit 2
    [ \"\$(npm run build)\" = 'real-npm run build' ] || exit 3
    [ \"\$(command npm install)\" = 'real-npm install' ] || exit 4
    [ \"\$('$npm_home/child.sh')\" = 'real-npm install left-pad' ] || exit 5
    exit 0
  " || fail "the $shell_name npm function misbehaved (exit $?)"
  printf 'npm function blocks hand-typed installs under %s\n' "$shell_name"
}

assert_npm_function bash bashrc.custom
if command -v zsh >/dev/null 2>&1; then
  assert_npm_function zsh zshrc.custom
else
  printf 'skipping zsh npm function test: zsh is not installed\n'
fi

# --- ~/.local/bin and $PNPM_HOME/bin win over fnm's Node bin -----------------

# Regression test for a shadowing bug seen on a real Mac: the user's own rc file
# had already put ~/.local/bin on PATH, then the managed block loaded a Node
# manager, which prepended its Node bin ahead of it. The shell block must leave
# ~/.local/bin first, and $PNPM_HOME/bin ahead of fnm's bin, so the bootstrap's
# commands and the standalone pnpm win regardless of prior PATH.
shadow_home="$temp_root/shadow-home"
shadow_pnpm_home="$shadow_home/.local/share/pnpm"
shadow_fnm="$temp_root/shadow-fnm"
shadow_fnm_bin="$temp_root/shadow-fnm-multishell/bin"
mkdir -p "$shadow_home/.local/bin" "$shadow_pnpm_home/bin" "$shadow_fnm_bin" "$shadow_fnm"
for shadow_command in codex-update pnpm; do
  printf '#!/usr/bin/env bash\nprintf "fnm-%s\\n"\n' "$shadow_command" > "$shadow_fnm_bin/$shadow_command"
  chmod +x "$shadow_fnm_bin/$shadow_command"
done
printf '#!/usr/bin/env bash\nprintf "local-codex-update\\n"\n' > "$shadow_home/.local/bin/codex-update"
chmod +x "$shadow_home/.local/bin/codex-update"
printf '#!/usr/bin/env bash\nprintf "standalone-pnpm\\n"\n' > "$shadow_pnpm_home/bin/pnpm"
chmod +x "$shadow_pnpm_home/bin/pnpm"
# A stub fnm whose env prepends the fake Node bin, exactly as `fnm env` does.
cat > "$shadow_fnm/fnm" <<EOF
#!/usr/bin/env bash
printf 'export PATH="%s":"\$PATH"\n' '$shadow_fnm_bin'
printf 'export FNM_MULTISHELL_PATH="%s"\n' '${shadow_fnm_bin%/bin}'
EOF
chmod +x "$shadow_fnm/fnm"
shadow_expected="$shadow_home/.local/bin/codex-update
$shadow_pnpm_home/bin/pnpm"

# Reproduce the real machine: ~/.local/bin already on PATH before the block runs.
resolved_commands="$(HOME="$shadow_home" PNPM_HOME="$shadow_pnpm_home" FNM_DIR="$shadow_fnm" \
  PATH="$shadow_home/.local/bin:/usr/bin:/bin" bash -c "
    . '$repo_root/shell/bashrc.custom'
    command -v codex-update
    command -v pnpm
  ")"
[[ "$resolved_commands" == "$shadow_expected" ]] ||
  fail "bootstrap commands shadowed after fnm load; resolved to: $resolved_commands"
printf '~/.local/bin and $PNPM_HOME/bin win over fnm bin after the managed shell block\n'

# The latest Go in /usr/local/go must win over an apt golang-go in /usr/bin,
# while ~/.local/bin keeps the front. The location is fixed, so this runs only
# on a host that has it.
if [[ -x /usr/local/go/bin/go ]]; then
  go_path_order="$(HOME="$shadow_home" FNM_DIR="$shadow_fnm" \
    PATH="/usr/bin:/bin:/usr/local/go/bin" bash -c "
      . '$repo_root/shell/bashrc.custom'
      printf '%s\n' \"\$PATH\" | tr ':' '\n' | grep -nxE '/usr/local/go/bin|/usr/bin|$shadow_home/.local/bin' | cut -d: -f2 | tr '\n' ' '
    ")"
  [[ "$go_path_order" == "$shadow_home/.local/bin /usr/local/go/bin /usr/bin " ]] ||
    fail "unexpected Go PATH order after the managed shell block: $go_path_order"
  printf '/usr/local/go/bin wins over /usr/bin after the managed shell block\n'
  # macOS keeps Homebrew's go ahead of a go.dev .pkg in /usr/local/go (B0003;
  # skipped where /usr/local/go is absent, so not its Guard).
  go_path_order_macos="$(HOME="$shadow_home" FNM_DIR="$shadow_fnm" \
    PATH="/usr/bin:/bin:/usr/local/go/bin" bash -c "
      OSTYPE=darwin23
      . '$repo_root/shell/bashrc.custom'
      printf '%s\n' \"\$PATH\" | tr ':' '\n' | grep -nxE '/usr/local/go/bin|/usr/bin' | cut -d: -f2 | tr '\n' ' '
    ")"
  [[ "$go_path_order_macos" == "/usr/bin /usr/local/go/bin " ]] ||
    fail "the managed shell block moved /usr/local/go/bin forward on macOS: $go_path_order_macos"
else
  printf 'skipping Go PATH order test: /usr/local/go is not installed\n'
fi

if command -v zsh >/dev/null 2>&1; then
  resolved_commands_zsh="$(HOME="$shadow_home" PNPM_HOME="$shadow_pnpm_home" FNM_DIR="$shadow_fnm" \
    PATH="$shadow_home/.local/bin:/usr/bin:/bin" zsh -c "
      . '$repo_root/shell/zshrc.custom'
      command -v codex-update
      command -v pnpm
    ")"
  [[ "$resolved_commands_zsh" == "$shadow_expected" ]] ||
    fail "bootstrap commands shadowed after fnm load under zsh; resolved to: $resolved_commands_zsh"
  printf '~/.local/bin and $PNPM_HOME/bin win over fnm bin under zsh too\n'
fi

# --- fnm's Node wins over Homebrew's node ------------------------------------

# Regression test for a real Mac where Homebrew had installed node as a formula
# dependency (B0001), then with nvm's Node, now with fnm's. Homebrew's shellenv
# can leave /opt/homebrew/bin ahead of the managed Node's bin. Stage that end
# state directly: a Homebrew-like bin with its own node sits ahead of fnm's
# per-shell bin, and the stub fnm only reports FNM_MULTISHELL_PATH without
# prepending it. The shell block must still resolve fnm's.
brew_node_home="$temp_root/brew-node-home"
brew_node_bin="$temp_root/brew-node-prefix/bin"
brew_node_fnm="$temp_root/brew-node-fnm"
brew_node_fnm_bin="$temp_root/brew-node-multishell/bin"
mkdir -p "$brew_node_home" "$brew_node_bin" "$brew_node_fnm" "$brew_node_fnm_bin"
printf '#!/usr/bin/env bash\nprintf "brew-node\\n"\n' > "$brew_node_bin/node"
printf '#!/usr/bin/env bash\nprintf "fnm-node\\n"\n' > "$brew_node_fnm_bin/node"
cat > "$brew_node_fnm/fnm" <<EOF
#!/usr/bin/env bash
printf 'export FNM_MULTISHELL_PATH="%s"\n' '${brew_node_fnm_bin%/bin}'
EOF
chmod +x "$brew_node_bin/node" "$brew_node_fnm_bin/node" "$brew_node_fnm/fnm"

resolved_node="$(HOME="$brew_node_home" FNM_DIR="$brew_node_fnm" \
  PATH="$brew_node_bin:$brew_node_fnm_bin:/usr/bin:/bin" bash -c "
    . '$repo_root/shell/bashrc.custom'
    command -v node
  ")"
# Guards B0001: the managed Node, now fnm's, must win over Homebrew's.
[[ "$resolved_node" == "$brew_node_fnm_bin/node" ]] ||
  fail "Homebrew node shadowed fnm node; resolved to: $resolved_node"
printf 'fnm node wins over Homebrew node after the managed shell block\n'

if command -v zsh >/dev/null 2>&1; then
  resolved_node_zsh="$(HOME="$brew_node_home" FNM_DIR="$brew_node_fnm" \
    PATH="$brew_node_bin:$brew_node_fnm_bin:/usr/bin:/bin" zsh -c "
      . '$repo_root/shell/zshrc.custom'
      command -v node
    ")"
  [[ "$resolved_node_zsh" == "$brew_node_fnm_bin/node" ]] ||
    fail "Homebrew node shadowed fnm node under zsh; resolved to: $resolved_node_zsh"
  printf 'fnm node wins over Homebrew node under zsh too\n'
fi

# --- fnm's Node in new shells -------------------------------------------------

# The managed shell block loads fnm from its data directory on Ubuntu. Its per-shell bin
# must win over a directory the user's rc put first, such as fnm's `default`
# alias bin, so `fnm use` takes effect, while ~/.local/bin shims still win.
fnm_shell_home="$temp_root/fnm-shell-home"
fnm_shell_dir="$fnm_shell_home/.local/share/fnm"
fnm_shell_multishell="$temp_root/fnm-multishell"
fnm_shell_default_bin="$fnm_shell_dir/aliases/default/bin"
mkdir -p "$fnm_shell_home/.local/bin" "$fnm_shell_multishell/bin" "$fnm_shell_default_bin"
printf '#!/usr/bin/env bash\nprintf "shim-pnpm\\n"\n' > "$fnm_shell_home/.local/bin/pnpm"
printf '#!/usr/bin/env bash\nprintf "fnm-node\\n"\n' > "$fnm_shell_multishell/bin/node"
printf '#!/usr/bin/env bash\nprintf "default-node\\n"\n' > "$fnm_shell_default_bin/node"
cat > "$fnm_shell_dir/fnm" <<EOF
#!/usr/bin/env bash
[ "\$*" = "env --use-on-cd --shell \$4" ] || exit 1
printf 'export PATH="%s/bin":"\$PATH"\n' '$fnm_shell_multishell'
printf 'export FNM_MULTISHELL_PATH="%s"\n' '$fnm_shell_multishell'
printf 'export FNM_TEST_SHELL="%s"\n' "\$4"
EOF
chmod +x "$fnm_shell_home/.local/bin/pnpm" "$fnm_shell_multishell/bin/node" \
  "$fnm_shell_default_bin/node" "$fnm_shell_dir/fnm"

assert_fnm_shell() {
  local shell_name="$1"
  local rc_file="$2"
  local resolved

  resolved="$(env -u FNM_DIR -u FNM_MULTISHELL_PATH HOME="$fnm_shell_home" \
    PATH="$fnm_shell_default_bin:/usr/bin:/bin" "$shell_name" -c "
      . '$repo_root/shell/$rc_file'
      printf '%s %s %s %s\n' \"\$(command -v node)\" \"\$(command -v pnpm)\" \
        \"\$(command -v fnm)\" \"\$FNM_TEST_SHELL\"
    ")"
  [[ "$resolved" == "$fnm_shell_multishell/bin/node $fnm_shell_home/.local/bin/pnpm $fnm_shell_dir/fnm $shell_name" ]] ||
    fail "the $shell_name shell block did not load fnm; resolved: $resolved"
  printf 'the %s shell block loads fnm and keeps its Node ahead of the default alias\n' "$shell_name"
}

assert_fnm_shell bash bashrc.custom
if command -v zsh >/dev/null 2>&1; then
  assert_fnm_shell zsh zshrc.custom
else
  printf 'skipping zsh fnm test: zsh is not installed\n'
fi

# A Mac whose own rc still loads nvm keeps nvm's Node bin on PATH and NVM_BIN
# set. fnm is the only Node manager the installers set up (D0032), so the
# managed block must put fnm's Node ahead of nvm's.
rc_nvm_bin="$temp_root/rc-nvm/versions/node/v24/bin"
mkdir -p "$rc_nvm_bin" "$fnm_shell_multishell/bin"
printf '#!/usr/bin/env bash\nprintf "nvm-node\\n"\n' > "$rc_nvm_bin/node"
chmod +x "$rc_nvm_bin/node"
resolved_over_nvm="$(env -u FNM_MULTISHELL_PATH HOME="$fnm_shell_home" NVM_BIN="$rc_nvm_bin" \
  FNM_DIR="$fnm_shell_dir" PATH="$rc_nvm_bin:/usr/bin:/bin" bash -c "
    . '$repo_root/shell/bashrc.custom'
    command -v node
  ")"
[[ "$resolved_over_nvm" == "$fnm_shell_multishell/bin/node" ]] ||
  fail "an nvm Node from the user's rc shadowed fnm's; resolved: $resolved_over_nvm"
printf "fnm node wins over an nvm node the user's rc loaded\n"

# On macOS fnm comes from Homebrew, so the block loads Homebrew's fnm when fnm's
# data directory holds none. Call the loader directly with a fake Homebrew
# prefix: the full block would run the host's real brew shellenv.
brew_fnm_prefix="$temp_root/brew-fnm-prefix"
mkdir -p "$brew_fnm_prefix/bin" "$temp_root/no-fnm/fnm"
cp "$fnm_shell_dir/fnm" "$brew_fnm_prefix/bin/fnm"
resolved_brew_fnm="$(env -u FNM_MULTISHELL_PATH -u FNM_TEST_SHELL HOME="$fnm_shell_home" \
  FNM_DIR="$temp_root/no-fnm" HOMEBREW_PREFIX="$brew_fnm_prefix" PATH="/usr/bin:/bin" bash -c "
    . '$repo_root/shell/common.sh'
    emi_dev_machines_load_fnm bash
    printf '%s %s\n' \"\$(command -v node)\" \"\${FNM_TEST_SHELL:-}\"
  ")"
[[ "$resolved_brew_fnm" == "$fnm_shell_multishell/bin/node bash" ]] ||
  fail "the shell block did not load Homebrew's fnm; resolved: $resolved_brew_fnm"
# Without fnm in either place the loader is a no-op.
resolved_no_fnm="$(env -u FNM_MULTISHELL_PATH HOME="$fnm_shell_home" FNM_DIR="$temp_root/no-fnm" \
  HOMEBREW_PREFIX="$temp_root/no-brew" PATH="/usr/bin:/bin" bash -c "
    . '$repo_root/shell/common.sh'
    emi_dev_machines_load_fnm bash
    printf '%s\n' \"\${FNM_MULTISHELL_PATH:-none}\"
  ")"
[[ "$resolved_no_fnm" == none ]] || fail "the fnm loader ran without an fnm: $resolved_no_fnm"
printf "the shell block loads Homebrew's fnm and skips a missing one\n"

# --- fnm's Node in login shells ----------------------------------------------

# Editors and remote launchers start login shells that skip the interactive part
# of ~/.bashrc, so the Ubuntu installer also sources profile.custom from
# ~/.profile. It puts fnm's default Node on PATH there, under plain sh too, so
# the enabled agent hooks can run `node`, and leaves a shell that already
# loaded fnm alone.
(
  source "$repo_root/scripts/install.sh"
  export HOME="$temp_root/profile-home"
  mkdir -p "$HOME"
  printf 'user_profile=1\n' > "$HOME/.profile"
  install_shell_integration >/dev/null
  assert_line 'user_profile=1' "$HOME/.profile"
  assert_line '  . "$HOME/.config/emi-dev-machines/profile.custom"' "$HOME/.profile"
  assert_line '  . "$HOME/.config/emi-dev-machines/bashrc.custom"' "$HOME/.bashrc"
  profile_backups=("$HOME"/.profile.backup-*)
  [[ -e "${profile_backups[0]}" ]] || fail "~/.profile was not backed up before the block was added"
)

profile_home="$temp_root/profile-node-home"
profile_default_bin="$profile_home/.local/share/fnm/aliases/default/bin"
mkdir -p "$profile_default_bin"
printf '#!/bin/sh\necho default-node\n' > "$profile_default_bin/node"
chmod +x "$profile_default_bin/node"
resolved_login_node="$(env -u FNM_DIR -u FNM_MULTISHELL_PATH HOME="$profile_home" \
  PATH="/usr/bin:/bin" sh -c ". '$repo_root/shell/profile.custom'; command -v node")"
# Guards B0009: login shells reach fnm's default Node.
[[ "$resolved_login_node" == "$profile_default_bin/node" ]] ||
  fail "profile.custom did not put fnm's default Node on PATH; resolved: $resolved_login_node"
loaded_path="$(env -u FNM_DIR HOME="$profile_home" FNM_MULTISHELL_PATH="$temp_root/loaded" \
  PATH="/usr/bin:/bin" sh -c ". '$repo_root/shell/profile.custom'; printf '%s' \"\$PATH\"")"
[[ "$loaded_path" == "/usr/bin:/bin" ]] ||
  fail "profile.custom changed PATH in a shell that already loaded fnm: $loaded_path"
twice_path="$(env -u FNM_DIR -u FNM_MULTISHELL_PATH HOME="$profile_home" PATH="/usr/bin:/bin" sh -c "
  . '$repo_root/shell/profile.custom'; . '$repo_root/shell/profile.custom'; printf '%s' \"\$PATH\"")"
[[ "$twice_path" == "$profile_default_bin:/usr/bin:/bin" ]] ||
  fail "profile.custom added fnm's default bin more than once: $twice_path"
printf 'profile.custom puts fnm default Node on PATH for login shells\n'

# --- git-sync ----------------------------------------------------------------

# git-sync runs against real repositories: a bare origin and a clone whose
# remote branches were deleted after squash merges, a fast-forward merge, and a
# pull request closed without merging. The managed shell block puts Homebrew's
# git ahead of /usr/bin when it exists, which is fine because this uses the real
# git either way.
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
git_home="$temp_root/git-home"
mkdir -p "$git_home"

commit_file() {
  printf '%s\n' "$2" > "$1/$2"
  git -C "$1" add "$2"
  git -C "$1" commit --quiet -m "add $2"
}

# Builds the fixture under $1 and leaves the clone checked out on
# closed-branch, whose pull request was closed without merging, so git-sync
# also has to move the clone off a remote-deleted branch.
make_git_sync_fixture() {
  local root="$1"
  local work="$root/work"
  local branch

  git init --quiet --bare -b main "$root/origin.git"
  git clone --quiet "$root/origin.git" "$work" 2>/dev/null
  git -C "$work" symbolic-ref HEAD refs/heads/main
  commit_file "$work" base
  git -C "$work" push --quiet -u origin main
  git -C "$work" remote set-head origin main

  for branch in ff-merged squash-merged closed-branch clean-worktree dirty-worktree live-branch; do
    git -C "$work" switch --quiet -c "$branch" main
    commit_file "$work" "$branch-1"
    commit_file "$work" "$branch-2"
    git -C "$work" push --quiet -u origin "$branch"
  done
  git -C "$work" switch --quiet main
  git -C "$work" switch --quiet -c local-only
  git -C "$work" switch --quiet main
  # A branch tracking a deleted local branch is [gone] too, but was never on
  # the remote, so git-sync must keep it.
  git -C "$work" branch --quiet local-base main
  git -C "$work" branch --quiet --track stacked local-base
  git -C "$work" branch --quiet -d local-base

  git -C "$work" merge --quiet --ff-only ff-merged
  for branch in squash-merged clean-worktree dirty-worktree; do
    git -C "$work" merge --quiet --squash "$branch" >/dev/null 2>&1
    git -C "$work" commit --quiet -m "squash $branch"
  done
  git -C "$work" push --quiet origin main

  git -C "$work" worktree add --quiet "$root/clean-wt" clean-worktree
  git -C "$work" worktree add --quiet "$root/dirty-wt" dirty-worktree
  printf 'unsaved\n' > "$root/dirty-wt/notes.txt"
  git -C "$work" switch --quiet closed-branch

  for branch in ff-merged squash-merged closed-branch clean-worktree dirty-worktree; do
    git -C "$work" push --quiet origin --delete "$branch"
  done
  # Reset the clone's main so git-sync has a fast-forward to pull.
  git -C "$work" branch --quiet -f main main~3
}

assert_git_sync() {
  local label="$1"
  local root="$2"
  local out="$3"
  local work="$root/work"
  local branch

  for branch in ff-merged squash-merged closed-branch clean-worktree; do
    git -C "$work" show-ref --verify --quiet "refs/heads/$branch" &&
      fail "git-sync under $label kept remote-deleted branch $branch"
  done
  for branch in dirty-worktree live-branch local-only stacked; do
    git -C "$work" show-ref --verify --quiet "refs/heads/$branch" ||
      fail "git-sync under $label deleted $branch"
  done
  [[ ! -e "$root/clean-wt" ]] || fail "git-sync under $label kept a clean worktree"
  [[ -f "$root/dirty-wt/notes.txt" ]] || fail "git-sync under $label removed a dirty worktree"
  [[ "$(git -C "$work" symbolic-ref --short HEAD)" == main ]] ||
    fail "git-sync under $label did not move the clone to main"
  [[ "$(git -C "$work" rev-parse main)" == "$(git -C "$work" rev-parse origin/main)" ]] ||
    fail "git-sync under $label did not fast-forward main"
  assert_line 'Deleting merged branch: ff-merged' "$out"
  assert_line 'Deleting squash-merged branch: squash-merged' "$out"
  assert_line 'Deleting squash-merged branch: clean-worktree' "$out"
  assert_line 'Deleting unmerged branch: closed-branch' "$out"
  assert_line "Keeping dirty-worktree: its worktree at $root/dirty-wt has uncommitted or untracked changes." "$out"
  printf 'git-sync works under %s\n' "$label"
}

# Runs git-sync from $3 under shell $1, sourcing managed rc file $2.
run_git_sync() {
  local shell="$1"
  local rc_file="$2"
  local dir="$3"
  local out="$4"

  (
    cd "$dir"
    HOME="$git_home" PATH="/usr/bin:/bin" "$shell" -c "
      . '$repo_root/shell/$rc_file'
      git-sync --unexpected >/dev/null 2>&1 && exit 1
      git-sync
    "
  ) > "$out" 2>&1 ||
    fail "$shell git-sync failed or accepted an unexpected argument: $(cat "$out")"
}

# Run from a linked worktree, git-sync keeps a remote-deleted branch that is
# checked out in the main worktree, and the dirty current worktree's branch,
# instead of failing on them.
assert_git_sync_from_linked_worktree() {
  local shell="$1"
  local rc_file="$2"
  local root="$3"
  local out="$root/linked.out"
  local work="$root/work"
  local branch

  git -C "$work" switch --quiet -c primary-gone main
  git -C "$work" push --quiet -u origin primary-gone
  git -C "$work" push --quiet origin --delete primary-gone
  run_git_sync "$shell" "$rc_file" "$root/dirty-wt" "$out"
  for branch in primary-gone dirty-worktree; do
    git -C "$work" show-ref --verify --quiet "refs/heads/$branch" ||
      fail "git-sync under $shell deleted $branch from a linked worktree"
  done
  assert_line 'Keeping dirty-worktree: this worktree has uncommitted or untracked changes.' "$out"
  assert_line "Keeping primary-gone: it is checked out in the main worktree at $work. Run git-sync there." "$out"
  printf 'git-sync keeps other checkouts'"'"' branches under %s\n' "$shell"
}

# zsh is the macOS default login shell, so the zsh snippet gets the same test
# wherever zsh is available.
for git_sync_shell in bash zsh; do
  if ! command -v "$git_sync_shell" >/dev/null 2>&1; then
    printf 'skipping %s git-sync test: %s is not installed\n' "$git_sync_shell" "$git_sync_shell"
    continue
  fi
  git_root="$temp_root/git-sync-$git_sync_shell"
  make_git_sync_fixture "$git_root"
  run_git_sync "$git_sync_shell" "${git_sync_shell}rc.custom" "$git_root/work" "$git_root/sync.out"
  assert_git_sync "$git_sync_shell" "$git_root" "$git_root/sync.out"
  assert_git_sync_from_linked_worktree "$git_sync_shell" "${git_sync_shell}rc.custom" "$git_root"
done

# --- installer entrypoints ---------------------------------------------------

for installer in install.sh install-macos.sh; do
  "$repo_root/scripts/$installer" --check >/dev/null
  if "$repo_root/scripts/$installer" --check unexpected >/dev/null 2>&1; then
    fail "$installer check mode accepted unexpected arguments"
  fi
  if "$repo_root/scripts/$installer" unexpected >/dev/null 2>&1; then
    fail "$installer accepted unexpected arguments"
  fi
done

# Each installer must refuse the other platform rather than running apt or brew
# on a host that has neither. A fake `uname` drives require_platform without
# reaching any install step.
uname_stub_dir="$temp_root/uname-stub"
mkdir -p "$uname_stub_dir"
write_uname_stub() {
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'if [[ "${1:-}" == "-s" ]]; then'
    printf '%s\n' "  printf '%s\\n' \"$1\""
    printf '%s\n' '  exit 0'
    printf '%s\n' 'fi'
    printf '%s\n' "exec '$real_uname' \"\$@\""
  } > "$uname_stub_dir/uname"
  chmod +x "$uname_stub_dir/uname"
}

assert_platform_refusal() {
  local installer="$1"
  local reported_kernel="$2"

  write_uname_stub "$reported_kernel"
  if PATH="$uname_stub_dir:$PATH" bash -c "
    set -euo pipefail
    source '$repo_root/scripts/$installer'
    require_platform
  " >/dev/null 2>&1; then
    fail "$installer must refuse to run on $reported_kernel"
  fi
}

assert_platform_refusal install.sh Darwin
assert_platform_refusal install-macos.sh Linux
assert_platform_refusal install.sh SunOS
assert_platform_refusal install-macos.sh SunOS

# install_homebrew must be a no-op when Homebrew is already present: it must not
# download or run the upstream installer. A brew stub satisfies detection, and a
# curl stub records any invocation so the test can prove none happened.
brew_stub_dir="$temp_root/brew-stub"
mkdir -p "$brew_stub_dir"
{
  printf '%s\n' '#!/usr/bin/env bash'
  printf '%s\n' 'exit 0'
} > "$brew_stub_dir/brew"
chmod +x "$brew_stub_dir/brew"

curl_sentinel="$temp_root/curl-was-called"
{
  printf '%s\n' '#!/usr/bin/env bash'
  printf '%s\n' "printf 'called' > '$curl_sentinel'"
  printf '%s\n' 'exit 0'
} > "$brew_stub_dir/curl"
chmod +x "$brew_stub_dir/curl"

if ! PATH="$brew_stub_dir:$PATH" bash -c "
  set -euo pipefail
  source '$repo_root/scripts/install-macos.sh'
  install_homebrew
"; then
  fail "install_homebrew must succeed when Homebrew is already present"
fi
if [[ -e "$curl_sentinel" ]]; then
  fail "install_homebrew downloaded the installer even though brew was present"
fi

printf 'installer behavior checks passed.\n'
