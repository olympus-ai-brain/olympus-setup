# olympus-setup

The company setup each person installs in their copilot to use their company's Olympus brain.
One adapter per copilot; this first version has the Claude Code one, in `claude-code/`.

It does three things:

1. Connects Claude Code to the brain's MCP server (`https://mcp.olympus-ai.xyz/mcp`) with your key.
2. Tells Claude Code how to use it (`CLAUDE.md`): company questions go to the brain first, pages are
   cited, gaps are said out loud, skills come from the brain per role, corrections become feedback.
3. Installs hooks that send usage logs to the brain's API, so the reviewer agent can learn from
   what the copilots did.

There are no versions and no local skills: the brain's skills and pages arrive through the MCP,
shaped to the company and role of the key. A copilot is connected or it is not.

## Install

You need `curl` and `jq` (macOS has curl; `brew install jq` or `apt install jq`).

**Option A, a folder just for the brain.** Open Claude Code inside `claude-code/`:

```bash
export OLYMPUS_API_KEY=olk_...        # see "Getting a key"
cd olympus-setup/claude-code
claude
```

The first time, Claude Code asks you to trust the folder and to approve the `olympus` MCP server.
Say yes to both.

**Option B, inside one of your own projects.** The install script adds the setup to an existing
folder without removing what is there:

```bash
./install.sh /path/to/your/project
```

It copies the hooks to `.claude/hooks/olympus/`, adds the `olympus` server to `.mcp.json`, merges the
permissions and hooks into `.claude/settings.json`, and appends the Olympus section to `CLAUDE.md`
between two markers. Run it again to update; it replaces its own parts and leaves yours.

## Getting a key

Your company's Olympus admin creates a key for you; it starts with `olk_` and says which company
you belong to and your role in each area. Put it in the environment of the shell you start Claude
Code from, for example in `~/.zshrc`:

```bash
export OLYMPUS_API_KEY=olk_...
```

Never paste it into a file of the project. `.mcp.json` and the hooks read it from the environment.
If the key is missing, Claude Code still starts; the session-start hook tells the model the brain is
not connected.

Optional: `OLYMPUS_MCP_URL` and `OLYMPUS_API_URL` override the servers for a company that runs
Olympus in its own account.

## What the hooks send

All hooks post to `POST /v1/logs` of the brain's API with the same key as the MCP, in the
background, with short timeouts. A hook that fails does nothing: it never blocks or slows
Claude Code, and never prints the key.

| When | What is sent |
|---|---|
| Session start | One log: session id, how it started, how many skills and pages your role sees. It also gives the model your name and role and the list of skills, so it reads the right one before acting. |
| Each call to an Olympus MCP tool | One log: the tool's name, how it ended (ok, not found, denied, error), the brain path it touched, the duration and the session id. When a search found nothing, it also reminds the model to say so and offer feedback. |
| Session end | One log: how many times each Olympus tool was called in the session, and why it ended. Zero calls is the "answered without consulting the brain" signal. |

Feedback is not sent by the hooks. When you correct something the brain said, `CLAUDE.md` tells the
model to call the MCP's `send_feedback` tool after answering; Claude Code asks you before that call
runs, so you see what is sent. The same tool covers "the brain did not have it" and a bad answer,
and `publish` proposes a change for everyone (a new version if your role can edit that part, a
change request for the area's admin if not).

**Never sent by the hooks:** what you typed, the model's answers, tool arguments, tool results or the
transcript. The MCP server itself logs the arguments of each call you make through it (for example
the search words), as any server would; that is covered by your company's roles for who may read
logs.

## Headless runs (`claude -p`)

Project permissions behave differently without a person at the keyboard: the `allow` list in
`.claude/settings.json` only applies once the folder has been trusted interactively, and every
`ask` rule counts as a refusal. For a scripted run, pass the reads with `--allowedTools` and pin the
server with `--strict-mcp-config --mcp-config .mcp.json`, so no other connector of your account is
offered to the model:

```bash
claude -p "..." --output-format json --strict-mcp-config --mcp-config .mcp.json \
  --allowedTools "mcp__olympus__search_brain,mcp__olympus__read_item,mcp__olympus__list_items"
```

The hooks run the same way headless as interactively.

## Layout

```
claude-code/                       the Claude Code adapter
  .mcp.json                        the olympus MCP server, key from the environment
  CLAUDE.md                        the rules the model reads
  .claude/settings.json            MCP approval, permissions (reads allowed, writes ask), hooks
  .claude/hooks/olympus/*.sh       the hooks (bash, curl, jq)
install.sh                         adds the adapter to an existing project
```
