#!/usr/bin/env bash
# SessionStart hook: record whether scripts/check.sh passes before Claude
# changes anything, so check-on-stop.sh blocks only on failures this session
# caused and never on breakage that was already there. With --end it runs as
# the SessionEnd hook and removes this session's state files.
set -u
dir=${CLAUDE_PROJECT_DIR:-$PWD}
read -r session _ < <(node "$dir/.claude/hooks/session-id.mjs")
if [ "${1:-}" = --end ]; then
  rm -f "${TMPDIR:-/tmp}/claude-check-baseline-$session" "${TMPDIR:-/tmp}/claude-check-on-stop-$session"
  exit 0
fi
if "$dir/scripts/check.sh" >/dev/null 2>&1; then status=pass; else status=fail; fi
printf '%s\n' "$status" >"${TMPDIR:-/tmp}/claude-check-baseline-$session"
exit 0
