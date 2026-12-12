# emi-dev-machines shared shell commands
#
# Sourced by both bashrc.custom and zshrc.custom, so everything defined here
# must work in bash and zsh. Prompt configuration and other shell-specific
# setup belongs in the per-shell file, not here.
#
# The per-shell files call emi_dev_machines_load_brew, then
# emi_dev_machines_load_fnm, then emi_dev_machines_prepend_paths on purpose:
# fnm is found through Homebrew on macOS, each step prepends its own bin
# directories, and emi_dev_machines_prepend_paths then fixes the final order so
# fnm's Node beats Homebrew's and any nvm Node the user's own rc loaded, and
# this bootstrap's ~/.local/bin commands and the standalone pnpm win over all
# of them.

# Both platforms manage Node with fnm, with the shell's name as the only
# argument. `fnm env` puts the default Node on PATH and switches versions on
# `cd` from a .node-version, .nvmrc, or package.json. Running it again after
# the user's own rc already did is harmless; it only adds another per-shell
# directory. fnm is loaded only from where the installers put it: fnm's data
# directory on Ubuntu, or Homebrew's bin on macOS, which needs
# emi_dev_machines_load_brew to have run first. A no-op when neither holds an
# executable fnm.
emi_dev_machines_load_fnm() {
  local fnm_dir="${FNM_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/fnm}"
  local fnm_bin

  if [ -f "$fnm_dir/fnm" ] && [ -x "$fnm_dir/fnm" ]; then
    fnm_bin="$fnm_dir/fnm"
    case ":$PATH:" in
      *":$fnm_dir:"*) ;;
      *) PATH="$fnm_dir:$PATH" ;;
    esac
  elif [ -n "${HOMEBREW_PREFIX:-}" ] && [ -f "$HOMEBREW_PREFIX/bin/fnm" ] && [ -x "$HOMEBREW_PREFIX/bin/fnm" ]; then
    fnm_bin="$HOMEBREW_PREFIX/bin/fnm"
  else
    return 0
  fi
  eval "$("$fnm_bin" env --use-on-cd --shell "$1")"
}

emi_dev_machines_load_brew() {
  # Homebrew installs to /opt/homebrew on Apple Silicon, which is not on the
  # default PATH, so brew and the tools it installs (such as go) would otherwise
  # be invisible to interactive shells. A no-op on Linux and where Homebrew is
  # not installed.
  local brew_bin
  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -f "$brew_bin" ] && [ -x "$brew_bin" ]; then
      eval "$("$brew_bin" shellenv)"
      return 0
    fi
  done
}

emi_dev_machines_prepend_paths() {
  local candidate go_bin

  export PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"

  # Move each directory to the very front, removing any existing occurrence
  # first. A skip-if-already-present guard is not enough: the caller loads fnm
  # just before this, and fnm prepends its own Node bin. If the user's own rc
  # already had ~/.local/bin on PATH, a guard would leave fnm's bin ahead of it
  # and its commands would be shadowed by fnm's bin. Iterating low-to-high
  # priority leaves ~/.local/bin first, then $PNPM_HOME/bin, so the bootstrap's
  # commands and the standalone pnpm always win.
  # The `${PATH//...}` removal is bash/zsh syntax, which is all this file needs.
  #
  # fnm's per-shell bin goes in near the lowest priority, so it still lands
  # ahead of every other Node. Loading order alone cannot guarantee that:
  # Homebrew's shellenv may prepend /opt/homebrew/bin, whose `node` (pulled in
  # by formulae such as shopify-cli) would shadow fnm's; a directory the user's
  # rc put first, such as fnm's `default` alias bin, would undo `fnm use`; and
  # a user's rc that still loads nvm puts nvm's Node on PATH.
  #
  # The Ubuntu installer keeps the latest Go in /usr/local/go. On Linux its bin
  # goes ahead of /usr/bin so an older apt `golang-go` cannot shadow it. macOS
  # is excluded: there the installer upgrades Homebrew's go, and a stale
  # go.dev .pkg in /usr/local/go must not shadow that. bash and zsh both set
  # OSTYPE, so no uname call runs on every shell start.
  go_bin=""
  case "${OSTYPE:-}" in
    linux*)
      if [ -d /usr/local/go/bin ]; then
        go_bin=/usr/local/go/bin
      fi
      ;;
  esac
  for candidate in ${go_bin:+"$go_bin"} ${FNM_MULTISHELL_PATH:+"$FNM_MULTISHELL_PATH/bin"} \
    "$PNPM_HOME" "$PNPM_HOME/bin" "$HOME/.local/bin"; do
    case ":$PATH:" in
      *":$candidate:"*)
        PATH=":$PATH:"
        PATH="${PATH//:$candidate:/:}"
        PATH="${PATH#:}"
        PATH="${PATH%:}"
        ;;
    esac
    PATH="$candidate:$PATH"
  done
  export PATH
}

# Keeps hand-typed package installs on pnpm. This is a shell function rather
# than a PATH wrapper on purpose: it exists only in shells that load the
# managed rc block (normally interactive shells) and is never inherited, so
# programs that run npm themselves (T3 Code's remote launcher, node-gyp, and
# similar tools) still reach the real npm. Agents are held to pnpm separately
# by the npm-guard hook. `command npm install` deliberately bypasses this.
npm() {
  case "${1:-}" in
    i|install|add|ci|update)
      printf 'npm %s is disabled in this shell. Use pnpm instead.\n' "$1" >&2
      return 1
      ;;
  esac
  command npm "$@"
}

parse_git_branch() {
    git branch 2> /dev/null | sed -e '/^[^*]/d' -e 's/* \(.*\)/ (\1)/'
}

# A remote branch is deleted once its pull request is merged or closed, so
# git-sync deletes every local branch whose remote branch is gone, together
# with the worktree that has it checked out. A worktree with uncommitted or
# untracked changes is kept. Squash merges leave no ancestry, so a branch is
# reported as squash-merged when its whole diff matches a commit on the default
# branch; anything else is reported as unmerged. git branch -D prints each
# deleted tip, so a branch can be restored with `git branch <name> <sha>`.
#
# All locals are declared up front: redeclaring one inside the loop makes zsh
# print its value.
git-sync() {
  local base_ref default_branch current_branch gone_branches branch
  local main_worktree wt_path merge_state merge_base probe
  local kept=0 failed=0

  case "${1:-}" in
    # --prune is the default; it is still accepted for existing habits.
    ""|--prune) ;;
    *)
      printf 'Usage: git-sync\n' >&2
      return 2
      ;;
  esac

  printf 'Fetching from remote...\n'
  git fetch --prune || return 1

  base_ref="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null)" || base_ref=""
  if [[ -z "$base_ref" ]]; then
    if git show-ref --verify --quiet refs/heads/main; then
      base_ref=main
    elif git show-ref --verify --quiet refs/heads/master; then
      base_ref=master
    fi
  fi
  default_branch="${base_ref#origin/}"

  # A branch tracking a deleted local branch is also [gone]; only a deleted
  # remote branch counts.
  gone_branches="$(git for-each-ref --format='%(refname)%09%(upstream)%09%(upstream:track)' refs/heads |
    awk -F '\t' '$2 ~ /^refs\/remotes\// && $3 == "[gone]" { sub(/^refs\/heads\//, "", $1); print $1 }')" || return 1

  # A remote-deleted branch checked out here is left for the default branch,
  # which fails safely when the default branch is checked out elsewhere.
  current_branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null)" || current_branch=""
  if [[ -n "$current_branch" ]] && printf '%s\n' "$gone_branches" | grep -Fxq -- "$current_branch"; then
    if [[ -n "$(git status --porcelain)" ]]; then
      printf 'Keeping %s: this worktree has uncommitted or untracked changes.\n' "$current_branch"
    elif [[ -z "$default_branch" ]] || ! git switch --quiet "$default_branch"; then
      printf 'Keeping %s: this worktree could not switch to the default branch. Run git-sync from another checkout.\n' "$current_branch"
    fi
  fi

  if git rev-parse --verify --quiet '@{upstream}' >/dev/null 2>&1; then
    printf 'Pulling fast-forward changes only...\n'
    git pull --ff-only || failed=1
  else
    printf 'Skipping pull: the current branch has no remote branch.\n'
  fi

  if [[ -z "$gone_branches" ]]; then
    printf 'No remote-deleted branches to clean up.\n'
  else
    git worktree prune
    main_worktree="$(git worktree list --porcelain | awk '/^worktree / { print substr($0, 10); exit }')"
    current_branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null)" || current_branch=""
    while IFS= read -r branch; do
      if [[ "$branch" == "$current_branch" ]]; then
        kept=$((kept + 1))
        continue
      fi

      wt_path="$(git worktree list --porcelain | awk -v b="refs/heads/$branch" '
        /^worktree / { path = substr($0, 10) }
        /^branch /   { if (substr($0, 8) == b) print path }
      ')"
      if [[ -n "$wt_path" && "$wt_path" == "$main_worktree" ]]; then
        printf 'Keeping %s: it is checked out in the main worktree at %s. Run git-sync there.\n' "$branch" "$wt_path"
        kept=$((kept + 1))
        continue
      fi
      if [[ -n "$wt_path" ]]; then
        if [[ -n "$(git -C "$wt_path" status --porcelain)" ]]; then
          printf 'Keeping %s: its worktree at %s has uncommitted or untracked changes.\n' "$branch" "$wt_path"
          kept=$((kept + 1))
          continue
        fi
        printf 'Removing worktree: %s\n' "$wt_path"
        if ! git worktree remove "$wt_path"; then
          failed=1
          continue
        fi
      fi

      merge_state=unmerged
      if [[ -n "$base_ref" ]]; then
        if git merge-base --is-ancestor "refs/heads/$branch" "$base_ref"; then
          merge_state=merged
        elif merge_base="$(git merge-base "$base_ref" "refs/heads/$branch")" &&
          probe="$(git commit-tree "refs/heads/$branch^{tree}" -p "$merge_base" -m git-sync-probe)" &&
          [[ "$(git cherry "$base_ref" "$probe")" == "-"* ]]; then
          merge_state=squash-merged
        fi
      fi

      printf 'Deleting %s branch: %s\n' "$merge_state" "$branch"
      git branch -D "$branch" || failed=1
    done <<< "$gone_branches"

    if [[ "$kept" -gt 0 ]]; then
      printf 'Kept %s remote-deleted branch(es); see the reasons above.\n' "$kept"
    fi
  fi

  if [[ "$failed" -ne 0 ]]; then
    printf 'git-sync finished with errors; see the git output above.\n' >&2
    return 1
  fi
  printf 'Done!\n'
}
