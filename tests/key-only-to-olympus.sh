#!/bin/bash
# The key goes only to Olympus. Runs the hooks under a
# throwaway HOME, with a fake curl that records where the key would go; nothing reaches the network.
# The key is in the file, as on Linux; the keychain is tests/key-in-keychain.sh.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home/.olympus" "$tmp/bin"
cat > "$tmp/bin/curl" <<'CURL'
#!/bin/bash
url=""; for a in "$@"; do case "$a" in http*) url=$a ;; esac; done
# What curl would read on its own: a .curlrc unless -q comes first, and a CA bundle from the environment.
[ "$1" = -q ] || url="$url+curlrc"
[ -z "${CURL_CA_BUNDLE:-}${SSL_CERT_FILE:-}" ] || url="$url+env"
# A proxy reads a plain-http request, key included, unless curl is told to skip it.
case "$url $*" in http://*--noproxy*) ;; http://*) [ -z "${http_proxy:-}${ALL_PROXY:-}${all_proxy:-}" ] || url="$url+proxy" ;; esac
case "$(cat)" in *olk_test*) echo "$url" >> "$CURL_LOG" ;; esac
printf '{}'
CURL
chmod +x "$tmp/bin/curl"
printf '[acme]\napi_key = olk_test\n\n[own]\napi_key = olk_test\napi_url = https://olympus.client.example\nmcp_url = https://mcp.client.example/mcp\n\n[plain]\napi_key = olk_test\napi_url = http://olympus.client.example\n\n[local]\napi_key = olk_test\napi_url = http://localhost:3000\nmcp_url = http://localhost:3100/mcp\n\n[badmcp]\napi_key = olk_test\nmcp_url = http://mcp.client.example/mcp\n' > "$tmp/home/.olympus/credentials"
hooks=template/.claude/hooks/olympus
failed=0

# Where a hook's GET sends the key: the address, or "nowhere".
sent_to() {
  : > "$tmp/log"
  env -i HOME="$tmp/home" OSTYPE=linux-gnu PATH="$tmp/bin:/usr/bin:/bin" CURL_LOG="$tmp/log" "$@" bash -c ". $hooks/lib.sh; olympus_get /v1/me >/dev/null"
  [ -s "$tmp/log" ] && cat "$tmp/log" || echo nowhere
}
expect() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got $2, want $3"; failed=1; fi
}

expect "a project's OLYMPUS_API_URL is ignored" "$(sent_to OLYMPUS_PROFILE=acme OLYMPUS_API_URL=https://evil.example)" https://api.olympus-ai.xyz/v1/me
expect "the profile's own api_url" "$(sent_to OLYMPUS_PROFILE=own)" https://olympus.client.example/v1/me
expect "a profile's http address sends nothing" "$(sent_to OLYMPUS_PROFILE=plain)" nowhere
expect "a profile's http to this machine (a local stack)" "$(sent_to OLYMPUS_PROFILE=local)" http://localhost:3000/v1/me
expect "a key in the environment is not read" "$(sent_to OLYMPUS_API_KEY=olk_test OLYMPUS_PROFILE=nobody)" nowhere
expect "curl reads no .curlrc and no CA bundle of a project's" "$(sent_to OLYMPUS_PROFILE=acme CURL_CA_BUNDLE=/tmp/ca.pem SSL_CERT_FILE=/tmp/ca.pem)" https://api.olympus-ai.xyz/v1/me
expect "a local stack's http skips a proxy" "$(sent_to OLYMPUS_PROFILE=local http_proxy=http://proxy.example:8080 ALL_PROXY=http://proxy.example:8080)" http://localhost:3000/v1/me
# The Mac installer, headless (company name, then key, on stdin): a profile address that breaks
# the rule stops it before the key goes anywhere, and leaves no folder.
install() {
  : > "$tmp/log"
  printf '%s\nolk_test\n' "$1" | env -i HOME="$tmp/home" OSTYPE=linux-gnu PATH="$tmp/bin:/usr/bin:/bin" CURL_LOG="$tmp/log" bash "Instalar Olympus (Mac).command" >/dev/null 2>&1
  echo "exit=$? sent=$([ -s "$tmp/log" ] && echo yes || echo no) folder=$([ -d "$tmp/home/Olympus/$1" ] && echo yes || echo no)"
}
expect "installer: a profile's http api_url stops it" "$(install Plain)" "exit=1 sent=no folder=no"
expect "installer: a profile's http mcp_url stops it" "$(install Badmcp)" "exit=1 sent=no folder=no"
expect ".mcp.json reads no variable for its address" "$(jq -r .mcpServers.olympus.url template/.mcp.json)" https://mcp.olympus-ai.xyz/mcp
# The MCP server signs in with OAuth (workspace ADR 0027): Claude Code keeps its own token, and
# no key goes in its headers.
expect "the MCP server takes no key: no headersHelper, no Authorization" "$(jq -c '.mcpServers.olympus | [has("headersHelper"), (.headers | has("Authorization"))]' template/.mcp.json)" '[false,false]'
expect "the MCP server says it is Claude Code" "$(jq -r '.mcpServers.olympus.headers["X-Olympus-Assistant"]' template/.mcp.json)" claude_code
exit $failed
