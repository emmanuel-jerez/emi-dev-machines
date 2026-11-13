#!/usr/bin/env bash
# SessionStart hook: record whether scripts/check.sh passes before Claude
# changes anything, so check-on-stop.sh blocks only on failures this session
# caused and never on breakage that was already there.
#
# SessionStart also fires on resume and compaction with the same session id,
# and a session can be resumed after it ends, so the first recorded result is
# kept and never deleted at session end. State files nobody has touched for
# a week are pruned instead; check-on-stop.sh refreshes a live session's file.
set -u
dir=${CLAUDE_PROJECT_DIR:-$PWD}
state=${TMPDIR:-/tmp}
read -r session _ < <(node "$dir/.claude/hooks/session-id.mjs")
find "$state" -maxdepth 1 -name 'claude-check-*' -type f -mtime +7 -exec rm -f {} + 2>/dev/null
baseline="$state/claude-check-baseline-$session"
[ -e "$baseline" ] && exit 0
if "$dir/scripts/check.sh" >/dev/null 2>&1; then status=pass; else status=fail; fi
printf '%s\n' "$status" >"$baseline"
exit 0
