#!/usr/bin/env bash
# SessionStart hook: record whether scripts/check.sh passes before Claude
# changes anything, so check-on-stop.sh blocks only on failures this session
# caused and never on breakage that was already there. SessionStart also fires
# on resume and compaction with the same session id, so only the first result
# is kept. With --end it runs as the SessionEnd hook and removes this session's
# state files.
set -u
dir=${CLAUDE_PROJECT_DIR:-$PWD}
state=${TMPDIR:-/tmp}
read -r session _ < <(node "$dir/.claude/hooks/session-id.mjs")
baseline="$state/claude-check-baseline-$session"
if [ "${1:-}" = --end ]; then
  rm -f "$baseline" "$state/claude-check-on-stop-$session"
  exit 0
fi
[ -e "$baseline" ] && exit 0
if "$dir/scripts/check.sh" >/dev/null 2>&1; then status=pass; else status=fail; fi
printf '%s\n' "$status" >"$baseline"
exit 0
