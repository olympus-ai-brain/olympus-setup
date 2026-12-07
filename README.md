# Olympus Setup

[Olympus](https://olympus-ai.xyz) gives a company a brain: what it knows (clients, products,
processes, policies) in one place, connected to the copilots its team already uses, and kept up to
date by what those copilots learn in use. To bring Olympus to your company, see
[olympus-ai.xyz](https://olympus-ai.xyz).

This repository is for people whose company already uses Olympus: it is the setup each person
installs in their copilot to use their company's brain. One adapter per copilot; this first
version has the Claude Code one: the installers copy `template/` into a folder per company.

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

1. Customize > Connectors > Add > Custom connector. On a Team or Enterprise plan an owner adds it
   once in Organization settings > Connectors, and each person only clicks Connect.
2. Name: `Olympus`. URL: `https://mcp.olympus-ai.xyz/mcp`. No key, no header.
3. Connect: Olympus's page opens; sign in with your work email, pick the company, click Permitir.
4. In the tool permissions, allow the reads (Search brain, Read item, List items, Item history) and
   leave the rest on "ask", since those edit.
5. In a new chat, ask your question. Claude reaches for the brain on its own when the question is
   about the company; typing `@Olympus` points it there, but it is not needed.

A connector you already have for another company's brain stays as it is; add this one beside it.

### 2. Claude Code: a folder per company

Claude Code has to be opened in a folder set up for Olympus, made by an installer. That folder holds
what connects the brain (`.mcp.json`), the rules (`CLAUDE.md`) and the hooks; Claude Code opened
anywhere else has none of it. Nothing is set up under Customize > Connectors for Claude Code.

The step-by-step guide for people who do not use the Terminal is in `instructions/`, in
[Spanish](instructions/es.md) and [English](instructions/en.md).

**The installers (double-click).** Unzip this repo and run the one for your computer. It asks for
the company name and the key, checks the key, saves it in the system's keychain under that company's profile, prepares the
folder `Olympus/<Company>` in your user folder, and opens Claude. Then, in Claude, open the Code tab
and choose that folder. Run it again for another company. The companies whose key is already saved
are listed first: picking one asks for nothing else (on Windows, leave the key empty).

| | Mac | Windows |
|---|---|---|
| File | `Instalar Olympus (Mac).command` | `Instalar Olympus (Windows).bat` (runs `scripts/instalar-olympus.ps1`) |
| Needs | macOS 15 or newer (it includes `jq`) | Git for Windows and `jq`; the installer offers to install both with `winget` |
| Blocked the first time? | Not signed: System Settings > Privacy & Security > "Open Anyway" | Not signed: SmartScreen, "More info" > "Run anyway" |

On Windows, Claude Code runs hooks with Git Bash, so the folder uses the
same bash scripts as on a Mac, the profile goes to the same `%USERPROFILE%\.olympus\credentials`,
and the key to Windows's Credential Manager.
The Windows installer has not been tried on a Windows machine yet.

Without a screen (stdin piped), the Mac installer reads the two answers from stdin instead of
dialogs:
`printf 'Pied Piper\nolk_...\n' | ./"Instalar Olympus (Mac).command"`.

### Keys and profiles: one per company brain

The installer saves each company's key in the system's keychain, under that company's profile, and
pins that company's folder to the profile. `~/.olympus/credentials` lists the profiles, the way the
AWS CLI keeps its credentials, with an address when the company has its own (below), and no key:

```ini
# ~/.olympus/credentials (mode 600; running the installer again keeps every other line)
[pied-piper]

[cliente]
api_url = https://olympus.example.com
```

| | Where the key is | How the hooks read it |
|---|---|---|
| Mac | Keychain, login keychain: service `olympus`, account the profile (Keychain Access shows it as "Olympus (pied-piper)") | `security find-generic-password -w` |
| Windows | Credential Manager, Web Credentials: resource `olympus`, user the profile | PowerShell's built-in `PasswordVault` |
| Linux | `api_key = olk_...` under the profile in the file, mode 600 | the file |

A key a former install left in the file is moved to the keychain the next time the installer runs
for that company, and removed from the file; until then the hooks still read it there. Each
company's key moves on its own install, since the hooks in that company's folder are updated then.

The key never becomes an argument another process can see: the Mac installer adds the item through
`security -i`, which reads the command from stdin, and the hooks get it back on a pipe. The item
trusts only `/usr/bin/security`, so the hooks read it with no prompt, and any program of yours could
read it the same way, as it could read the file before; what the keychain adds is that the key is
encrypted at rest, with your login, and kept out of backups and synced dotfiles. On Windows the
same holds for Credential Manager; its Web Credentials may sync to your other Windows devices if
password sync is on for your Microsoft account. A locked keychain (a session over SSH) gives no key:
the hooks send nothing.

Why not `~/.zshrc`: only the Terminal reads `~/.zshrc`. The app and VS Code start without it, so
the key arrives empty and the brain answers "invalid credential". The hooks read the keychain
themselves, so it works however Claude Code was opened, and the key stays out of the environment of
every other program.

**The MCP server signs in; the key is the hooks'** (workspace ADR 0027 and 0012 as amended). The
olympus server in `.mcp.json` carries no key: the first `/mcp` › `olympus` › Authenticate opens
Olympus's sign-in page, and Claude Code keeps the `olm_` token in its own store and refreshes it.
The hooks still send the installer's `olk_` key, because the session's start and end and its
tool log are not calls the MCP server sees. Pick the same company at sign-in as in the installer:
otherwise the brain answers for one company and the logs go to another.

If no key is found, Claude Code still starts and the server still signs in; the hooks send nothing
and the session-start hook tells the model why.

Which key a session uses: the profile named by `OLYMPUS_PROFILE` (the folder's
`.claude/settings.local.json`, written by the installer, wins over the shell's), else the
`[default]` profile. A key in the environment is not read: `OLYMPUS_API_KEY` is no longer.

`OLYMPUS_SHARED_CREDENTIALS_FILE` moves the credentials file (the profiles; the key stays in the
keychain).

**The key goes only to Olympus.** The hooks and the installers send it only
to Olympus's own addresses (`https://api.olympus-ai.xyz`, `https://mcp.olympus-ai.xyz/mcp`), and
the helper only to the exact address the folder's `.mcp.json` names. A company that runs Olympus in its own account (or a local stack)
puts its addresses in the profile whose key they are for; never in a variable, since a
project's `.claude/settings.json` can set those:

```ini
[cliente]
api_url = https://olympus.example.com
mcp_url = https://mcp.olympus.example.com/mcp
```

Then run the installer again for that company: it writes `mcp_url` into the folder's `.mcp.json`.
An address in the profile must be https, or http to this machine (`http://localhost:3000` for a
local stack), with no user in it; any other sends nothing, and the installer stops and says so.
`OLYMPUS_API_URL` and `OLYMPUS_MCP_URL` are no longer read, nor is curl's own configuration
(`.curlrc`, `CURL_CA_BUNDLE`), and a proxy is skipped for a local stack's http. This guards against an
address set in the environment, not against an environment someone else controls: whoever sets
`PATH` or `BASH_ENV` for the hooks runs their own code.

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
Instalar Olympus (Mac).command     double-click installer for macOS (asks the company and the key)
Instalar Olympus (Windows).bat     double-click installer for Windows
instructions/es.md, en.md          step-by-step setup for people who do not use the Terminal
scripts/instalar-olympus.ps1       what the Windows installer runs (PowerShell 5.1)
template/                          what the installers copy into ~/Olympus/<Company>
  .mcp.json                        the olympus MCP server; it signs in with OAuth, no key
  CLAUDE.md                        the rules the model reads
  .claude/settings.json            MCP approval, permissions (reads allowed, writes ask), hooks
  .claude/hooks/olympus/*.sh       the hooks (bash, curl, jq)
```

At the root is only what a person opens after unzipping. The Windows installer is a `.bat` that
runs the `.ps1`, because double-clicking a `.ps1` opens it in Notepad instead of running it.
