# shellcheck shell=bash
# Shared by the Olympus hooks. Sourced, not run.
#
# Rules every hook follows:
# - never block the copilot: short timeouts, writes in the background, exit 0 on any failure;
# - never print the key: curl output and errors go to /dev/null, nothing is echoed, and the header
#   goes to curl on stdin, so the key is not in the process list other users can read;
# - send only metadata (tool names, paths, counts), never what the user typed.

OLYMPUS_CREDENTIALS_FILE="${OLYMPUS_SHARED_CREDENTIALS_FILE:-$HOME/.olympus/credentials}"
OLYMPUS_PROFILE_NAME="${OLYMPUS_PROFILE:-default}"
OLYMPUS_DEFAULT_API_URL="https://api.olympus-ai.xyz"

# The key goes only to Olympus (backlog M13-03): https and a host under olympus-ai.xyz. Another
# address comes only from the credentials file, beside the key it is for (api_url in the same
# profile), never from the environment, which a project's .claude/settings.json can set.
olympus_url_ok() {
  local rest host
  case "$1" in https://*) rest=${1#https://} ;; *) return 1 ;; esac
  host=${rest%%/*}
  case "$host" in *[!a-z0-9.-]*) return 1 ;; esac
  case "$host" in olympus-ai.xyz | *.olympus-ai.xyz) return 0 ;; esac
  return 1
}

# An address the person saved in their profile: https, or http to this machine (a local stack).
olympus_profile_url_ok() {
  case "$1" in
    *@*) return 1 ;;
    https://?*) return 0 ;;
    http://127.0.0.1 | http://127.0.0.1[:/]* | http://localhost | http://localhost[:/]*) return 0 ;;
  esac
  return 1
}

# Reads one setting of the profile from the credentials file, the way the AWS CLI reads its
# credentials: name = value under [$OLYMPUS_PROFILE] (default: [default]). Pure bash, so the key
# never reaches another process's argv.
olympus_setting() {
  [ -r "$OLYMPUS_CREDENTIALS_FILE" ] || return 1
  local line t section=""
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '#'* | ';'* | '') ;;
      '['*']') section=${t#\[}; section=${section%\]} ;;
      "$1"=?*)
        if [ "$section" = "$OLYMPUS_PROFILE_NAME" ]; then
          printf '%s' "${t#"$1"=}"
          return 0
        fi ;;
    esac
  done < "$OLYMPUS_CREDENTIALS_FILE"
  return 1
}

# The key: OLYMPUS_API_KEY in the environment wins (CI, a one-off run); otherwise api_key in the
# profile. Prints the key, or fails.
olympus_key() {
  if [ -n "${OLYMPUS_API_KEY:-}" ]; then
    printf '%s' "$OLYMPUS_API_KEY"
    return 0
  fi
  olympus_setting api_key
}

# Where the key goes: the profile's api_url when the key is the profile's own and the address
# passes olympus_profile_url_ok; otherwise Olympus's. One that breaks the rule sends nothing (empty).
olympus_api_url() {
  local url
  if [ -z "${OLYMPUS_API_KEY:-}" ] && url=$(olympus_setting api_url); then
    olympus_profile_url_ok "$url" && printf '%s' "${url%/}"
    return 0
  fi
  printf '%s' "$OLYMPUS_DEFAULT_API_URL"
}

# Resolved once per hook. Not exported: only this shell holds them.
OLYMPUS_KEY=$(olympus_key 2>/dev/null) || OLYMPUS_KEY=""
OLYMPUS_URL=$(olympus_api_url)

olympus_ready() {
  [ -n "$OLYMPUS_KEY" ] && [ -n "$OLYMPUS_URL" ] && command -v curl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1
}

# The Authorization header, for curl -H @-: printf is a builtin, so the key reaches curl through a
# pipe, never argv or a file (bash 3.2's here-strings use a temporary file).
olympus_auth() {
  printf 'Authorization: Bearer %s\n' "$OLYMPUS_KEY"
}

# GET a path of the API; prints the body, or nothing. Waits at most 3 seconds.
olympus_get() {
  olympus_ready || return 1
  olympus_auth | curl -sS --max-redirs 0 -m 3 --connect-timeout 2 "$OLYMPUS_URL$1" -H @- 2>/dev/null
}

# POST a JSON body to a path of the API in the background: the hook returns at once and the
# copilot never waits for the network.
olympus_post() {
  olympus_ready || return 0
  (
    olympus_auth | curl -sS --max-redirs 0 -o /dev/null -m 5 --connect-timeout 2 -X POST "$OLYMPUS_URL$1" \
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
