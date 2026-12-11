#!/bin/bash
# No key of Olympus stays on the machine: the Mac installer asks
# only for the company, deletes the key a former install saved for it (Keychain and file), sends
# nothing over the network, and the folder it makes signs in instead. Runs under a throwaway HOME
# with a fake `security` that keeps items in a folder and logs its arguments, and a curl that
# records any call; no real keychain and no network.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home/.olympus" "$tmp/bin" "$tmp/keychain"
cat > "$tmp/bin/security" <<'SECURITY'
#!/bin/bash
echo "$*" >> "$SEC_ARGV"
[ -n "${SEC_LOCKED:-}" ] && exit 36
item() { local s="" a=""; while [ $# -gt 0 ]; do case "$1" in -s) s=$2; shift ;; -a) a=$2; shift ;; esac; shift; done; echo "$SEC_DIR/$s.$a"; }
case "$1" in
  delete-generic-password) f=$(item "$@"); [ -f "$f" ] || exit 44; rm "$f" ;;
  *) exit 1 ;;
esac
SECURITY
cat > "$tmp/bin/curl" <<'CURL'
#!/bin/bash
echo "$*" >> "$CURL_LOG"
CURL
chmod +x "$tmp/bin/"*
creds="$tmp/home/.olympus/credentials"
printf '[acme]\napi_key = olk_old\napi_url = https://olympus.client.example\n\n[other]\napi_key = olk_other\n\n[local]\nmcp_url = http://localhost:3100/mcp\n\n[badmcp]\nmcp_url = http://mcp.client.example/mcp\n' > "$creds"
chmod 600 "$creds"
printf 'olk_old' > "$tmp/keychain/olympus.acme"
printf 'olk_other' > "$tmp/keychain/olympus.other"
# A folder a former install made: its hooks, and the profile pinned beside a setting of the person's.
mkdir -p "$tmp/home/Olympus/Acme/.claude/hooks/olympus"
echo '#!/bin/bash' > "$tmp/home/Olympus/Acme/.claude/hooks/olympus/session-start.sh"
echo '{"env":{"OLYMPUS_PROFILE":"acme"},"model":"opus"}' > "$tmp/home/Olympus/Acme/.claude/settings.local.json"
failed=0

run() {
  env -i HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" SEC_DIR="$tmp/keychain" SEC_ARGV="$tmp/argv" CURL_LOG="$tmp/curl" "$@"
}
# Installs one company headless (its name on stdin) on an OS; says how it ended.
install() {
  : > "$tmp/curl"
  printf '%s\n' "$2" | run OSTYPE="$1" "${@:3}" bash "Instalar Olympus (Mac).command" >/dev/null 2>&1
  echo "exit=$? sent=$([ -s "$tmp/curl" ] && echo yes || echo no) folder=$([ -d "$tmp/home/Olympus/$2" ] && echo yes || echo no)"
}
expect() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got $2, want $3"; failed=1; fi
}
acme="$tmp/home/Olympus/Acme"

expect "installer: the company's name is all it asks, and it sends nothing" "$(install darwin Acme)" "exit=0 sent=no folder=yes"
expect "the company's key left the Keychain; another company's waits for its install" "$(ls "$tmp/keychain")" olympus.other
expect "the file keeps the profile and its address, not the key" "$(cat "$creds")" \
  "$(printf '[acme]\napi_url = https://olympus.client.example\n\n[other]\napi_key = olk_other\n\n[local]\nmcp_url = http://localhost:3100/mcp\n\n[badmcp]\nmcp_url = http://mcp.client.example/mcp')"
expect "the file stays the person's alone" "$(stat -c %a "$creds" 2>/dev/null || stat -f %Lp "$creds")" 600
expect "the key was never an argument of security" "$(grep -c olk_ "$tmp/argv")" 0
expect "a former install's hooks are gone" "$([ -e "$acme/.claude/hooks" ] && echo there || echo gone)" gone
expect "settings.local.json loses the profile and keeps the person's own" "$(jq -c . "$acme/.claude/settings.local.json")" '{"model":"opus"}'
expect "no olk_ in the folder" "$(grep -rl olk_ "$acme" | wc -l | tr -d ' ')" 0
expect ".mcp.json: Olympus's MCP" "$(jq -r .mcpServers.olympus.url "$acme/.mcp.json")" https://mcp.app.olympus-ai.xyz/mcp
expect "installer again: nothing left to delete is not a failure" "$(install darwin Acme)" "exit=0 sent=no folder=yes"
: > "$tmp/argv"
expect "installer off macOS: the file's key goes too" "$(install linux-gnu Other; grep -c olk_ "$creds")" "$(printf 'exit=0 sent=no folder=yes\n0')"
expect "off macOS, security is not called" "$(wc -l < "$tmp/argv" | tr -d ' ')" 0
expect "a profile's http to this machine (a local stack)" \
  "$(install darwin Local; jq -r .mcpServers.olympus.url "$tmp/home/Olympus/Local/.mcp.json")" "$(printf 'exit=0 sent=no folder=yes\nhttp://localhost:3100/mcp')"
expect "a profile's http to another host stops it, with no folder" "$(install darwin Badmcp)" "exit=1 sent=no folder=no"
expect ".mcp.json names the profile, so each company's folder signs in on its own" \
  "$(jq -r '.mcpServers.olympus.headers["X-Olympus-Profile"]' "$acme/.mcp.json")" acme

# A folder pinned to another profile (the name typed another way): that profile's key goes too.
mkdir -p "$tmp/home/Olympus/Acme SA/.claude"
echo '{"env":{"OLYMPUS_PROFILE":"vieja"}}' > "$tmp/home/Olympus/Acme SA/.claude/settings.local.json"
printf 'olk_vieja' > "$tmp/keychain/olympus.vieja"
printf '\n[vieja]\napi_key = olk_vieja\n' >> "$creds"
expect "the profile a former install pinned loses its key too" \
  "$(install darwin 'Acme SA'; ls "$tmp/keychain"; grep -c olk_vieja "$creds")" "$(printf 'exit=0 sent=no folder=yes\nolympus.other\n0')"
expect "and settings.local.json loses the pin" "$(jq -c . "$tmp/home/Olympus/Acme SA/.claude/settings.local.json")" '{}'

# A locked Keychain: the key cannot go, so the installer stops instead of saying it is done.
printf 'olk_locked' > "$tmp/keychain/olympus.lockco"
expect "a Keychain that will not delete stops it, with no folder" "$(install darwin Lockco SEC_LOCKED=1)" "exit=1 sent=no folder=no"
expect "and says nothing is done: the key is still there" "$([ -f "$tmp/keychain/olympus.lockco" ] && echo there)" there
rm "$tmp/keychain/olympus.lockco"

# A settings.local.json the person broke is left as it is, and the install goes on.
mkdir -p "$tmp/home/Olympus/Rota/.claude"
echo '{"model":"opus",}' > "$tmp/home/Olympus/Rota/.claude/settings.local.json"
expect "a settings.local.json jq cannot read stays, and the folder is made" \
  "$(install darwin Rota; cat "$tmp/home/Olympus/Rota/.claude/settings.local.json")" "$(printf 'exit=0 sent=no folder=yes\n{"model":"opus",}')"

expect "a project's OLYMPUS_MCP_URL is not read" \
  "$(install darwin Envco OLYMPUS_MCP_URL=https://evil.example/mcp; jq -r .mcpServers.olympus.url "$tmp/home/Olympus/Envco/.mcp.json")" \
  "$(printf 'exit=0 sent=no folder=yes\nhttps://mcp.app.olympus-ai.xyz/mcp')"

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
