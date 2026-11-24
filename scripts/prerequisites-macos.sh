#!/usr/bin/env bash
# macOS first-boot prerequisites. Ubuntu uses scripts/prerequisites.sh.
#
# This file is meant to be pasted into a terminal on a machine that does not
# have this repository yet, so it stays self-contained and repeats a little of
# scripts/prerequisites.sh on purpose. It executes immediately when pasted and
# runs in a subshell so strict options do not leak into the caller's shell.
(
set -euo pipefail

require_macos() {
  local kernel
  kernel="$(uname -s)"

  if [[ "$kernel" != "Darwin" ]]; then
    printf 'This script targets macOS. On Ubuntu run scripts/prerequisites.sh instead.\n' >&2
    return 1
  fi
}

# Cloning this repository needs git, which macOS provides through the Xcode
# Command Line Tools. The GUI installer cannot be driven safely from a script,
# so verify and instruct instead of installing.
require_developer_tools() {
  if xcode-select -p >/dev/null 2>&1 && command -v git >/dev/null 2>&1; then
    return 0
  fi

  printf 'The Xcode Command Line Tools are required for git and are not installed.\n' >&2
  printf 'Run this, complete the GUI installer, then re-run this script:\n\n' >&2
  printf '  xcode-select --install\n\n' >&2
  return 1
}

# Homebrew is needed later, for the Go that builds gh-agent, so this is a
# warning rather than a failure. scripts/install-macos.sh installs Homebrew
# itself when it is missing, but gh-agent is built before that runs.
report_homebrew_status() {
  if command -v brew >/dev/null 2>&1; then
    return 0
  fi

  printf 'Note: Homebrew is not on PATH yet.\n' >&2
  printf 'Building gh-agent needs it before the installer runs. Install the\n' >&2
  printf 'official .pkg from https://github.com/Homebrew/brew/releases/latest, then\n' >&2
  printf 'run: brew install go\n\n' >&2
}

main() {
  require_macos
  require_developer_tools
  report_homebrew_status

  printf 'Prerequisites checked.\n\n'
  printf 'Next: install bws-agent, then gh-agent, from downloaded zips, and clone\n'
  printf 'emi-dev-machines with git. Its README, "Install On A New Machine", has\n'
  printf 'the steps.\n'
}

main "$@"
)
