#!/bin/bash
# Double-click installer for people who do not use the Terminal (macOS).
#
# Asks for the company name in a macOS dialog, sets up the folder ~/Olympus/<Company> and opens
# Claude. It asks for no key: Claude Code signs in to the MCP server the first time, and no key of
# Olympus stays on the machine; one a former install saved for this company (in the Keychain, or as
# api_key in ~/.olympus/credentials) is deleted. Same job as scripts/instalar-olympus.ps1 on Windows.
#
# Without a screen (stdin is not a terminal), it reads the company name from stdin instead. That is
# how it is tested.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src="$here/template"
[ -t 0 ] && gui=1 || gui=0

# AppleScript strings are built only from fixed text and the company name.
as_quote() { local s=${1//\\/\\\\}; printf '"%s"' "${s//\"/\\\"}"; }

say() {
  if [ "$gui" = 1 ]; then
    osascript -e "display dialog $(as_quote "$1") with title \"Olympus\" buttons {\"OK\"} default button 1 with icon ${2:-note}" >/dev/null 2>&1
  else
    echo "$1"
  fi
}

fail() {
  say "$1" stop
  exit 1
}

# ~/.olympus/credentials holds a company's own MCP address when it runs Olympus in its own account
# or on this machine (mcp_url under the company's profile), the way the AWS CLI keeps its settings.
credentials="${OLYMPUS_SHARED_CREDENTIALS_FILE:-$HOME/.olympus/credentials}"
default_mcp="https://mcp.app.olympus-ai.xyz/mcp"

# Reads one setting of the profile: name = value under [$profile]. Never from the environment, which
# a project's .claude/settings.json can set.
setting() {
  [ -r "$credentials" ] || return 1
  local line t section=""
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '#'* | ';'* | '') ;;
      '['*']') section=${t#\[}; section=${section%\]} ;;
      "$1"=?*)
        if [ "$section" = "$profile" ]; then
          printf '%s' "${t#"$1"=}"
          return 0
        fi ;;
    esac
  done < "$credentials"
  return 1
}

# The profile's MCP address, if it is https or http to this machine (a local stack) with no user in
# it; else Olympus's. One that breaks the rule prints nothing.
mcp_address() {
  local url
  url=$(setting mcp_url) || { printf '%s' "$default_mcp"; return 0; }
  case "$url" in
    *@*) return 0 ;;
    https://?* | http://127.0.0.1 | http://127.0.0.1[:/]* | http://localhost | http://localhost[:/]*) printf '%s' "${url%/}" ;;
  esac
}

# A key a former install saved for profile $1: the Keychain's item (service olympus, account the
# profile; deleting it prints nothing, and 44 is "there is none") and an api_key line in the
# credentials file, every other line kept. Windows's Credential Manager is the PowerShell installer's.
forget_key() (
  local file="$credentials" tmp line t section="" found=0 status
  case "${OSTYPE:-}" in
    darwin*)
      security delete-generic-password -s olympus -a "$1" >/dev/null 2>&1
      status=$?
      [ "$status" = 0 ] || [ "$status" = 44 ] || return 1 ;;
  esac
  [ -f "$file" ] || return 0
  umask 077
  tmp=$(mktemp "$(dirname "$file")/.credentials.XXXXXX") || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '['*']') section=${t#\[}; section=${section%\]} ;;
      api_key=*) [ "$section" = "$1" ] && { found=1; continue; } ;;
    esac
    printf '%s\n' "$line"
  done < "$file" > "$tmp" || { rm -f "$tmp"; return 1; }
  if [ "$found" = 1 ]; then
    chmod 600 "$tmp" && mv "$tmp" "$file" || { rm -f "$tmp"; return 1; }
  else
    rm -f "$tmp"
  fi
)

# The folder: a copy of template/. It is the installer's own folder, so its Olympus files are
# replaced on every run: a former install's hooks and the profile it pinned in settings.local.json
# go, and settings.local.json keeps what else it had (one jq cannot read is left as it is).
# X-Olympus-Profile tells the folders apart: Claude Code keeps one sign-in per server setup, so
# without it a second company's folder would answer with the first one's sign-in.
setup_folder() {
  local local_file="$folder/.claude/settings.local.json" out
  mkdir -p "$folder/.claude" || return 1
  rm -rf "$folder/.claude/hooks/olympus" && { rmdir "$folder/.claude/hooks" 2>/dev/null || true; } || return 1
  cp "$src/.claude/settings.json" "$folder/.claude/" || return 1
  jq --arg u "$mcp" --arg p "$profile" '.mcpServers.olympus.url = $u | .mcpServers.olympus.headers["X-Olympus-Profile"] = $p' \
    "$src/.mcp.json" > "$folder/.mcp.json" || return 1
  { echo '<!-- olympus-setup start -->'; cat "$src/CLAUDE.md"; echo '<!-- olympus-setup end -->'; } > "$folder/CLAUDE.md" || return 1
  if [ -f "$local_file" ] && out=$(jq 'del(.env.OLYMPUS_PROFILE) | if .env == {} then del(.env) else . end' "$local_file" 2>/dev/null); then
    printf '%s\n' "$out" > "$local_file"
  fi
}

command -v jq >/dev/null 2>&1 || fail "Falta jq, que viene con macOS 15 o más nuevo. Actualizá macOS o pedile ayuda a quien te pasó Olympus."

if [ "$gui" = 1 ]; then
  name=$(osascript -e "text returned of (display dialog \"Nombre de la empresa (por ejemplo: Pied Piper)\" with title \"Olympus\" default answer \"\" buttons {\"Cancelar\", \"Seguir\"} default button 2)" 2>/dev/null) || exit 0
else
  IFS= read -r name || name=""
fi
name=$(printf '%s' "$name" | tr -d '/:' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
[ -n "$name" ] || fail "Falta el nombre de la empresa. Volvé a abrir el instalador."

# The profile: the name without accents, in lowercase, with dashes (Café Martínez -> cafe-martinez).
# macOS's iconv writes é as 'e and ñ as ~n, so the marks are dropped after it.
profile=$(printf '%s' "$name" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr -d "'\`^~\"" | tr '[:upper:]' '[:lower:]' \
  | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g')
[ -n "$profile" ] || fail "Usá letras o números en el nombre de la empresa."

mcp=$(mcp_address)
[ -n "$mcp" ] || fail "La dirección mcp_url de tu perfil no es https: corregila en $credentials o borrala."

folder="$HOME/Olympus/$name"
# A former install of this folder may have pinned another profile (a name typed another way, or
# [default]): its key goes too.
pinned=$(jq -r '.env.OLYMPUS_PROFILE // empty' "$folder/.claude/settings.local.json" 2>/dev/null) || pinned=""
for p in "$profile" ${pinned:+"$pinned"}; do
  forget_key "$p" || fail "No se pudo borrar la clave vieja de Olympus de esta computadora (del llavero o de $credentials). Volvé a abrir el instalador; si sigue, pedile ayuda a quien te pasó Olympus."
done
setup_folder || fail "No se pudo preparar la carpeta $folder."

if [ "$gui" = 1 ]; then
  open "$folder"
  # The link the Finder's "New Claude Code Session Here" uses; not documented, so the app alone is the fallback.
  # Given the folder directly, the app attaches it to a chat instead.
  open "claude://code/new?folder=$(jq -rn --arg p "$folder" '$p|@uri')&source=services" 2>/dev/null \
    || open -a Claude 2>/dev/null || true
fi
say "Listo. Olympus de $name quedó en la carpeta Olympus/$name.

Claude se abre en esa carpeta, en una sesión de Claude Code. Si no, en Claude abrí la pestaña Code y elegí esa carpeta. La primera vez te pregunta si confiás en la carpeta y si aprobás el servidor olympus: decile que sí a las dos. Después escribí /mcp, elegí olympus y Authenticate: entrá con tu email de trabajo y elegí $name.

Para otra empresa, volvé a abrir este instalador."
