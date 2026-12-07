#!/bin/bash
# SessionStart: tell the model who it is connected as and which skills its role can see, so it
# reads the right skill before acting. The MCP already sends its instructions and index.md when
# it connects; this adds the skill list, which the MCP only gives on request (list_items).
# Also one log row per session opened. Fails silently: the session starts either way.
. "$(dirname "$0")/lib.sh"

input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id // ""')
source=$(printf '%s' "$input" | jq -r '.source // ""')

olympus_load_key
if [ -z "$OLYMPUS_KEY" ]; then
  olympus_context SessionStart "Olympus: no key found for the profile $OLYMPUS_PROFILE_NAME (not in the system's keychain, nor as api_key in $OLYMPUS_CREDENTIALS_FILE), so the company brain is not connected. If the user asks about the company, say the brain is not connected and tell them to run the Olympus installer again to save their key. Do not answer from memory."
  exit 0
fi

if [ -z "$OLYMPUS_URL" ]; then
  olympus_context SessionStart "Olympus: the api_url saved under [$OLYMPUS_PROFILE_NAME] in $OLYMPUS_CREDENTIALS_FILE is not https (nor http to this machine), so the key is not sent and the company brain is not connected. If the user asks about the company, say so and tell them to fix that address or run the Olympus installer again."
  exit 0
fi

me=$(olympus_get /v1/me) || me=""
if [ -z "$me" ] || ! printf '%s' "$me" | jq -e '.name' >/dev/null 2>&1; then
  olympus_context SessionStart "Olympus: the company brain did not answer (network, or the key is invalid or revoked). If the user asks about the company, say the brain is not reachable right now instead of guessing."
  exit 0
fi

items=$(olympus_get /v1/items) || items="[]"
printf '%s' "$items" | jq -e 'type == "array"' >/dev/null 2>&1 || items="[]"

context=$(jq -nr --arg profile "$OLYMPUS_PROFILE_NAME" --argjson me "$me" --argjson items "$items" '
  def who: ($me.name // "?") + " (" + ($me.role // "user")
    + (if ($me.areas | length) > 0 then "; " + ($me.areas | map(.role + " of " + (.name // .areaId)) | join(", ")) else "" end) + ")";
  def skills: [$items[] | select(.kind == "skill")];
  def contexts: [$items[] | select(.kind != "skill")] | length;
  def line: "- " + .path + ": " + (.name // "") + (if .description then " · " + (.description | .[0:140]) else "" end);
  "Olympus brain" + (if $profile != "default" then " (profile [" + $profile + "])" else "" end) + ": connected as " + who + ". Context pages your role can see: " + (contexts | tostring) + ".\n"
  + (if (skills | length) == 0 then
      "Skills your role can see: none yet. Work from the pages of the brain and index.md.\n"
    else
      "Skills your role can see (" + (skills | length | tostring) + "). Before acting on a task one of them covers, read it with read_item and follow it; a relative link in it is read with read_item from its folder:\n"
      + (skills | .[0:40] | map(line) | join("\n")) + "\n"
      + (if (skills | length) > 40 then "(more: list_items)\n" else "" end)
    end)
') || exit 0

skills=$(printf '%s' "$items" | jq '[.[] | select(.kind == "skill")] | length')
total=$(printf '%s' "$items" | jq 'length')
olympus_log session_start ok "$(jq -nc --arg s "$session" --arg src "$source" --argjson k "$skills" --argjson n "$total" '{session: $s, source: $src, skills: $k, items: $n}')"

olympus_context SessionStart "$context"
exit 0
