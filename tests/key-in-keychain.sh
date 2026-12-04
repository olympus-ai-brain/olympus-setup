#!/bin/bash
# The key lives in the system's keychain (backlog M5-14): the Mac installer moves it there from
# ~/.olympus/credentials, and the hooks read it from there. Runs under a throwaway HOME with a fake
# `security` that keeps items in a folder and logs its arguments, a fake powershell.exe for
# Windows's Credential Manager, and a fake curl; no real keychain and no network.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
tmp=$(mktemp -d) && trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/home/.olympus" "$tmp/bin" "$tmp/keychain"
cat > "$tmp/bin/security" <<'SECURITY'
#!/bin/bash
echo "$*" >> "$SEC_ARGV"
item() { local s="" a=""; while [ $# -gt 0 ]; do case "$1" in -s) s=$2; shift ;; -a) a=$2; shift ;; esac; shift; done; echo "$SEC_DIR/$s.$a"; }
case "$1" in
  find-generic-password) f=$(item "$@"); [ -f "$f" ] || exit 44; cat "$f"; echo ;;
  delete-generic-password) f=$(item "$@"); [ -f "$f" ] || exit 44; rm "$f" ;;
  -i)
    while IFS= read -r line; do
      echo "$line" >> "$SEC_DIR/stdin"
      eval "set -- $line"
      [ "$1" = add-generic-password ] || exit 1
      f=$(item "$@"); [ -f "$f" ] && exit 45
      while [ $# -gt 0 ]; do
        [ "$1" = -w ] && { [ "$2" = "${SEC_FAIL_KEY:-}" ] && exit 1; printf '%s' "$2" > "$f"; }
        shift
      done
    done ;;
  *) exit 1 ;;
esac
SECURITY
cat > "$tmp/bin/powershell.exe" <<'POWERSHELL'
#!/bin/bash
f="$SEC_DIR/olympus.$OLYMPUS_VAULT_PROFILE"
[ -f "$f" ] || exit 1
printf '%s\r\n' "$(cat "$f")"
POWERSHELL
cat > "$tmp/bin/curl" <<'CURL'
#!/bin/bash
url=""; status=""; for a in "$@"; do case "$a" in http*) url=$a ;; '%{http_code}') status=200 ;; esac; done
case "$(cat)" in *"Bearer olk_"*) echo "$url" >> "$CURL_LOG" ;; esac
printf '%s' "${status:-{\}}"
CURL
chmod +x "$tmp/bin/"*
printf '[acme]\napi_key = olk_old\napi_url = https://olympus.client.example\n\n[other]\napi_key = olk_other\n' > "$tmp/home/.olympus/credentials"
creds="$tmp/home/.olympus/credentials"
hooks=template/.claude/hooks/olympus
failed=0

run() {
  env -i HOME="$tmp/home" PATH="$tmp/bin:/usr/bin:/bin" SEC_DIR="$tmp/keychain" SEC_ARGV="$tmp/argv" CURL_LOG="$tmp/log" "$@"
}
install() {
  printf '%s\n%s\n' "$2" "$3" | run OSTYPE="$1" SEC_FAIL_KEY="${4:-}" bash "Instalar Olympus (Mac).command" >/dev/null 2>&1
  echo "exit=$?"
}
sent_to() {
  : > "$tmp/log"
  run "$@" bash -c ". $hooks/lib.sh; olympus_get /v1/me >/dev/null"
  [ -s "$tmp/log" ] && cat "$tmp/log" || echo nowhere
}
expect() {
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: got $2, want $3"; failed=1; fi
}

expect "installer on a Mac: an empty key uses the one in the file" "$(install darwin Acme '')" exit=0
expect "the key moved to the Keychain" "$(cat "$tmp/keychain/olympus.acme")" olk_old
expect "the file keeps the profile and its address, not the key; another company's waits for its install" \
  "$(cat "$creds")" "$(printf '[acme]\napi_url = https://olympus.client.example\n\n[other]\napi_key = olk_other')"
expect "the item trusts /usr/bin/security, so the hooks read it without a prompt" "$(grep -c -- '-T /usr/bin/security' "$tmp/keychain/stdin")" 1
expect "installer: a new key replaces the Keychain's" "$(install darwin Acme olk_new; cat "$tmp/keychain/olympus.acme")" "$(printf 'exit=0\nolk_new')"
expect "the key was never an argument of security" "$(grep -c olk_ "$tmp/argv")" 0
expect "installer: a key that cannot be quoted is not saved" "$(install darwin Acme 'olk_a"-w') $(cat "$tmp/keychain/olympus.acme")" "exit=1 olk_new"
expect "installer: a failed add puts the old key back" "$(install darwin Acme olk_broken olk_broken) $(cat "$tmp/keychain/olympus.acme")" "exit=1 olk_new"
expect "the folder is pinned to the profile" "$(jq -r .env.OLYMPUS_PROFILE "$tmp/home/Olympus/Acme/.claude/settings.local.json")" acme

expect "hooks: the Keychain's key, to the profile's address" "$(sent_to OSTYPE=darwin OLYMPUS_PROFILE=acme)" https://olympus.client.example/v1/me
expect "hooks: a key not moved yet is still read from the file" "$(sent_to OSTYPE=darwin OLYMPUS_PROFILE=other)" https://api.olympus-ai.xyz/v1/me
expect "hooks: no key anywhere sends nothing" "$(sent_to OSTYPE=darwin OLYMPUS_PROFILE=nobody)" nowhere
expect "helper: the Keychain's key" "$(run OSTYPE=darwin OLYMPUS_PROFILE=acme CLAUDE_CODE_MCP_SERVER_URL=https://mcp.olympus-ai.xyz/mcp bash "$hooks/mcp-headers.sh" | jq -r .Authorization)" "Bearer olk_new"

: > "$tmp/log"
printf '{"hook_event_name":"PostToolUse","tool_name":"mcp__olympus__read_item","session_id":"s","tool_input":{"path":"a"}}' \
  | run OSTYPE=darwin OLYMPUS_PROFILE=acme bash "$hooks/tool-log.sh" >/dev/null
for _ in 1 2 3 4 5 6 7 8 9 10; do [ -s "$tmp/log" ] && break; sleep 0.2; done
expect "tool-log: reads the key in the background and sends" "$(cat "$tmp/log")" https://olympus.client.example/v1/logs

expect "Windows: the hooks read Credential Manager" "$(sent_to OSTYPE=msys OLYMPUS_PROFILE=acme)" https://olympus.client.example/v1/me

# Linux has no Keychain here: the installer keeps the key in the file, as before.
: > "$tmp/argv"
expect "installer off macOS: the key stays in the file" "$(install linux-gnu Linuxco olk_lin; grep -A1 '^\[linuxco\]$' "$creds" | tail -1)" "$(printf 'exit=0\napi_key = olk_lin')"
expect "off macOS, security is not called" "$(wc -l < "$tmp/argv" | tr -d ' ')" 0
exit $failed
