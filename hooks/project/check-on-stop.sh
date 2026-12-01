#!/usr/bin/env bash
# Stop hook: run scripts/check.sh before the agent finishes. Exit 2 sends the
# agent back with the failure. This runs only after a passing baseline. After
# three failed attempts in one stop sequence it warns the user and lets the
# turn end.
set -u
dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd) || exit 1
state=${TMPDIR:-/tmp}
read -r session active < <(node "$dir/hooks/project/session-id.mjs")
baseline="$state/claude-check-baseline-$session"
[ -e "$baseline" ] && touch "$baseline"
[ "$(cat "$baseline" 2>/dev/null)" = pass ] || exit 0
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
  printf '%s\n' '{"systemMessage":"scripts/check.sh still fails after 3 attempts. The turn can end."}'
  exit 0
fi
printf 'scripts/check.sh failed (attempt %s of 3). Fix the cause before finishing:\n%s\n' \
  "$attempt" "$(printf '%s\n' "$output" | grep -v '^suite-slot: ' | grep -m5 -iE 'fail|error')" >&2
exit 2
