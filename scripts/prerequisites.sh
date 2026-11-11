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

  # Go builds gh-agent before this repository is cloned.
  if ! command -v go >/dev/null 2>&1; then
    packages+=(golang-go)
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

main() {
  install_prerequisite_packages

  printf 'Prerequisites installed.\n\n'
  printf 'Next: install bws-agent, then gh-agent, from downloaded zips, and clone\n'
  printf 'emi-dev-machines with git. Its README, "Install On A New Machine", has\n'
  printf 'the steps.\n'
}

main "$@"
)
