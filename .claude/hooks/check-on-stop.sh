#!/usr/bin/env bash
# Stop hook: run scripts/check.sh before Claude finishes. Exit 2 sends Claude
# back with the failure. It stays quiet when the check already failed at session
# start, and after three failed attempts in one stop sequence it exits 1, a
# non-blocking notice to the user, so a check Claude cannot satisfy does not
# loop forever.
set -u
dir=${CLAUDE_PROJECT_DIR:-$PWD}
state=${TMPDIR:-/tmp}
read -r session active < <(node "$dir/.claude/hooks/session-id.mjs")
baseline="$state/claude-check-baseline-$session"
[ -e "$baseline" ] && touch "$baseline"
[ "$(cat "$baseline" 2>/dev/null)" = fail ] && exit 0
counter="$state/claude-check-on-stop-$session"
[ "$active" = true ] || rm -f "$counter"
attempt=$(($(cat "$counter" 2>/dev/null || echo 0) + 1))
printf '%s\n' "$attempt" >"$counter"
if output=$("$dir/scripts/check.sh" 2>&1); then
  rm -f "$counter"
  exit 0
fi
if [ "$attempt" -ge 3 ]; then
  rm -f "$counter"
  echo "check-on-stop: scripts/check.sh still fails after 3 attempts; stopping so you can decide." >&2
  exit 1
fi
printf 'scripts/check.sh failed (attempt %s of 3). Fix the cause before finishing:\n%s\n' \
  "$attempt" "$(printf '%s\n' "$output" | grep -m5 -iE 'fail|error')" >&2
exit 2
