#!/bin/bash
# Install the Olympus setup for Claude Code into an existing project folder.
#
#   ./install.sh /path/to/your/project
#   ./install.sh --profile pied-piper /path/to/your/project
#
# --profile pins the project to one company's brain: the profile of ~/.olympus/credentials
# (see configure.sh) whose key the project uses. It goes to .claude/settings.local.json as
# env.OLYMPUS_PROFILE, which is personal and not committed. Without it the project uses
# OLYMPUS_PROFILE from the shell, or [default].
#
# Adds, without removing what the project already has:
#   .claude/hooks/olympus/*.sh   the hooks (copied)
#   .mcp.json                    the olympus server (merged into the project's servers)
#   .claude/settings.json        the olympus approval, permissions and hooks (merged)
#   CLAUDE.md                    the Olympus section, between markers (appended or replaced)
# Safe to run again: it updates its own parts and leaves the rest.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src="$here/claude-code"
profile=""
target=""
while [ $# -gt 0 ]; do
  case "$1" in
    --profile) [ $# -ge 2 ] || { echo "usage: $0 [--profile name] <project-dir>" >&2; exit 2; }; profile="$2"; shift 2 ;;
    --profile=*) profile="${1#*=}"; shift ;;
    -*) echo "usage: $0 [--profile name] <project-dir>" >&2; exit 2 ;;
    *) [ -z "$target" ] || { echo "usage: $0 [--profile name] <project-dir>" >&2; exit 2; }; target="$1"; shift ;;
  esac
done

if [ -z "$target" ]; then
  echo "usage: $0 [--profile name] <project-dir>" >&2
  exit 2
fi
case "$profile" in
  *[!A-Za-z0-9_.-]*) echo "profile names use letters, digits, '.', '_' and '-'" >&2; exit 2 ;;
esac

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required (brew install jq, or apt install jq)" >&2
  exit 2
fi

# Write a file in place from stdin, through a temporary file: a failure leaves the file as it was,
# and a symlink (CLAUDE.md -> AGENTS.md is common) keeps pointing where it did.
replace() {
  local tmp
  tmp=$(mktemp)
  if ! cat > "$tmp"; then rm -f "$tmp"; echo "could not write $1" >&2; exit 1; fi
  cat "$tmp" > "$1"
  rm -f "$tmp"
}
mkdir -p "$target"
target=$(cd "$target" && pwd)

# 1. The hooks.
rm -rf "$target/.claude/hooks/olympus"
mkdir -p "$target/.claude/hooks/olympus"
cp "$src/.claude/hooks/olympus/"*.sh "$target/.claude/hooks/olympus/"
chmod +x "$target/.claude/hooks/olympus/"*.sh
echo "hooks:      $target/.claude/hooks/olympus/"

# 2. The MCP server, next to any server the project already declares.
mcp="$target/.mcp.json"
[ -s "$mcp" ] || echo '{}' > "$mcp"
out=$(jq --slurpfile ours "$src/.mcp.json" '.mcpServers = ((.mcpServers // {}) + $ours[0].mcpServers)' "$mcp") \
  || { echo "$mcp is not valid JSON; fix it and run again" >&2; exit 1; }
printf '%s\n' "$out" | replace "$mcp"
echo "mcp:        $mcp (server olympus)"

# 3. Settings: approval, permissions and hooks merged into what is there. A hook entry of
#    ours is recognised by its path and replaced, so running twice does not duplicate it and a
#    hook we dropped is removed.
settings="$target/.claude/settings.json"
[ -s "$settings" ] || echo '{}' > "$settings"
out=$(jq --slurpfile ours "$src/.claude/settings.json" '
  def ours_hook: any(.hooks[]?; (.command // "") | contains(".claude/hooks/olympus/"));
  .enabledMcpjsonServers = ((.enabledMcpjsonServers // []) + ["olympus"] | unique)
  | .permissions.allow = ((.permissions.allow // []) - $ours[0].permissions.ask + $ours[0].permissions.allow | unique)
  | .permissions.ask = ((.permissions.ask // []) + $ours[0].permissions.ask | unique)
  | .hooks = ((.hooks // {}) | map_values(map(select(ours_hook | not))) | with_entries(select(.value != [])))
  | reduce ($ours[0].hooks | to_entries[]) as $e (.; .hooks[$e.key] = ((.hooks[$e.key] // []) + $e.value))
' "$settings") || { echo "$settings is not valid JSON; fix it and run again" >&2; exit 1; }
printf '%s\n' "$out" | replace "$settings"
echo "settings:   $settings"

# 4. The company brain this project talks to, when --profile is given.
if [ -n "$profile" ]; then
  local_settings="$target/.claude/settings.local.json"
  [ -s "$local_settings" ] || echo '{}' > "$local_settings"
  out=$(jq --arg p "$profile" '.env.OLYMPUS_PROFILE = $p' "$local_settings") \
    || { echo "$local_settings is not valid JSON; fix it and run again" >&2; exit 1; }
  printf '%s\n' "$out" | replace "$local_settings"
  echo "profile:    $local_settings (OLYMPUS_PROFILE=$profile)"
fi

# 5. The CLAUDE.md section, between markers so a later install replaces it.
claude_md="$target/CLAUDE.md"
start='<!-- olympus-setup start -->'
end='<!-- olympus-setup end -->'
touch "$claude_md"
if grep -qF "$start" "$claude_md"; then
  if ! grep -qF "$end" "$claude_md"; then
    echo "$claude_md has \"$start\" without \"$end\"; fix it by hand and run again" >&2
    exit 1
  fi
  out=$(awk -v s="$start" -v e="$end" 'index($0, s) == 1 {skip = 1} !skip {print} index($0, e) == 1 {skip = 0}' "$claude_md")
  printf '%s\n' "$out" | replace "$claude_md"
fi
{
  [ -s "$claude_md" ] && [ -n "$(tail -c 1 "$claude_md")" ] && echo
  echo "$start"
  cat "$src/CLAUDE.md"
  echo "$end"
} >> "$claude_md"
echo "CLAUDE.md:  $claude_md (Olympus section)"

echo
echo "Done. If this machine has no key for ${profile:-the default} profile yet, run" \
  "$here/configure.sh${profile:+ --profile $profile}, then open Claude Code in $target."
