#!/bin/bash
# Double-click installer for people who do not use the Terminal (macOS).
#
# Asks for the company name and the key in macOS dialogs, checks the key against the brain, saves
# it in the Keychain under that company's profile (~/.olympus/credentials keeps the profile and its
# addresses, and a key still there is moved), sets up the folder ~/Olympus/<Company> pinned to that
# profile, and opens Claude. Same job as scripts/instalar-olympus.ps1 on Windows.
#
# Without a screen (stdin is not a terminal), it reads two lines from stdin instead: the company
# name, then the key. That is how it is tested. --gui shows the dialogs anyway: the signed app
# (scripts/build-mac.sh) runs it with no terminal.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src="$here/template"
{ [ -t 0 ] || [ "${1:-}" = --gui ]; } && gui=1 || gui=0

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

# The hooks' own rules (lib.sh): where the key is kept, where it may go (backlog M5-03), and curl
# reading none of its settings from the environment.
# shellcheck source=template/.claude/hooks/olympus/lib.sh
. "$src/.claude/hooks/olympus/lib.sh"

# Prints each profile that has a key, in the Keychain or the file, one per line.
saved_profiles() {
  local line t p
  [ -f "$credentials" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    t=${line//[[:space:]]/}
    case "$t" in '['*']') t=${t#\[}; printf '%s\n' "${t%\]}" ;; esac
  done < "$credentials" | awk '!seen[$0]++' | while IFS= read -r p; do
    (OLYMPUS_PROFILE_NAME=$p; olympus_key >/dev/null) && printf '%s\n' "$p"
  done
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

# The key in the login Keychain: service olympus, account the profile. The old item is deleted
# first, since updating one asks the person to allow it. `security -i` reads the add from stdin, so
# the key is not an argument any process list shows; -T trusts /usr/bin/security alone, which is how
# the hooks read it without a prompt. Both values are checked, as they are quoted into that line.
# When the new key does not read back, the old one is put back, so a failed install loses nothing.
keychain_add() {
  security delete-generic-password -s "$OLYMPUS_KEYCHAIN_SERVICE" -a "$profile" >/dev/null 2>&1
  printf 'add-generic-password -s %s -a %s -l "Olympus (%s)" -T /usr/bin/security -w %s\n' \
    "$OLYMPUS_KEYCHAIN_SERVICE" "$profile" "$profile" "$1" | security -i >/dev/null 2>&1
  [ "$(olympus_keychain_key)" = "$1" ]
}

keychain_put() {
  local old
  case "$key$profile" in *[!A-Za-z0-9_.-]*) return 1 ;; esac
  old=$(olympus_keychain_key) || old=""
  keychain_add "$key" && return 0
  [ -z "$old" ] || keychain_add "$old"
  return 1
}

# Rewrite the credentials file: the profile's header kept (appended when new) with no api_key, as
# the key is in the Keychain, every other line kept. Off macOS there is no Keychain: the key goes
# right after the header, as before. Mode 600 in a 700 folder. The key never becomes an argument.
save_key() (
  local file="$credentials" dir tmp line t section="" written=0 entry=""
  case "${OSTYPE:-}" in
    darwin*) keychain_put || return 1 ;;
    *) entry="api_key = $key" ;;
  esac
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
            [ -z "$entry" ] || printf '%s\n' "$entry"
            written=1
          fi
          continue ;;
        api_key=*) [ "$section" = "$profile" ] && continue ;;
      esac
      printf '%s\n' "$line"
    done < "$file" > "$tmp" || { rm -f "$tmp"; return 1; }
  fi
  if [ "$written" = 0 ]; then
    { [ -s "$tmp" ] && echo; printf '[%s]\n' "$profile"; [ -z "$entry" ] || printf '%s\n' "$entry"; } >> "$tmp"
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

# A key already saved for this company, in the Keychain or the file, is offered first. Without a
# screen, an empty second line uses it.
OLYMPUS_PROFILE_NAME=$profile
saved=$(olympus_key) || saved=""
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


# An address saved in the profile that breaks the rule comes back empty: stop, sending nothing.
api=$(olympus_url api_url "$OLYMPUS_DEFAULT_API_URL")
[ -n "$api" ] || fail "La dirección api_url de tu perfil no es https: corregila en $OLYMPUS_CREDENTIALS_FILE o borrala."
mcp=$(olympus_url mcp_url "$OLYMPUS_DEFAULT_MCP_URL")
[ -n "$mcp" ] || fail "La dirección mcp_url de tu perfil no es https: corregila en $OLYMPUS_CREDENTIALS_FILE o borrala."


# Check the key before saving it. The header reaches curl on stdin, never as an argument.
status=$(printf 'Authorization: Bearer %s\n' "$key" \
  | curl -q -sS --noproxy localhost,127.0.0.1 -o /dev/null -w '%{http_code}' -m 10 --connect-timeout 5 "$api/v1/me" -H @- 2>/dev/null) || status=000
case "$status" in
  200) ;;
  401 | 403) fail "La clave no es válida o fue revocada. Revisá que la copiaste entera o pedile una nueva al admin de Olympus de tu empresa." ;;
  *) fail "No se pudo llegar a Olympus (sin internet, o el servidor no respondió). Probá de nuevo en un rato." ;;
esac

save_key || fail "No se pudo guardar la clave en el llavero de la Mac (Keychain). Volvé a abrir el instalador; si sigue, pedile ayuda a quien te pasó Olympus."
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
