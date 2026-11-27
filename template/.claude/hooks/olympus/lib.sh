# shellcheck shell=bash
# Shared by the Olympus hooks. Sourced, not run.
#
# Rules every hook follows:
# - never block the copilot: short timeouts, writes in the background, exit 0 on any failure;
# - never print the key: curl output and errors go to /dev/null, nothing is echoed, and the header
#   goes to curl on stdin, so the key is not in the process list other users can read;
# - send only metadata (tool names, paths, counts), never what the user typed.

OLYMPUS_API_URL="${OLYMPUS_API_URL:-https://api.olympus-ai.xyz}"
OLYMPUS_CREDENTIALS_FILE="${OLYMPUS_SHARED_CREDENTIALS_FILE:-$HOME/.olympus/credentials}"
OLYMPUS_PROFILE_NAME="${OLYMPUS_PROFILE:-default}"

# The key, found the way the AWS CLI finds its credentials: OLYMPUS_API_KEY in the environment
# wins; otherwise api_key in the [$OLYMPUS_PROFILE] section (default: [default]) of
# ~/.olympus/credentials (or $OLYMPUS_SHARED_CREDENTIALS_FILE). Prints the key, or fails.
# Pure bash, so the key never reaches another process's argv.
olympus_key() {
  if [ -n "${OLYMPUS_API_KEY:-}" ]; then
    printf '%s' "$OLYMPUS_API_KEY"
    return 0
  fi
  [ -r "$OLYMPUS_CREDENTIALS_FILE" ] || return 1
  local line t section=""
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '#'* | ';'* | '') ;;
      '['*']') section=${t#\[}; section=${section%\]} ;;
      api_key=?*)
        if [ "$section" = "$OLYMPUS_PROFILE_NAME" ]; then
          printf '%s' "${t#api_key=}"
          return 0
        fi ;;
    esac
  done < "$OLYMPUS_CREDENTIALS_FILE"
  return 1
}

# Resolved once per hook. Not exported: only this shell holds it.
OLYMPUS_KEY=$(olympus_key 2>/dev/null) || OLYMPUS_KEY=""

olympus_ready() {
  [ -n "$OLYMPUS_KEY" ] && command -v curl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1
}

# The Authorization header, for curl -H @-: printf is a builtin, so the key reaches curl through a
# pipe, never argv or a file (bash 3.2's here-strings use a temporary file).
olympus_auth() {
  printf 'Authorization: Bearer %s\n' "$OLYMPUS_KEY"
}

# GET a path of the API; prints the body, or nothing. Waits at most 3 seconds.
olympus_get() {
  olympus_ready || return 1
  olympus_auth | curl -sS -m 3 --connect-timeout 2 "$OLYMPUS_API_URL$1" -H @- 2>/dev/null
}

# POST a JSON body to a path of the API in the background: the hook returns at once and the
# copilot never waits for the network.
olympus_post() {
  olympus_ready || return 0
  (
    olympus_auth | curl -sS -o /dev/null -m 5 --connect-timeout 2 -X POST "$OLYMPUS_API_URL$1" \
      -H @- -H 'Content-Type: application/json' \
      --data-binary "$2" >/dev/null 2>&1 &
  )
}

# One log row: action, outcome, detail (a JSON object), optional brain path and duration in ms.
olympus_log() {
  local body
  body=$(jq -nc --arg a "$1" --arg o "$2" --argjson d "$3" --arg p "${4:-}" --arg ms "${5:-}" '
    {source: "hook", assistant: "claude_code", action: $a, outcome: $o, detail: $d}
    + (if $p != "" then {path: $p} else {} end)
    + (if $ms != "" then {durationMs: ($ms | tonumber | floor)} else {} end)') || return 0
  olympus_post /v1/logs "$body"
}

# The hook's answer to Claude Code: extra context for the model.
olympus_context() {
  jq -nc --arg e "$1" --arg c "$2" '{hookSpecificOutput: {hookEventName: $e, additionalContext: $c}}'
}
