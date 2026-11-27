#!/bin/bash
# PostToolUse and PostToolUseFailure on the Olympus MCP tools: one log row per call, with the
# tool, how it ended, the brain path it touched and the session. The arguments and the result
# stay on the machine; the MCP server logs the arguments itself (source mcp).
# When a search found nothing, it also tells the model to say so and offer feedback, never send it.
. "$(dirname "$0")/lib.sh"

input=$(cat)
event=$(printf '%s' "$input" | jq -r '.hook_event_name // ""')
tool=$(printf '%s' "$input" | jq -r '.tool_name // "" | ltrimstr("mcp__olympus__")')
[ -n "$tool" ] || exit 0
session=$(printf '%s' "$input" | jq -r '.session_id // ""')
path=$(printf '%s' "$input" | jq -r '.tool_input.path // "" | if type == "string" then . else "" end')
duration=$(printf '%s' "$input" | jq -r '.duration_ms // "" | tostring')

# The MCP's text says how the call ended; mirror the outcomes the API knows. A refusal arrives
# as a failure (its error field) and a plain answer as the response's text.
if [ "$event" = "PostToolUseFailure" ]; then
  text=$(printf '%s' "$input" | jq -r '.error // "" | tostring | .[0:400]')
  outcome=error
else
  text=$(printf '%s' "$input" | jq -r '[.tool_response | .. | objects | .text? | strings] | join(" ") | .[0:400]')
  outcome=ok
fi
case "$text" in
  "Nothing in the brain matches"*) outcome=not_found ;;
  *"Olympus refused:"*)
    case "$text" in
      *"cannot"*|*"only the"*|*"403"*) outcome=denied ;;
      *"no such"*|*"not found"*|*"404"*) outcome=not_found ;;
      *) outcome=error ;;
    esac ;;
esac

olympus_log "$tool" "$outcome" "$(jq -nc --arg s "$session" --arg t "$tool" '{session: $s, tool: $t}')" "$path" "$duration"

if [ "$tool" = search_brain ] && [ "$outcome" = not_found ]; then
  olympus_context "$event" "Olympus: the brain has nothing matching that search. Try once more with other words, or list_items the folder index.md points to. If it is still missing, say so plainly and do not fill the gap. You may offer, in one line, to send it as feedback (kind not_found); send it only if the user says yes."
fi
exit 0
