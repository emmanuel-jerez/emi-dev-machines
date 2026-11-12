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

# Node is managed with fnm on Ubuntu rather than a system package, so the
# machine keeps one user-owned Node installation that a developer can switch
# per project. fnm ships one binary per architecture in a release zip, pinned
# here by the zip's SHA-256. Bump the version and both hashes together: the
# release page lists each asset's digest, and hashing the saved zip must agree.
FNM_VERSION="1.39.0"
FNM_X64_ZIP_SHA256="7807664f39d39fc518da1c35ba0181e4b3267603c4b1dedeb4b5fc6ae440a224"
FNM_ARM64_ZIP_SHA256="4eaff58b2c5bf30d0934027572dd0b5bbb60d2a1af309230b53662d4b1d45599"
# Go follows the newest stable release that go.dev announces, so no version or
# archive checksum is checked in. What is checked in is the signer: every Go
# release archive carries a detached signature from Google's Linux package
# signing key, and install_go accepts an archive only when that signature
# verifies with a subkey of this primary key.
GO_SIGNING_KEY_FINGERPRINT="EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796"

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

install_system_packages() {
  sudo apt update
  # Go comes from go.dev, not apt; see install_go.
  # Python 3 from apt is the system interpreter (`python` included); uv, below,
  # manages newer Python versions and project environments.
  # unzip unpacks the fnm release zip.
  sudo apt install -y ca-certificates curl gnupg jq unattended-upgrades unzip \
    python3 python3-dev python3-pip python3-venv python-is-python3
  configure_unattended_security_updates
}

# fnm's data directory, where fnm's own installer puts the binary and where the
# managed shell block loads it from.
fnm_install_dir() {
  printf '%s\n' "${FNM_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/fnm}"
}

# The fnm every installer step uses: an executable fnm on PATH, otherwise the
# one in fnm_install_dir, whether or not it exists yet. bash's `command -v`
# also reports a non-executable file on PATH, so that case is checked here.
installed_fnm() {
  local existing

  existing="$(command -v fnm 2>/dev/null)" || existing=""
  if [[ "$existing" == /* && -f "$existing" && -x "$existing" ]]; then
    printf '%s\n' "$existing"
  else
    printf '%s/fnm\n' "$(fnm_install_dir)"
  fi
}

# Install fnm into fnm_install_dir unless installed_fnm already runs. The shell
# block loads `fnm env`, so this step never edits rc files.
install_fnm() (
  set -e
  local fnm_dir destination archive checksum existing actual temp_dir

  fnm_dir="$(fnm_install_dir)"
  destination="$fnm_dir/fnm"
  existing="$(installed_fnm)"
  if [[ -f "$existing" && -x "$existing" ]]; then
    return 0
  fi
  if [[ -e "$destination" || -L "$destination" ]]; then
    printf 'Refusing to replace existing path %s\n' "$destination" >&2
    return 1
  fi

  case "$(uname -m)" in
    x86_64|amd64)
      archive=fnm-linux.zip
      checksum="$FNM_X64_ZIP_SHA256"
      ;;
    aarch64|arm64)
      archive=fnm-arm64.zip
      checksum="$FNM_ARM64_ZIP_SHA256"
      ;;
    *)
      printf 'Unsupported fnm architecture: %s\n' "$(uname -m)" >&2
      return 1
      ;;
  esac

  # Stage beside the destination so publication is a rename, and a failed
  # download never leaves a partial fnm that blocks the next attempt.
  mkdir -p "$fnm_dir" || return 1
  temp_dir="$(mktemp -d "$fnm_dir/.fnm-install.XXXXXX")" || return 1
  trap 'rm -rf -- "$temp_dir"' EXIT
  trap 'exit 1' HUP INT TERM
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/$archive" \
    "https://github.com/Schniz/fnm/releases/download/v$FNM_VERSION/$archive" || return 1
  actual="$(sha256sum "$temp_dir/$archive" | awk '{print $1}')"
  if [[ "$actual" != "$checksum" ]]; then
    printf 'fnm checksum verification failed.\n' >&2
    return 1
  fi
  if [[ "$(unzip -Z1 "$temp_dir/$archive")" != fnm ]]; then
    printf 'Unexpected fnm archive contents.\n' >&2
    return 1
  fi
  unzip -p "$temp_dir/$archive" fnm > "$temp_dir/fnm" || return 1
  chmod 755 "$temp_dir/fnm" || return 1
  mv "$temp_dir/fnm" "$destination"
)

# A default Node is the developer's choice once fnm has one, so only a machine
# without a default gets the latest LTS; fnm tags it `default` and `lts-latest`.
# The rest of the install then runs with the default Node first on PATH, as
# `nvm use default` arranges on macOS and the shell block does for new shells.
install_node_runtime() {
  local fnm_bin

  fnm_bin="$(installed_fnm)"
  if ! "$fnm_bin" default >/dev/null 2>&1; then
    "$fnm_bin" install --lts
  fi
  node_bin_dir="$("$fnm_bin" exec --using=default -- \
    node -p 'require("node:path").dirname(process.execPath)')"
  : "${node_bin_dir:?fnm did not report the default Node bin directory}"
  prepend_path "$node_bin_dir"
}

# Succeeds when Go version $1 is newer than $2, both spelled like go.dev's
# VERSION file: go1.27.4, go1.28, or a prerelease such as go1.28beta1 or
# go1.28rc2. Prereleases sort betas, then release candidates, below the release.
go_version_newer() {
  awk -v a="${1#go}" -v b="${2#go}" '
    function key(v,  parts, n, stage, suffix) {
      stage = 2
      suffix = ""
      if (match(v, /(rc|beta)[0-9]+$/)) {
        suffix = substr(v, RSTART)
        v = substr(v, 1, RSTART - 1)
        stage = (suffix ~ /^rc/) ? 1 : 0
        gsub(/[a-z]/, "", suffix)
      }
      n = split(v, parts, ".")
      return sprintf("%06d%06d%06d%d%06d", parts[1], parts[2], (n > 2 ? parts[3] : 0), stage, suffix + 0)
    }
    BEGIN { exit !(key(a) > key(b)) }
  '
}

# Install the newest stable Go into /usr/local/go, go.dev's documented
# location, and replace an older toolchain there on every run. A symlink, a
# newer toolchain (such as a release candidate), and a directory that is not a
# Go toolchain are left alone. The archive is accepted only after its detached
# signature verifies against GO_SIGNING_KEY_FINGERPRINT.
install_go() (
  set -e
  # Test seam keeps system-path writes inside the temporary-home harness.
  local parent="${EMI_DEV_MACHINES_GO_PARENT_DIR:-/usr/local}"
  local goroot="$parent/go"
  local architecture latest installed="" archive signer archive_version
  local temp_dir staging=""

  architecture="$(dpkg --print-architecture)"
  if [[ "$architecture" != "amd64" && "$architecture" != "arm64" ]]; then
    printf 'Go install does not support the detected architecture: %s\n' "$architecture" >&2
    return 1
  fi

  temp_dir="$(mktemp -d)" || return 1
  # Every exit, including a signal between the two moves below, puts the
  # previous toolchain back when the new one did not land.
  trap '
    if [[ -n "$staging" && -e "$staging/previous" && ! -e "$goroot" ]]; then
      sudo mv "$staging/previous" "$goroot"
    fi
    rm -rf -- "$temp_dir"
    if [[ -n "$staging" ]]; then sudo rm -rf -- "$staging"; fi
  ' EXIT
  trap 'exit 1' HUP INT TERM

  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/VERSION" "https://go.dev/VERSION?m=text" || return 1
  latest="$(head -n 1 "$temp_dir/VERSION")"
  if [[ ! "$latest" =~ ^go[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    printf 'Unexpected latest Go version from go.dev: %s\n' "$latest" >&2
    return 1
  fi

  if [[ -L "$goroot" ]]; then
    printf 'Leaving %s unchanged: it is a symlink.\n' "$goroot" >&2
    return 0
  fi
  if [[ -e "$goroot" ]]; then
    if [[ -f "$goroot/VERSION" && -x "$goroot/bin/go" ]]; then
      installed="$(head -n 1 "$goroot/VERSION")"
    fi
    if [[ ! "$installed" =~ ^go[0-9]+\.[0-9]+(\.[0-9]+|(rc|beta)[0-9]+)?$ ]]; then
      printf 'Refusing to replace %s: it is not a Go toolchain.\n' "$goroot" >&2
      return 1
    fi
    if [[ "$installed" == "$latest" ]]; then
      return 0
    fi
    if go_version_newer "$installed" "$latest"; then
      printf 'Leaving %s at %s, newer than the latest stable %s.\n' \
        "$goroot" "$installed" "$latest" >&2
      return 0
    fi
  fi

  archive="$latest.linux-$architecture.tar.gz"
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/$archive" "https://dl.google.com/go/$archive" || return 1
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/$archive.asc" "https://dl.google.com/go/$archive.asc" || return 1
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/signing-key.pub" \
    https://dl.google.com/dl/linux/linux_signing_key.pub || return 1

  # VALIDSIG's last field is the primary key of the subkey that signed, so a
  # different key fails even when its signature is good.
  mkdir -m 700 "$temp_dir/gnupg"
  GNUPGHOME="$temp_dir/gnupg" gpg --batch --no-tty --quiet \
    --import "$temp_dir/signing-key.pub" 2>/dev/null || return 1
  signer="$(
    GNUPGHOME="$temp_dir/gnupg" gpg --batch --no-tty --status-fd 1 \
      --verify "$temp_dir/$archive.asc" "$temp_dir/$archive" 2>/dev/null |
      awk '$2 == "VALIDSIG" { print $NF; exit }'
  )" || signer=""
  if [[ "$signer" != "$GO_SIGNING_KEY_FINGERPRINT" ]]; then
    printf 'Go archive signature verification failed for %s.\n' "$archive" >&2
    return 1
  fi
  archive_version="$(tar -xzOf "$temp_dir/$archive" go/VERSION | head -n 1)" || return 1
  if [[ "$archive_version" != "$latest" ]]; then
    printf 'Go archive %s holds %s, not %s.\n' "$archive" "$archive_version" "$latest" >&2
    return 1
  fi

  # Unpack beside the destination, then swap, so a failed unpack leaves the
  # previous toolchain in place. mktemp makes the staging directory private
  # to root; open it so the EXIT trap, running as this user, can see inside.
  sudo install -d -m 755 "$parent"
  staging="$(sudo mktemp -d "$parent/.go-install.XXXXXX")" || return 1
  sudo chmod 755 "$staging"
  sudo tar -C "$staging" --no-same-owner -xzf "$temp_dir/$archive"
  if [[ -e "$goroot" ]]; then
    sudo mv "$goroot" "$staging/previous"
  fi
  sudo mv "$staging/go" "$goroot" || return 1
  printf 'Installed Go %s in %s.\n' "${latest#go}" "$goroot"
)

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
  # Login shells that skip the interactive part of ~/.bashrc, such as those an
  # editor or remote launcher starts, get fnm's default Node from here.
  install_shell_rc_source "$HOME/.profile" profile.custom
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

  # A child cannot change its parent's PATH; expose Claude on the system PATH.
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
  install_go
  install_uv
  install_python_runtime
  install_fnm
  install_node_runtime
  prepare_pnpm_path
  install_pnpm
  configure_pnpm_security
  install_codex
  configure_git_rebase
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
