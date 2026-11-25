# olympus-setup

The company setup each person installs in their copilot to use their company's Olympus brain.
One adapter per copilot; this first version has the Claude Code one, in `claude-code/`.

It does three things:

1. Connects Claude Code to the brain's MCP server (`https://mcp.olympus-ai.xyz/mcp`) with your key
   (the Claude app connects with a connector instead, see "Connect").
2. Tells Claude Code how to use it (`CLAUDE.md`): company questions go to the brain first, pages are
   cited, gaps are said out loud, skills come from the brain per role, and what should change is
   sent as feedback when you ask for it.
3. Installs hooks that send usage logs to the brain's API, so the reviewer agent can learn from
   what the copilots did.

There are no versions and no local skills: the brain's skills and pages arrive through the MCP,
shaped to the company and role of the key. A copilot is connected or it is not.

## Connect

Your company's Olympus admin gives you a key. It starts with `olk_` and says which company you
belong to and your role in each area. It is personal: never share it or paste it into a project file.

There are two ways in. Pick by where you work.

| You use | Way | What you get |
|---|---|---|
| The Claude app (chat, desktop or web) | 1. A connector | The brain's tools in any chat |
| Claude Code (terminal, VS Code, or the Code tab of the app) | 2. A folder per company | The tools, plus the rules in `CLAUDE.md` (cite pages, say what is missing, send corrections) and the usage logs |

### 1. The Claude app: a connector

1. Customize > Connectors > Add > Custom connector.
2. Name: `Olympus`. URL: `https://mcp.olympus-ai.xyz/mcp`.
3. Authentication: "No sign-in".
4. Add a header: name `Authorization`, value `Bearer ` followed by your key.
5. Save and Connect.
6. In the tool permissions, allow the reads (Search brain, Read item, List items, Item history) and
   leave the rest on "ask", since those edit.
7. In a new chat, type `@Olympus` and your question.

A connector you already have for another company's brain stays as it is; add this one beside it.

### 2. Claude Code: a folder per company

Claude Code has to be opened in a folder set up for Olympus: `claude-code/` in this repo, a folder
made by an installer, or a project where you ran `install.sh`. That folder holds what connects the
brain (`.mcp.json`), the rules (`CLAUDE.md`) and the hooks; Claude Code opened anywhere else has
none of it. Nothing is set up under Customize > Connectors for Claude Code.

The step-by-step guide for people who do not use the Terminal is in `instructions/`, in
[Spanish](instructions/es.md) and [English](instructions/en.md).

**The installers (double-click).** Unzip this repo and run the one for your computer. It asks for
the company name and the key, checks the key, saves it as that company's profile, prepares the
folder `Olympus/<Company>` in your user folder, and opens Claude. Then, in Claude, open the Code tab
and choose that folder. Run it again for another company.

| | Mac | Windows |
|---|---|---|
| File | `Instalar Olympus.command` | `Instalar Olympus.bat` (runs `windows/instalar-olympus.ps1`) |
| Needs | macOS 15 or newer (it includes `jq`) | Git for Windows and `jq`; the installer offers to install both with `winget` |
| Blocked the first time? | It is not signed: System Settings > Privacy & Security > "Open Anyway" | SmartScreen: "More info" > "Run anyway" |

On Windows, Claude Code runs hooks and the MCP headers helper with Git Bash, so the folder uses the
same bash scripts as on a Mac, and the key goes to the same `%USERPROFILE%\.olympus\credentials`.
The Windows installer has not been tried on a Windows machine yet.

**By hand (Terminal).** You need `jq` for the usage logs (`brew install jq`; macOS already has `curl`).

1. Clone this repo.
2. Save your key. It goes to `~/.olympus/credentials`, the way the AWS CLI keeps its credentials:

   ```bash
   ./configure.sh
   ```

   It asks for the key without showing it and must print `Saved the key of profile [default]`.
3. Quit Claude completely (Cmd+Q, closing the window is not enough) and open it again.
4. Open the `claude-code/` folder of this repo in Claude Code. The first time it asks you to trust
   the folder and to approve the `olympus` server: say yes to both.

Why a file and not `~/.zshrc`: only the Terminal reads `~/.zshrc`. The app and VS Code start
without it, so the key arrives empty and the brain answers "invalid credential". The MCP server
(through `.claude/hooks/olympus/mcp-headers.sh`) and the hooks read the file themselves, so it works
however Claude Code was opened, and the key stays out of the environment of every other program.

If no key is found, Claude Code still starts; the server shows as not connected and the
session-start hook tells the model why.

### Keys and profiles: one per company brain

Each key belongs to one company's brain. If you work with more than one, save each key in its own
profile:

```bash
./configure.sh --profile pied-piper
```

```ini
# ~/.olympus/credentials (mode 600, written by configure.sh; other profiles are kept)
[default]
api_key = olk_...

[pied-piper]
api_key = olk_...
```

Which key a session uses, first match wins:

1. `OLYMPUS_API_KEY` in the environment: for CI or a one-off run.
2. The profile named by `OLYMPUS_PROFILE`. A project's `.claude/settings.local.json` (written by
   `install.sh --profile`) wins over the shell's.
3. The `[default]` profile.

Do not put `OLYMPUS_API_KEY` in `~/.zshrc` or in the `env` of `~/.claude/settings.json`: from there
it reaches every project and overrides the profiles. If an older version of this README had you do
that, remove it and run `configure.sh` instead.

`OLYMPUS_SHARED_CREDENTIALS_FILE` moves the credentials file. Optional: `OLYMPUS_MCP_URL` and
`OLYMPUS_API_URL` override the servers for a company that runs Olympus in its own account.

### Inside one of your own projects

To use the brain from a project you already have, instead of the `claude-code/` folder, the install
script adds the setup without removing what is there:

```bash
./install.sh /path/to/your/project
./install.sh --profile pied-piper /path/to/your/project    # pin the project to one company's brain
```

It copies the hooks to `.claude/hooks/olympus/`, adds the `olympus` server to `.mcp.json`, merges the
permissions and hooks into `.claude/settings.json`, and appends the Olympus section to `CLAUDE.md`
between two markers. With `--profile` it also writes `env.OLYMPUS_PROFILE` to
`.claude/settings.local.json` (personal, not committed). Run it again to update; it replaces its own
parts and leaves yours.

## What the hooks send

All hooks post to `POST /v1/logs` of the brain's API with the same key as the MCP, in the
background, with short timeouts. A hook that fails does nothing: it never blocks or slows
Claude Code, and never prints the key.

| When | What is sent |
|---|---|
| Session start | One log: session id, how it started, how many skills and pages your role sees. It also gives the model your name and role and the list of skills, so it reads the right one before acting. |
| Each call to an Olympus MCP tool | One log: the tool's name, how it ended (ok, not found, denied, error), the brain path it touched, the duration and the session id. When a search found nothing, it also reminds the model to say so and offer feedback. |
| Session end | One log: how many times each Olympus tool was called in the session, and why it ended. Zero calls is the "answered without consulting the brain" signal. |

Feedback is not sent by the hooks, and never on the model's own. You ask for it ("send feedback",
"subí esto al cerebro", "corregí esto"); the model drafts it from the conversation, shows it, and
calls the MCP's `send_feedback` tool when you say yes. It covers a correction, something the brain
did not have, a bad answer, and new information to add (a document's text, a fact, a whole skill).
Nobody edits the brain's pages from here: the Olympus reviewer reads the feedback a few times a day
and applies it, or proposes it to an admin, so a change shows up later, not at once.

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
  .mcp.json                        the olympus MCP server, key from mcp-headers.sh
  CLAUDE.md                        the rules the model reads
  .claude/settings.json            MCP approval, permissions (reads allowed, writes ask), hooks
  .claude/hooks/olympus/*.sh       the hooks (bash, curl, jq) and the MCP headers helper
Instalar Olympus.command           double-click installer for macOS (asks the company and the key)
Instalar Olympus.bat               double-click installer for Windows
windows/instalar-olympus.ps1       what the Windows installer runs (PowerShell 5.1)
instructions/es.md, en.md          step-by-step setup for people who do not use the Terminal
configure.sh                       saves a key in ~/.olympus/credentials, one profile per brain
install.sh                         adds the adapter to an existing project
```
