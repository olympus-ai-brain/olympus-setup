#!/bin/bash
# headersHelper of the olympus MCP server (.mcp.json): Claude Code runs it when it connects and
# sends the JSON it prints as the request headers. The key comes from the same place the hooks
# take it (lib.sh: the profile's key in the system's keychain). With no key it fails, and
# Claude Code reports the server as not connected; the session-start hook tells the model why.
. "$(dirname "$0")/lib.sh"

# The key goes only to Olympus (backlog M5-03). Claude Code says which address it is about to
# call; it must be exactly the one this key is for: the profile's mcp_url, else Olympus's.
target="${CLAUDE_CODE_MCP_SERVER_URL:-}"
own=$(olympus_url mcp_url "$OLYMPUS_DEFAULT_MCP_URL")
if [ -z "$own" ] || [ "${target%/}" != "$own" ]; then
  echo "olympus: not sending the key to ${target:-an address Claude Code did not say}: only to ${own:-the mcp_url of the profile, which must be https} (profile $OLYMPUS_PROFILE_NAME in $OLYMPUS_CREDENTIALS_FILE)" >&2
  exit 1
fi

olympus_load_key
if [ -z "$OLYMPUS_KEY" ]; then
  echo "olympus: no key; run the Olympus installer (profile $OLYMPUS_PROFILE_NAME)" >&2
  exit 1
fi

key=${OLYMPUS_KEY//\\/\\\\}
key=${key//\"/\\\"}
printf '{"Authorization":"Bearer %s","X-Olympus-Assistant":"claude_code"}\n' "$key"
