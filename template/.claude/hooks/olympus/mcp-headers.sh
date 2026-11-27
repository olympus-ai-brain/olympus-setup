#!/bin/bash
# headersHelper of the olympus MCP server (.mcp.json): Claude Code runs it when it connects and
# sends the JSON it prints as the request headers. The key comes from the same place the hooks
# take it (lib.sh: OLYMPUS_API_KEY, else ~/.olympus/credentials). With no key it fails, and
# Claude Code reports the server as not connected; the session-start hook tells the model why.
. "$(dirname "$0")/lib.sh"

if [ -z "$OLYMPUS_KEY" ]; then
  echo "olympus: no key; set OLYMPUS_API_KEY or run the Olympus installer (profile $OLYMPUS_PROFILE_NAME)" >&2
  exit 1
fi

key=${OLYMPUS_KEY//\\/\\\\}
key=${key//\"/\\\"}
printf '{"Authorization":"Bearer %s","X-Olympus-Assistant":"claude_code"}\n' "$key"
