#!/bin/bash
# Install the Olympus setup for Claude Code into an existing project folder.
#
#   ./install.sh /path/to/your/project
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
target="${1:-}"

if [ -z "$target" ]; then
  echo "usage: $0 <project-dir>" >&2
  exit 2
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required (brew install jq, or apt install jq)" >&2
  exit 2
fi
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
jq --slurpfile ours "$src/.mcp.json" '.mcpServers = ((.mcpServers // {}) + $ours[0].mcpServers)' "$mcp" > "$mcp.tmp" && mv "$mcp.tmp" "$mcp"
echo "mcp:        $mcp (server olympus)"

# 3. Settings: approval, permissions and hooks merged into what is there. A hook entry of
#    ours is recognised by its path and replaced, so running twice does not duplicate it and a
#    hook we dropped is removed.
settings="$target/.claude/settings.json"
[ -s "$settings" ] || echo '{}' > "$settings"
jq --slurpfile ours "$src/.claude/settings.json" '
  def ours_hook: any(.hooks[]?; .command | contains(".claude/hooks/olympus/"));
  .enabledMcpjsonServers = ((.enabledMcpjsonServers // []) + ["olympus"] | unique)
  | .permissions.allow = ((.permissions.allow // []) + $ours[0].permissions.allow | unique)
  | .permissions.ask = ((.permissions.ask // []) + $ours[0].permissions.ask | unique)
  | .hooks = ((.hooks // {}) | map_values(map(select(ours_hook | not))) | with_entries(select(.value != [])))
  | reduce ($ours[0].hooks | to_entries[]) as $e (.; .hooks[$e.key] = ((.hooks[$e.key] // []) + $e.value))
' "$settings" > "$settings.tmp" && mv "$settings.tmp" "$settings"
echo "settings:   $settings"

# 4. The CLAUDE.md section, between markers so a later install replaces it.
claude_md="$target/CLAUDE.md"
start='<!-- olympus-setup start -->'
end='<!-- olympus-setup end -->'
touch "$claude_md"
if grep -qF "$start" "$claude_md"; then
  awk -v s="$start" -v e="$end" 'index($0, s) == 1 {skip = 1} !skip {print} index($0, e) == 1 {skip = 0}' "$claude_md" > "$claude_md.tmp"
  mv "$claude_md.tmp" "$claude_md"
fi
{
  [ -s "$claude_md" ] && [ -n "$(tail -c 1 "$claude_md")" ] && echo
  echo "$start"
  cat "$src/CLAUDE.md"
  echo "$end"
} >> "$claude_md"
echo "CLAUDE.md:  $claude_md (Olympus section)"

echo
echo "Done. Set OLYMPUS_API_KEY in your shell (see README.md), then open Claude Code in $target."
