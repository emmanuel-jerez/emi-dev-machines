#!/usr/bin/env bash
# macOS installer. Ubuntu uses scripts/install.sh instead.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
timestamp="$(date +%Y%m%d%H%M%S)"

# Node is managed with nvm on macOS rather than a system package, so the
# machine keeps one user-owned Node installation that a developer can switch
# per project. The pinned nvm commit is the commit that tag NVM_VERSION points
# at; bump both together and re-verify with:
#   git ls-remote https://github.com/nvm-sh/nvm refs/tags/<tag>^{}
NVM_VERSION="v0.40.6"
NVM_COMMIT="b6cf55f6adf3b953d0e5e00a4049444e300e3af8"
NODE_MAJOR="24"

# shellcheck source=scripts/lib/common.sh
. "$repo_root/scripts/lib/common.sh"

require_platform() {
  local kernel
  kernel="$(uname -s)"

  if [[ "$kernel" == "Linux" ]]; then
    printf 'This installer targets macOS. On Ubuntu run scripts/install.sh instead.\n' >&2
    return 1
  fi

  if [[ "$kernel" != "Darwin" ]]; then
    printf 'Unsupported platform for this installer: %s\n' "$kernel" >&2
    return 1
  fi
}

# The Xcode Command Line Tools are a one-time, GUI-driven install that provides
# git, which is needed to clone this repository at all, so this bootstrap
# verifies them and stops with instructions rather than driving that GUI. It is
# the only manual prerequisite on macOS; Homebrew is installed automatically.
require_manual_prerequisites() {
  if ! xcode-select -p >/dev/null 2>&1; then
    printf 'The Xcode Command Line Tools are required and not installed.\n' >&2
    printf 'Run this, complete the GUI installer, then re-run this script:\n\n' >&2
    printf '  xcode-select --install\n\n' >&2
    return 1
  fi
}

# Put Homebrew on this process's PATH, whether it was just installed or was
# already present. On Apple Silicon brew lives in /opt/homebrew, which is not on
# the default PATH, so a machine can have Homebrew yet `command -v brew` fail.
activate_homebrew() {
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi

  local brew_bin
  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$brew_bin" ]]; then
      eval "$("$brew_bin" shellenv)"
      return 0
    fi
  done

  return 1
}

# Homebrew has no version-pinned, signed artifact that stays valid: brew updates
# itself the first time it runs, so a pinned .pkg would be stale immediately and
# pinning buys nothing. Its official installer is the only supported path.
# Download it to a file and run it, rather than piping curl into a shell, so the
# script that executes is on disk first. NONINTERACTIVE=1 stops it prompting for
# confirmation; installing Homebrew is privileged, so it may still prompt once
# for the sudo password.
install_homebrew() {
  if activate_homebrew; then
    return 0
  fi

  local installer
  installer="$(mktemp "${TMPDIR:-/tmp}/brew-install.XXXXXX")"
  curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh \
    -o "$installer"
  NONINTERACTIVE=1 /bin/bash "$installer"
  rm -f -- "$installer"

  if ! activate_homebrew; then
    printf 'Homebrew installation completed but brew is not on PATH.\n' >&2
    return 1
  fi
}

install_homebrew_packages() {
  # macOS already ships curl, unzip, nano, and ssh-keygen, and the Command Line
  # Tools provide git, so Homebrew supplies jq, the Go toolchain that
  # rebuilds gh-agent here, and uv.
  # Go tracks the latest Homebrew release: installed when missing, upgraded on
  # every run otherwise. A formula the user pinned with `brew pin go` keeps its
  # version.
  if ! brew list --formula go >/dev/null 2>&1; then
    brew install go
  elif ! brew list --pinned --formula | grep -Fxq go; then
    brew upgrade go
  fi
  if ! brew list --formula jq >/dev/null 2>&1; then
    brew install jq
  fi
  # uv manages Python versions and project environments. A uv already on PATH,
  # such as a standalone install, is left alone rather than duplicated. Homebrew
  # is the source here, not uv's installer, because Homebrew verifies its
  # bottles and the installer would skip the Apple code-signature check.
  if ! command -v uv >/dev/null 2>&1 && ! brew list --formula uv >/dev/null 2>&1; then
    brew install uv
  fi
}

install_nvm() {
  local nvm_dir="${NVM_DIR:-$HOME/.nvm}"
  local head_commit

  # An existing nvm checkout is user-owned state. Leave whatever version is
  # there alone rather than resetting a directory the developer may have
  # updated or patched.
  if [[ -s "$nvm_dir/nvm.sh" ]]; then
    return 0
  fi

  if [[ -e "$nvm_dir" ]]; then
    printf 'Refusing to install nvm: %s exists but contains no nvm.sh.\n' "$nvm_dir" >&2
    return 1
  fi

  git clone --quiet --branch "$NVM_VERSION" --depth 1 \
    https://github.com/nvm-sh/nvm.git "$nvm_dir"

  head_commit="$(git -C "$nvm_dir" rev-parse HEAD)"
  if [[ "$head_commit" != "$NVM_COMMIT" ]]; then
    printf 'Unexpected nvm commit for %s: expected %s, got %s\n' \
      "$NVM_VERSION" "$NVM_COMMIT" "$head_commit" >&2
    rm -rf -- "$nvm_dir"
    return 1
  fi
}

load_nvm() {
  export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"

  # nvm.sh is a large third-party script that does not promise `nounset`
  # safety, so relax it for the source itself and restore it immediately.
  set +u
  # shellcheck source=/dev/null
  . "$NVM_DIR/nvm.sh"
  set -u
}

install_node_runtime() {
  load_nvm
  nvm install "$NODE_MAJOR"
  nvm alias default "$NODE_MAJOR"
  nvm use default
  : "${NVM_BIN:?nvm did not report an active Node bin directory}"
}

install_node_tooling() {
  local npm_bin="$NVM_BIN/npm"
  local corepack_bin="$NVM_BIN/corepack"

  export PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"
  mkdir -p "$HOME/.local/bin" "$PNPM_HOME/bin"
  prepend_path "$PNPM_HOME"
  prepend_path "$PNPM_HOME/bin"
  prepend_path "$HOME/.local/bin"

  # Call npm and corepack by absolute path so the installs use the Node that
  # nvm just activated, whatever else is on PATH.
  "$npm_bin" install --global --ignore-scripts corepack@latest
  "$npm_bin" uninstall -g pnpm || true
  "$corepack_bin" enable --install-directory "$HOME/.local/bin" pnpm
  "$corepack_bin" install -g pnpm@latest

  if ! command -v codex >/dev/null 2>&1; then
    "$npm_bin" install --global --ignore-scripts @openai/codex@latest
  fi
}

install_shell_integration() {
  install_shell_files
  install_shell_rc_source "$HOME/.zshrc" zshrc.custom

  # zsh is the macOS default login shell. Only wire bash up when the developer
  # already keeps a ~/.bashrc, so the installer does not create shell state
  # nobody asked for.
  if [[ -f "$HOME/.bashrc" ]]; then
    install_shell_rc_source "$HOME/.bashrc" bashrc.custom
  fi
}

main() {
  case "${1:-}" in
  --check)
    if [[ "$#" -ne 1 ]]; then
      printf 'Usage: %s [--check|--skills-only]\n' "${BASH_SOURCE[0]}" >&2
      return 2
    fi
    validate_repository
    printf 'emi-dev-machines installer assets are valid.\n'
    return 0
    ;;
  --skills-only)
    if [[ "$#" -ne 1 ]]; then
      printf 'Usage: %s [--check|--skills-only]\n' "${BASH_SOURCE[0]}" >&2
      return 2
    fi
    validate_repository
    install_agent_skills
    printf 'Refreshed Codex and Claude skills from emi-dev-machines.\n'
    return 0
    ;;
  esac

  if [[ "$#" -ne 0 ]]; then
    printf 'Usage: %s [--check|--skills-only]\n' "${BASH_SOURCE[0]}" >&2
    return 2
  fi

  require_platform
  require_manual_prerequisites
  validate_repository
  install_codex_config
  install_claude_settings
  install_agents_instructions
  install_codex_instructions_link
  install_claude_instructions
  install_homebrew
  install_homebrew_packages
  install_python_runtime
  install_nvm
  install_node_runtime
  install_node_tooling
  configure_pnpm_security
  install_claude_cli

  mkdir -p \
    "$HOME/.local/bin" \
    "$HOME/.config/emi-dev-machines"

  install_agent_skills
  install_claude_hooks
  install_codex_hooks
  install_codex_rules
  install_local_bin_commands
  install_shell_integration
  install_bws_agent || return 1

  printf 'Installed emi-dev-machines assets for %s\n' "${USER:-$(id -un)}"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
