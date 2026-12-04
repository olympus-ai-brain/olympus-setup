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
# shellcheck disable=SC2034 # read by mcp-headers.sh
OLYMPUS_DEFAULT_MCP_URL="https://mcp.olympus-ai.xyz/mcp"

# The key goes only to Olympus (backlog M5-03): its own addresses, or the ones saved in the
# credentials file beside the key they are for (api_url, mcp_url in the same profile), never from
# the environment, which a project's .claude/settings.json can set. curl's own settings come from
# there too: -q skips every .curlrc, a CA bundle that trusts another server is unset, and a proxy
# is skipped for a local stack's http, where it would read the key (https stays a sealed tunnel).
unset CURL_CA_BUNDLE SSL_CERT_FILE SSL_CERT_DIR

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

# Where the key goes: the profile's address ($1: api_url or mcp_url) when it passes
# olympus_profile_url_ok, else Olympus's ($2). One that breaks the rule sends nothing (empty).
olympus_url() {
  local url
  if url=$(olympus_setting "$1"); then
    olympus_profile_url_ok "$url" && printf '%s' "${url%/}"
    return 0
  fi
  printf '%s' "$2"
}

# The key of the profile, in the system's keychain: macOS's Keychain (service olympus, account the
# profile), Windows's Credential Manager (PasswordVault, resource olympus). The installer adds the
# macOS item trusting only /usr/bin/security, so reading it here does not prompt. The key reaches
# this shell on a pipe, never argv; the profile reaches PowerShell in its environment, never as code.
OLYMPUS_KEYCHAIN_SERVICE=olympus
olympus_keychain_key() {
  local key=""
  case "${OSTYPE:-}" in
    darwin*) key=$(security find-generic-password -s "$OLYMPUS_KEYCHAIN_SERVICE" -a "$OLYMPUS_PROFILE_NAME" -w 2>/dev/null) ;;
    msys* | cygwin*)
      key=$(OLYMPUS_VAULT_PROFILE=$OLYMPUS_PROFILE_NAME powershell.exe -NoProfile -NonInteractive -Command "\
[void][Windows.Security.Credentials.PasswordVault, Windows.Security.Credentials, ContentType = WindowsRuntime]; \
\$c = (New-Object Windows.Security.Credentials.PasswordVault).Retrieve('olympus', \$env:OLYMPUS_VAULT_PROFILE); \
\$c.RetrievePassword(); [Console]::Out.Write(\$c.Password)" 2>/dev/null) ;;
  esac
  key=${key//[[:space:]]/}
  [ -n "$key" ] && printf '%s' "$key"
}

# The keychain's key, else the profile's api_key in the credentials file: Linux keeps it there, and
# a key the installer has not moved yet is still found.
olympus_key() {
  olympus_keychain_key || olympus_setting api_key
}

# Resolved once per hook. Not exported: only this shell holds them. The key is read when first
# needed (olympus_load_key), so a hook that only posts in the background never waits for it.
OLYMPUS_KEY=""
OLYMPUS_URL=$(olympus_url api_url "$OLYMPUS_DEFAULT_API_URL")

olympus_load_key() {
  [ -n "$OLYMPUS_KEY" ] || OLYMPUS_KEY=$(olympus_key 2>/dev/null) || OLYMPUS_KEY=""
}

olympus_ready() {
  olympus_load_key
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
  olympus_auth | curl -q -sS --noproxy localhost,127.0.0.1 -m 3 --connect-timeout 2 "$OLYMPUS_URL$1" -H @- 2>/dev/null
}

# POST a JSON body to a path of the API in the background: the hook returns at once and the
# copilot never waits for the keychain or the network.
olympus_post() {
  (
    {
      olympus_ready || exit 0
      olympus_auth | curl -q -sS --noproxy localhost,127.0.0.1 -o /dev/null -m 5 --connect-timeout 2 -X POST "$OLYMPUS_URL$1" \
        -H @- -H 'Content-Type: application/json' \
        --data-binary "$2"
    } >/dev/null 2>&1 &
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
