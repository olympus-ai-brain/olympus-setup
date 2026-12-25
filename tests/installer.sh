#!/bin/bash
# The Mac installer asks only for the company, saves no key and sends nothing over the network, and
# the folder it makes signs in instead. Runs under a throwaway HOME with a fake `security` and curl
# that record any call; no real keychain and no network.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home/.olympus" "$tmp/bin"
for c in security curl; do printf '#!/bin/bash\necho "$*" >> "$CALLS"\n' > "$tmp/bin/$c"; done
chmod +x "$tmp/bin/"*
creds="$tmp/home/.olympus/credentials"
printf '[local]\nmcp_url = http://localhost:3100/mcp\n\n[badmcp]\nmcp_url = http://mcp.client.example/mcp\n' > "$creds"
failed=0

# Installs one company headless (its name on stdin) on macOS; says how it ended.
install() {
  : > "$tmp/calls"
  printf '%s\n' "$1" | env -i HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" CALLS="$tmp/calls" OSTYPE=darwin "${@:2}" \
    bash "Instalar Olympus (Mac).command" >/dev/null 2>&1
  echo "exit=$? calls=$([ -s "$tmp/calls" ] && echo yes || echo no) folder=$([ -d "$tmp/home/Olympus/$1" ] && echo yes || echo no)"
}
expect() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got $2, want $3"; failed=1; fi
}
acme="$tmp/home/Olympus/Acme"
before=$(cat "$creds")

expect "the company's name is all it asks; no keychain, no network" "$(install Acme)" "exit=0 calls=no folder=yes"
expect "the credentials file is left as it was" "$(cat "$creds")" "$before"
expect ".mcp.json: Olympus's MCP" "$(jq -r .mcpServers.olympus.url "$acme/.mcp.json")" https://mcp.olympus-ai.xyz/mcp
expect ".mcp.json names the profile, so each company's folder signs in on its own" \
  "$(jq -r '.mcpServers.olympus.headers["X-Olympus-Profile"]' "$acme/.mcp.json")" acme
expect "CLAUDE.md is the template's, between its markers" \
  "$(head -1 "$acme/CLAUDE.md"; tail -1 "$acme/CLAUDE.md")" "$(printf '<!-- olympus-setup start -->\n<!-- olympus-setup end -->')"
expect ".env: the template's, only the person reads it" \
  "$(cmp template/.env "$acme/.env" && find "$acme/.env" -perm 600)" "$acme/.env"
echo 'TWENTY_API_KEY=x' > "$acme/.env"
jq '.mcpServers.twenty = {type: "http", url: "https://crm.example/mcp"} | .mcpServers.olympus.url = "https://old.example/mcp"' \
  "$acme/.mcp.json" > "$tmp/edited" && cp "$tmp/edited" "$acme/.mcp.json"
expect "installer again: the same folder" "$(install Acme)" "exit=0 calls=no folder=yes"
expect "installer again: .env and the other servers stay, olympus is set again" \
  "$(cat "$acme/.env"; jq -r '.mcpServers | .twenty.url, .olympus.url' "$acme/.mcp.json")" \
  "$(printf 'TWENTY_API_KEY=x\nhttps://crm.example/mcp\nhttps://mcp.olympus-ai.xyz/mcp')"
echo '{ broken' > "$acme/.mcp.json"
expect "a broken .mcp.json stops it, left as it was" \
  "$(install Acme; cat "$acme/.mcp.json")" "$(printf 'exit=1 calls=no folder=yes\n{ broken')"
expect "a profile's http to this machine (a local stack)" \
  "$(install Local; jq -r .mcpServers.olympus.url "$tmp/home/Olympus/Local/.mcp.json")" "$(printf 'exit=0 calls=no folder=yes\nhttp://localhost:3100/mcp')"
expect "a profile's http to another host stops it, with no folder" "$(install Badmcp)" "exit=1 calls=no folder=no"
expect "a project's OLYMPUS_MCP_URL is not read" \
  "$(install Envco OLYMPUS_MCP_URL=https://evil.example/mcp; jq -r .mcpServers.olympus.url "$tmp/home/Olympus/Envco/.mcp.json")" \
  "$(printf 'exit=0 calls=no folder=yes\nhttps://mcp.olympus-ai.xyz/mcp')"
expect "no olk_ anywhere it wrote" "$(grep -rl olk_ "$tmp/home" | wc -l | tr -d ' ')" 0

# The folder signs in: Claude Code keeps its own token, no key in its headers,
# and the hooks call the MCP with that sign-in instead of running a script with a key.
expect "the MCP server takes no key: no headersHelper, no Authorization" \
  "$(jq -c '.mcpServers.olympus | [has("headersHelper"), (.headers | has("Authorization"))]' template/.mcp.json)" '[false,false]'
expect "the MCP server says it is Claude Code" "$(jq -r '.mcpServers.olympus.headers["X-Olympus-Assistant"]' template/.mcp.json)" claude_code
expect "every hook calls the MCP's log_conversation, none runs a command" \
  "$(jq -c '[.hooks[][].hooks[] | [.type, .server, .tool]] | unique' template/.claude/settings.json)" '[["mcp_tool","olympus","log_conversation"]]'
# shellcheck disable=SC2016 # the hook's placeholders, literally
expect "a prompt and each Olympus call carry the conversation's id" \
  "$(jq -c '[.hooks | to_entries[] | [.key, .value[0].matcher, .value[0].hooks[0].input.session]]' template/.claude/settings.json)" \
  '[["UserPromptSubmit",null,"${session_id}"],["PostToolUse","mcp__olympus__.*","${session_id}"],["PostToolUseFailure","mcp__olympus__.*","${session_id}"]]'
expect "the template has no hook scripts" "$([ -e template/.claude/hooks ] && echo there || echo none)" none
exit $failed
