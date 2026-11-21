#!/bin/bash
# SessionEnd: one log row that sums up the session from the local transcript: how many times
# each Olympus tool was called, and why the session ended. A session with zero calls is the
# "answered without consulting the brain" signal the reviewer agent looks for. Only counts are
# sent; the transcript stays on the machine. Claude Code gives this event little time, so the
# count is quick (grep, then jq) and the POST runs in the background.
. "$(dirname "$0")/lib.sh"

input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id // ""')
reason=$(printf '%s' "$input" | jq -r '.reason // ""')
transcript=$(printf '%s' "$input" | jq -r '.transcript_path // ""')

calls='{}'
if [ -n "$transcript" ] && [ -r "$transcript" ]; then
  # grep first: a long transcript is hundreds of MB, and only lines naming an Olympus tool matter.
  calls=$(grep -F '"mcp__olympus__' "$transcript" | jq -c -n '
    [inputs | select(.type == "assistant") | .message.content[]? | select(.type == "tool_use")
     | .name | select(startswith("mcp__olympus__")) | ltrimstr("mcp__olympus__")]
    | group_by(.) | map({key: .[0], value: length}) | from_entries' 2>/dev/null) || calls='{}'
fi

olympus_log session_end ok "$(jq -nc --arg s "$session" --arg r "$reason" --argjson c "$calls" \
  '{session: $s, reason: $r, calls: $c, olympusCalls: ($c | add // 0)}')"
exit 0
