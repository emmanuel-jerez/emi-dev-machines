#!/usr/bin/env bash
(
set -euo pipefail

install_prerequisite_packages() {
  local packages=()

  if ! command -v curl >/dev/null 2>&1; then
    packages+=(curl ca-certificates)
  fi

  # git clones this repository once gh-agent can authenticate it.
  if ! command -v git >/dev/null 2>&1; then
    packages+=(git)
  fi

  # gpg verifies the Go archive below.
  if ! command -v gpg >/dev/null 2>&1; then
    packages+=(gnupg)
  fi

  if ! command -v nano >/dev/null 2>&1; then
    packages+=(nano)
  fi

  # bws-agent's installer needs curl and unzip to download and unpack the
  # pinned bws release, and unzip also unpacks the bws-agent and gh-agent zips.
  if ! command -v unzip >/dev/null 2>&1; then
    packages+=(unzip)
  fi

  if [[ "${#packages[@]}" -gt 0 ]]; then
    sudo apt update
    sudo apt install -y "${packages[@]}"
  fi
}

# Go builds gh-agent before this repository is cloned. Install the newest
# stable release from go.dev into /usr/local/go, accepting the archive only
# when its detached signature verifies with Google's Linux package signing key.
# scripts/install.sh keeps it current afterwards. A machine that already has a
# Go is left alone here.
install_latest_go() (
  local expected_signer="EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796"
  local architecture latest archive signer archive_version temp_dir staging=""

  if command -v go >/dev/null 2>&1 || [[ -e /usr/local/go || -L /usr/local/go ]]; then
    return 0
  fi

  architecture="$(dpkg --print-architecture)"
  if [[ "$architecture" != "amd64" && "$architecture" != "arm64" ]]; then
    printf 'Go install does not support the detected architecture: %s\n' "$architecture" >&2
    return 1
  fi

  temp_dir="$(mktemp -d)"
  trap '
    rm -rf -- "$temp_dir"
    if [[ -n "$staging" ]]; then sudo rm -rf -- "$staging"; fi
  ' EXIT
  trap 'exit 1' HUP INT TERM

  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/VERSION" "https://go.dev/VERSION?m=text"
  latest="$(head -n 1 "$temp_dir/VERSION")"
  if [[ ! "$latest" =~ ^go[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
    printf 'Unexpected latest Go version from go.dev: %s\n' "$latest" >&2
    return 1
  fi

  archive="$latest.linux-$architecture.tar.gz"
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/$archive" "https://dl.google.com/go/$archive"
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/$archive.asc" "https://dl.google.com/go/$archive.asc"
  curl --fail --location --proto '=https' --tlsv1.2 \
    --output "$temp_dir/signing-key.pub" \
    https://dl.google.com/dl/linux/linux_signing_key.pub

  # VALIDSIG's last field is the primary key of the subkey that signed.
  mkdir -m 700 "$temp_dir/gnupg"
  GNUPGHOME="$temp_dir/gnupg" gpg --batch --no-tty --quiet \
    --import "$temp_dir/signing-key.pub" 2>/dev/null
  signer="$(
    GNUPGHOME="$temp_dir/gnupg" gpg --batch --no-tty --status-fd 1 \
      --verify "$temp_dir/$archive.asc" "$temp_dir/$archive" 2>/dev/null |
      awk '$2 == "VALIDSIG" { print $NF; exit }'
  )" || signer=""
  if [[ "$signer" != "$expected_signer" ]]; then
    printf 'Go archive signature verification failed for %s.\n' "$archive" >&2
    return 1
  fi
  archive_version="$(tar -xzOf "$temp_dir/$archive" go/VERSION | head -n 1)"
  if [[ "$archive_version" != "$latest" ]]; then
    printf 'Go archive %s holds %s, not %s.\n' "$archive" "$archive_version" "$latest" >&2
    return 1
  fi

  # Unpack beside /usr/local/go and move it into place, so an interrupted
  # unpack never leaves a partial toolchain there.
  staging="$(sudo mktemp -d /usr/local/.go-install.XXXXXX)"
  sudo tar -C "$staging" --no-same-owner -xzf "$temp_dir/$archive"
  sudo mv "$staging/go" /usr/local/go
)

main() {
  install_prerequisite_packages
  install_latest_go

  printf 'Prerequisites installed.\n\n'
  if [[ -x /usr/local/go/bin/go ]]; then
    printf 'Put Go on PATH in this terminal before building gh-agent:\n\n'
    printf '  export PATH="/usr/local/go/bin:$PATH"\n\n'
  fi
  printf 'Next: install bws-agent, then gh-agent, from downloaded zips, and clone\n'
  printf 'emi-dev-machines with git. Its README, "Install On A New Machine", has\n'
  printf 'the steps.\n'
}

main "$@"
)
