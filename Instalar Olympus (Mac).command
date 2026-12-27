#!/bin/bash
# Double-click installer for people who do not use the Terminal (macOS).
#
# Asks for the company name in a macOS dialog, sets up the folder ~/Olympus/<Company> and opens
# Claude. It asks for no key: Claude Code signs in to the MCP server the first time. Same job as
# scripts/instalar-olympus.ps1 on Windows.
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
default_mcp="https://mcp.olympus-ai.xyz/mcp"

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

# The folder: a copy of template/, its Olympus files replaced on every run. What the person adds
# stays: the other servers in .mcp.json, and .env, written only when it is missing.
# X-Olympus-Profile tells the folders apart: Claude Code keeps one sign-in per server setup, so
# without it a second company's folder would answer with the first one's sign-in.
setup_folder() {
  local current="$folder/.mcp.json" servers
  [ -e "$current" ] || current=/dev/null
  servers=$(jq -s --slurpfile t "$src/.mcp.json" --arg u "$mcp" --arg p "$profile" \
    '(.[0] // {}) | .mcpServers = ((.mcpServers // {}) + $t[0].mcpServers)
      | .mcpServers.olympus.url = $u | .mcpServers.olympus.headers["X-Olympus-Profile"] = $p' "$current") \
    || fail "El archivo .mcp.json de $folder no es un JSON válido: corregilo o borralo, y volvé a abrir el instalador."
  mkdir -p "$folder/.claude" || return 1
  cp "$src/.claude/settings.json" "$folder/.claude/" || return 1
  printf '%s\n' "$servers" > "$folder/.mcp.json" || return 1
  [ -e "$folder/.env" ] || (umask 077 && cat "$src/.env" > "$folder/.env") || return 1
  { echo '<!-- olympus-setup start -->'; cat "$src/CLAUDE.md"; echo '<!-- olympus-setup end -->'; } > "$folder/CLAUDE.md"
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
