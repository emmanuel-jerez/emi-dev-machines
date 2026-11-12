#!/usr/bin/env bash
# Ubuntu/Debian installer. macOS uses scripts/install-macos.sh instead.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
timestamp="$(date +%Y%m%d%H%M%S)"

# uv's official installer for one release, pinned by the checksum of the script
# itself. The script names its release, embeds the SHA-256 of every uv archive
# and verifies the one it downloads, and writes the receipt that
# `uv self update` needs. Bump both values together: fetch
# uv-installer.sh from the new release's GitHub assets and hash the saved file.
UV_VERSION="0.13.7"
UV_INSTALLER_SHA256="d263ee68314cf5bea36b08e6bd9e2c4563240d7adb73756cf33af5c199b92db4"

# shellcheck source=scripts/lib/common.sh
. "$repo_root/scripts/lib/common.sh"

require_platform() {
  local kernel
  kernel="$(uname -s)"

  if [[ "$kernel" == "Darwin" ]]; then
    printf 'This installer targets Ubuntu. On macOS run scripts/install-macos.sh instead.\n' >&2
    return 1
  fi

  if [[ "$kernel" != "Linux" ]]; then
    printf 'Unsupported platform for this installer: %s\n' "$kernel" >&2
    return 1
  fi

  if ! command -v apt >/dev/null 2>&1; then
    printf 'This installer requires apt. Ubuntu is the supported Linux distribution.\n' >&2
    return 1
  fi
}

configure_unattended_security_updates() {
  sudo install -m 644 /dev/null /etc/apt/apt.conf.d/20auto-upgrades
  {
    printf 'APT::Periodic::Update-Package-Lists "1";\n'
    printf 'APT::Periodic::Unattended-Upgrade "1";\n'
  } | sudo tee /etc/apt/apt.conf.d/20auto-upgrades >/dev/null

  sudo install -m 644 /dev/null /etc/apt/apt.conf.d/52emi-dev-machines-security-upgrades
  {
    printf '#clear Unattended-Upgrade::Allowed-Origins;\n'
    printf 'Unattended-Upgrade::Allowed-Origins {\n'
    printf '  "${distro_id}:${distro_codename}-security";\n'
    printf '};\n'
    printf 'Unattended-Upgrade::Automatic-Reboot "false";\n'
  } | sudo tee /etc/apt/apt.conf.d/52emi-dev-machines-security-upgrades >/dev/null
}

configure_nodesource_repository() {
  local architecture
  local expected_fingerprint="6F71F525282841EEDAF851B42F59B5F99B1BE0B4"
  local fingerprint
  local temp_dir
  local nodesource_keyring="/usr/share/keyrings/nodesource.gpg"

  architecture="$(dpkg --print-architecture)"
  if [[ "$architecture" != "amd64" && "$architecture" != "arm64" ]]; then
    printf 'NodeSource does not support the detected architecture: %s\n' "$architecture" >&2
    return 1
  fi

  temp_dir="$(mktemp -d)"
  mkdir -m 700 "$temp_dir/gnupg"
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/nodesource-repo.gpg.key" \
    https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key

  fingerprint="$(
    GNUPGHOME="$temp_dir/gnupg" gpg --batch --no-tty --show-keys --with-colons \
      "$temp_dir/nodesource-repo.gpg.key" |
      awk -F: '$1 == "fpr" { print $10; exit }'
  )"
  if [[ "$fingerprint" != "$expected_fingerprint" ]]; then
    printf 'Unexpected NodeSource signing-key fingerprint: %s\n' "$fingerprint" >&2
    return 1
  fi

  GNUPGHOME="$temp_dir/gnupg" gpg --batch --no-tty --dearmor \
    --output "$temp_dir/nodesource.gpg" \
    "$temp_dir/nodesource-repo.gpg.key"
  sudo install -d -m 755 /usr/share/keyrings
  sudo install -m 644 "$temp_dir/nodesource.gpg" "$nodesource_keyring"
  sudo tee /etc/apt/sources.list.d/nodesource.sources >/dev/null <<EOF
Types: deb
URIs: https://deb.nodesource.com/node_24.x
Suites: nodistro
Components: main
Architectures: $architecture
Signed-By: $nodesource_keyring
EOF
  rm -rf -- "$temp_dir"
}

install_system_packages() {
  sudo apt update
  # golang-go rebuilds gh-agent after updates; Go's default GOTOOLCHAIN=auto
  # fetches the newer toolchain gh-agent's go.mod names.
  # Python 3 from apt is the system interpreter (`python` included); uv, below,
  # manages newer Python versions and project environments.
  sudo apt install -y ca-certificates curl gnupg golang-go jq unattended-upgrades \
    python3 python3-dev python3-pip python3-venv python-is-python3
  configure_unattended_security_updates

  if ! command -v node >/dev/null 2>&1 || [[ "$(node --version)" != v24.* ]]; then
    configure_nodesource_repository
    sudo apt update
    sudo apt install -y nodejs
  fi

  export PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"
  mkdir -p "$HOME/.local/bin" "$PNPM_HOME/bin"
  prepend_path "$PNPM_HOME"
  prepend_path "$PNPM_HOME/bin"
  prepend_path "$HOME/.local/bin"

  sudo /usr/bin/npm install --global --ignore-scripts corepack@latest
  sudo /usr/bin/npm uninstall -g pnpm || true
  corepack enable --install-directory "$HOME/.local/bin" pnpm
  corepack install -g pnpm@latest

  if ! command -v codex >/dev/null 2>&1; then
    sudo /usr/bin/npm install --global --ignore-scripts @openai/codex@latest
  fi
}

# Install uv into ~/.local/bin, unless a uv is already on PATH or there. The
# shell integration owns PATH, so the installer must not edit rc files.
install_uv() (
  set -e
  local destination="$HOME/.local/bin/uv"
  local existing actual temp_dir

  # bash's `command -v` also reports a non-executable file on PATH.
  existing="$(command -v uv 2>/dev/null)" || existing=""
  if [[ "$existing" == /* && -f "$existing" && -x "$existing" ]] ||
    [[ -f "$destination" && -x "$destination" ]]; then
    return 0
  fi
  if [[ -e "$destination" || -L "$destination" ]]; then
    printf 'Refusing to replace existing path %s\n' "$destination" >&2
    return 1
  fi

  temp_dir="$(mktemp -d)" || return 1
  trap 'rm -rf -- "$temp_dir"' EXIT
  trap 'exit 1' HUP INT TERM
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/uv-installer.sh" \
    "https://github.com/astral-sh/uv/releases/download/$UV_VERSION/uv-installer.sh" || return 1
  actual="$(sha256sum "$temp_dir/uv-installer.sh" | awk '{print $1}')"
  if [[ "$actual" != "$UV_INSTALLER_SHA256" ]]; then
    printf 'uv installer checksum verification failed.\n' >&2
    return 1
  fi
  mkdir -p "$HOME/.local/bin" || return 1
  UV_INSTALL_DIR="$HOME/.local/bin" UV_NO_MODIFY_PATH=1 \
    sh "$temp_dir/uv-installer.sh" --quiet || return 1
)

install_shell_integration() {
  install_shell_files
  install_shell_rc_source "$HOME/.bashrc" bashrc.custom
}

install_claude_system_link() {
  local launcher="$HOME/.local/bin/claude"
  # Test seam keeps system-path writes inside the temporary-home harness.
  local system_bin_dir="${EMI_DEV_MACHINES_SYSTEM_BIN_DIR:-/usr/local/bin}"
  local system_claude="$system_bin_dir/claude"

  if [[ ! -e "$launcher" || ! -x "$launcher" ]]; then
    return 0
  fi
  if [[ -L "$system_claude" && "$(readlink "$system_claude")" == "$launcher" ]]; then
    return 0
  fi
  if [[ -e "$system_claude" || -L "$system_claude" ]]; then
    printf 'Leaving %s unchanged; run source ~/.bashrc or open a new shell to reach ~/.local/bin/claude.\n' "$system_claude" >&2
    return 0
  fi

  # A child cannot change its parent's PATH; expose Claude like the global Codex.
  sudo install -d -m 755 "$system_bin_dir"
  sudo ln -s "$launcher" "$system_claude"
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
  validate_repository
  install_codex_config
  install_claude_settings
  install_agents_instructions
  install_codex_instructions_link
  install_claude_instructions
  install_system_packages
  install_uv
  install_python_runtime
  configure_pnpm_security
  install_claude_cli
  install_claude_system_link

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
