#!/bin/bash
# headersHelper of the olympus MCP server (.mcp.json): Claude Code runs it when it connects and
# sends the JSON it prints as the request headers. The key comes from the same place the hooks
# take it (lib.sh: OLYMPUS_API_KEY, else ~/.olympus/credentials). With no key it fails, and
# Claude Code reports the server as not connected; the session-start hook tells the model why.
. "$(dirname "$0")/lib.sh"

# The key goes only to Olympus (backlog M13-03). Claude Code says which address it is about to
# call; it must be under olympus-ai.xyz over https, or the profile's own mcp_url (https, or http to
# this machine) when the key is the profile's.
target="${CLAUDE_CODE_MCP_SERVER_URL:-}"
if [ -n "$target" ] && ! olympus_url_ok "$target"; then
  own=""
  [ -z "${OLYMPUS_API_KEY:-}" ] && own=$(olympus_setting mcp_url)
  if [ -z "$own" ] || [ "${target%/}" != "${own%/}" ] || ! olympus_profile_url_ok "$target"; then
    echo "olympus: not sending the key to $target: only to https://*.olympus-ai.xyz or the profile's own mcp_url in $OLYMPUS_CREDENTIALS_FILE" >&2
    exit 1
  fi
fi

if [ -z "$OLYMPUS_KEY" ]; then
  echo "olympus: no key; set OLYMPUS_API_KEY or run the Olympus installer (profile $OLYMPUS_PROFILE_NAME)" >&2
  exit 1
fi

key=${OLYMPUS_KEY//\\/\\\\}
key=${key//\"/\\\"}
printf '{"Authorization":"Bearer %s","X-Olympus-Assistant":"claude_code"}\n' "$key"
