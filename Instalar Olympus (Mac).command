#!/bin/bash
# Double-click installer for people who do not use the Terminal (macOS).
#
# Asks for the company name and the key in macOS dialogs, checks the key against the brain, saves
# it as that company's profile in ~/.olympus/credentials, sets up the folder ~/Olympus/<Company>
# pinned to that profile, and opens Claude. Same job as scripts/instalar-olympus.ps1 on Windows.
#
# Without a screen (stdin is not a terminal), it reads two lines from stdin instead: the company
# name, then the key. That is how it is tested.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src="$here/template"
[ -t 0 ] && gui=1 || gui=0

# AppleScript strings are built only from fixed text and the company name (never the key).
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

credentials="${OLYMPUS_SHARED_CREDENTIALS_FILE:-$HOME/.olympus/credentials}"
# curl reads none of its settings from the environment: the key goes only where this script says.
unset CURL_HOME CURL_CA_BUNDLE SSL_CERT_FILE SSL_CERT_DIR

# Prints a setting of the profile (api_key, api_url, mcp_url), or nothing.
saved_setting() {
  local line t section=""
  [ -f "$credentials" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '#'* | ';'*) ;;
      '['*']') section=${t#\[}; section=${section%\]} ;;
      "$1"=*) [ "$section" = "$profile" ] && { printf '%s' "${t#"$1"=}"; return 0; } ;;
    esac
  done < "$credentials"
}

# Where the key goes (backlog M13-03), the hooks' rule (lib.sh): the address saved in the profile
# beside its key ($1: api_url or mcp_url), which must be https or http to this machine, else
# Olympus's ($2), in REPLY. Never from the environment. A saved one that breaks the rule stops the
# installer: run in this shell, not in $(...), so fail ends it.
address() {
  local url
  url=$(saved_setting "$1")
  REPLY=$2
  [ -n "$url" ] || return 0
  case "$url" in
    *@*) ;;
    https://?* | http://127.0.0.1 | http://127.0.0.1[:/]* | http://localhost | http://localhost[:/]*) REPLY=${url%/}; return 0 ;;
  esac
  fail "La dirección $1 de tu perfil ($url) no es https: corregila en ~/.olympus/credentials o borrala."
}

# Prints each profile that has a key, one per line.
saved_profiles() {
  local line t section=""
  [ -f "$credentials" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in
      '['*']') section=${t#\[}; section=${section%\]} ;;
      api_key=*) [ -n "$section" ] && printf '%s\n' "$section" ;;
    esac
  done < "$credentials" | awk '!seen[$0]++'
}

# Prints the name of the ~/Olympus folder pinned to a profile, or the profile itself.
company_name() {
  local d
  for d in "$HOME/Olympus"/*/; do
    [ "$(jq -r '.env.OLYMPUS_PROFILE // empty' "$d.claude/settings.local.json" 2>/dev/null)" = "$1" ] \
      && { basename "$d"; return 0; }
  done
  printf '%s' "$1"
}

# Rewrite the credentials file: the profile's api_key replaced right after its header, a new
# profile appended, every other line kept. Mode 600 in a 700 folder. The key never becomes an
# argument of a command.
save_key() (
  local file="$credentials" dir tmp line t section="" written=0
  dir=$(dirname "$file")
  umask 077
  mkdir -p "$dir" && chmod 700 "$dir" || return 1
  tmp=$(mktemp "$dir/.credentials.XXXXXX") || return 1
  if [ -f "$file" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
      t=${line//[[:space:]]/}
      case "$t" in
        '['*']')
          section=${t#\[}; section=${section%\]}
          printf '%s\n' "$line"
          if [ "$section" = "$profile" ] && [ "$written" = 0 ]; then
            printf 'api_key = %s\n' "$key"
            written=1
          fi
          continue ;;
        api_key=*) [ "$section" = "$profile" ] && continue ;;
      esac
      printf '%s\n' "$line"
    done < "$file" > "$tmp" || { rm -f "$tmp"; return 1; }
  fi
  if [ "$written" = 0 ]; then
    { [ -s "$tmp" ] && echo; printf '[%s]\napi_key = %s\n' "$profile" "$key"; } >> "$tmp"
  fi
  chmod 600 "$tmp" && mv "$tmp" "$file" || { rm -f "$tmp"; return 1; }
)

# The folder: a copy of template/ pinned to the profile. It is the installer's own folder, so
# its Olympus files are replaced on every run; settings.local.json keeps what else it had.
setup_folder() {
  local hooks="$folder/.claude/hooks/olympus" local_file="$folder/.claude/settings.local.json" out
  rm -rf "$hooks" && mkdir -p "$hooks" || return 1
  cp "$src/.claude/hooks/olympus/"*.sh "$hooks/" && chmod +x "$hooks/"*.sh || return 1
  cp "$src/.claude/settings.json" "$folder/.claude/" || return 1
  jq --arg u "$mcp" '.mcpServers.olympus.url = $u' "$src/.mcp.json" > "$folder/.mcp.json" || return 1
  { echo '<!-- olympus-setup start -->'; cat "$src/CLAUDE.md"; echo '<!-- olympus-setup end -->'; } > "$folder/CLAUDE.md" || return 1
  out=$(jq --arg p "$profile" '.env.OLYMPUS_PROFILE = $p' "$local_file" 2>/dev/null) \
    || out=$(jq -n --arg p "$profile" '{env: {OLYMPUS_PROFILE: $p}}') || return 1
  printf '%s\n' "$out" > "$local_file"
}

# Prints what the person typed; fails if they pressed Cancel.
ask() {
  local hidden=""
  [ "${2:-}" = hidden ] && hidden="with hidden answer"
  osascript -e "text returned of (display dialog $(as_quote "$1") with title \"Olympus\" default answer \"\" $hidden buttons {\"Cancelar\", \"Seguir\"} default button 2)" 2>/dev/null
}

command -v jq >/dev/null 2>&1 || fail "Falta jq, que viene con macOS 15 o más nuevo. Actualizá macOS o pedile ayuda a quien te pasó Olympus."

# A company whose key is saved is picked from a list; "Otra empresa…" asks for a new one.
other="Otra empresa…"
name=""
profile=""
if [ "$gui" = 1 ]; then
  profiles=()
  while IFS= read -r p; do profiles+=("$p"); done < <(saved_profiles)
  if [ ${#profiles[@]} -gt 0 ]; then
    names=()
    items=""
    for p in "${profiles[@]}"; do
      n=$(company_name "$p")
      names+=("$n")
      items+="$(as_quote "$n"), "
    done
    picked=$(osascript -e "choose from list {${items}$(as_quote "$other")} with title \"Olympus\" with prompt \"¿Qué empresa instalo?\" default items {$(as_quote "${names[0]}")} OK button name \"Seguir\" cancel button name \"Cancelar\"" 2>/dev/null) || exit 0
    [ "$picked" = false ] && exit 0
    for i in "${!names[@]}"; do
      [ "${names[$i]}" = "$picked" ] && { name=$picked; profile=${profiles[$i]}; break; }
    done
  fi
  [ -n "$name" ] || name=$(ask "Nombre de la empresa (por ejemplo: Pied Piper)") || exit 0
else
  IFS= read -r name || name=""
fi
name=$(printf '%s' "$name" | tr -d '/:' | sed -E 's/^[[:space:]]+|[[:space:]]+$//g')
[ -n "$name" ] || fail "Falta el nombre de la empresa. Volvé a abrir el instalador."

# The profile: the name without accents, in lowercase, with dashes (Café Martínez -> cafe-martinez).
# macOS's iconv writes é as 'e and ñ as ~n, so the marks are dropped after it.
[ -n "$profile" ] || profile=$(printf '%s' "$name" | iconv -f UTF-8 -t ASCII//TRANSLIT 2>/dev/null | tr -d "'\`^~\"" | tr '[:upper:]' '[:lower:]' \
  | sed -E 's/[^a-z0-9]+/-/g; s/^-+|-+$//g')
[ -n "$profile" ] || fail "Usá letras o números en el nombre de la empresa."

# A key already saved for this company is offered first. Without a screen, an empty second line uses it.
saved=$(saved_setting api_key)
key=""
if [ "$gui" = 1 ] && [ "$profile" = "${profiles[$i]:-}" ] && [ -n "$saved" ]; then
  key=$saved
elif [ "$gui" = 1 ]; then
  if [ -n "$saved" ]; then
    choice=$(osascript -e "button returned of (display dialog $(as_quote "Ya hay una clave guardada para $name. ¿Usás esa?") with title \"Olympus\" buttons {\"Poner otra\", \"Usar la guardada\"} default button 2)" 2>/dev/null) || exit 0
    [ "$choice" = "Usar la guardada" ] && key=$saved
  fi
  [ -n "$key" ] || key=$(ask "Pegá tu clave de Olympus (empieza con olk_)" hidden) || exit 0
else
  IFS= read -r key || key=""
  [ -n "${key//[[:space:]]/}" ] || key=$saved
fi
unset saved
key=${key//[[:space:]]/}
[ -n "$key" ] || fail "Falta la clave. Volvé a abrir el instalador."


address api_url https://api.olympus-ai.xyz; api=$REPLY
address mcp_url https://mcp.olympus-ai.xyz/mcp; mcp=$REPLY

# Check the key before saving it. The header reaches curl on stdin, never as an argument.
status=$(printf 'Authorization: Bearer %s\n' "$key" \
  | curl -q -sS -o /dev/null -w '%{http_code}' -m 10 --connect-timeout 5 "$api/v1/me" -H @- 2>/dev/null) || status=000
case "$status" in
  200) ;;
  401 | 403) fail "La clave no es válida o fue revocada. Revisá que la copiaste entera o pedile una nueva al admin de Olympus de tu empresa." ;;
  *) fail "No se pudo llegar a Olympus (sin internet, o el servidor no respondió). Probá de nuevo en un rato." ;;
esac

save_key || fail "No se pudo guardar la clave en ~/.olympus/credentials."
unset key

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

Claude se abre en esa carpeta, en una sesión de Claude Code. Si no, en Claude abrí la pestaña Code y elegí esa carpeta. La primera vez te pregunta si confiás en la carpeta y si aprobás el servidor olympus: decile que sí a las dos.

Para otra empresa, volvé a abrir este instalador."
