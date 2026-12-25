# Olympus Setup

[Olympus](https://olympus-ai.xyz) gives a company a brain: what it knows (clients, products,
processes, policies) in one place, connected to the copilots its team already uses, and kept up to
date by what those copilots learn in use. To bring Olympus to your company, see
[olympus-ai.xyz](https://olympus-ai.xyz).

This repository is for people whose company already uses Olympus: it is the setup each person
installs in their copilot to use their company's brain. One adapter per copilot; this first
version has the Claude Code one: the installers copy `template/` into a folder per company.

It does three things:

1. Connects Claude Code to the brain's MCP server (`https://mcp.olympus-ai.xyz/mcp`): you sign in
   with your work email the first time, and no key is saved on your computer (the Claude app
   connects with a connector instead, see "Connect").
2. Tells Claude Code how to use it (`CLAUDE.md`): company questions go to the brain first, pages are
   cited, gaps are said out loud, skills come from the brain per role, and what should change is
   sent as feedback when you ask for it.
3. Installs hooks that tell the MCP server which conversation each question and each brain call
   belong to, so Olympus can count conversations and those answered without the brain.

There are no versions and no local skills: the brain's skills and pages arrive through the MCP,
shaped to the company and role you signed in with. A copilot is connected or it is not.

## Connect

You sign in with your work email, the one your company gave Olympus; no key. There are two ways
in. Pick by where you work.

### Who gets in, and what they see

What lets a person in is the **domain** of their email, not a list of people. The Olympus team
loads each company's domains (`empresa.com`); an email outside them (a Gmail) gets in only as an
exception, one by one. WorkOS, the sign-in page, only checks who the person is and that the email
is verified: nobody is added to anything in WorkOS.

1. In their copilot (Grokbot, Claude…) the person adds the Olympus connector, and a browser opens.
2. They sign in with their work email (`juan@empresa.com`).
3. Olympus's page asks "¿Conectar Grokbot con Empresa?", and they click **Permitir**.
4. Back in the copilot, it is connected. The first time, Olympus creates the person right then, in
   no area.
5. In no area, they see only what belongs to the whole company. Nobody is notified that they
   joined; it stays in the company's activity log.
6. To see an area's pages, someone gives them a role there: the company's superadmin or that
   area's admin, from Team in the admin UI, where people who joined on their own show in no area;
   until the admin UI is live, the Olympus team. Loading the people with their roles before they
   sign in skips this step: they see their areas from the first time.

To cut someone off, disable the person: removing the domain only stops new sign-ins.

| You use | Way | What you get |
|---|---|---|
| The Claude app (chat, desktop or web) | 1. A connector | The brain's tools in any chat |
| Claude Code (terminal, VS Code, or the Code tab of the app) | 2. A folder per company | The tools, plus the rules in `CLAUDE.md` (cite pages, say what is missing, send corrections) and the conversation log |
| Grokbot | 3. A custom connector | The brain's tools in Grokbot's chats and bots |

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
the company name, prepares the folder `Olympus/<Company>` in your user folder, and opens Claude.
Then, in Claude, open the Code tab and choose that folder, and sign in: `/mcp` › `olympus` ›
Authenticate opens Olympus's page, where you sign in with your work email and pick the company.
Run it again for another company.

| | Mac | Windows |
|---|---|---|
| File | `Instalar Olympus (Mac).command` | `Instalar Olympus (Windows).bat` (runs `scripts/instalar-olympus.ps1`) |
| Needs | macOS 15 or newer (it includes `jq`) | Git for Windows, which Claude Code uses; the installer offers to install it with `winget` |
| Blocked the first time? | Not signed: System Settings > Privacy & Security > "Open Anyway" | Not signed: SmartScreen, "More info" > "Run anyway" |

The Windows installer has not been tried on a Windows machine yet.

Without a screen (stdin piped), the Mac installer reads the company name from stdin instead of a
dialog: `printf 'Pied Piper\n' | ./"Instalar Olympus (Mac).command"`.

### No key on your computer

Claude Code signs in to the MCP server: the olympus server in `.mcp.json` carries no key, the first
`/mcp` › `olympus` › Authenticate opens Olympus's sign-in page, and Claude Code keeps its token in
its own store and refreshes it. The installer saves no key and no token.

`.mcp.json` also names the profile (`X-Olympus-Profile`). Claude Code keeps one sign-in per MCP
server setup, so without it the second company's folder would answer with the first one's sign-in;
with it, each folder asks for its own (measured with Claude Code 2.1.341).

Until you sign in, Claude Code says "1 MCP server needs authentication · run /mcp" when it opens,
and each question shows "UserPromptSubmit hook failed: MCP server 'olympus' not connected" (the
conversation hook, below); the answer is not held back.

**A company's own address.** A company that runs Olympus in its own account (or a local stack) puts
its MCP address in `~/.olympus/credentials`, under the profile named after the company (its name
without accents, in lowercase, with dashes: `Café Martínez` is `cafe-martinez`), and runs the
installer again: it writes that address into the folder's `.mcp.json`. It must be https, or http
to this machine (`http://localhost:3100/mcp` for a local stack), with no user in it; any other stops
the installer. An address in the environment (`OLYMPUS_MCP_URL`) is not read.

```ini
[cliente]
mcp_url = https://mcp.olympus.example.com/mcp
```

`OLYMPUS_SHARED_CREDENTIALS_FILE` moves that file.

### Your other connectors

The folder is also where your own connectors go (a CRM, for example): the server in `.mcp.json`,
beside `olympus`, and its key in `.env`, which the installer creates with no keys in it. Running the
installer again keeps both: it sets only the `olympus` server again and never touches an existing
`.env`. An `.mcp.json` that is not valid JSON stops it.

Claude Code does not load `.env` on its own, so a `${VAR}` in `.mcp.json` does not see it: the
command that needs a key loads the file first (`set -a; . ./.env; set +a`). `.env` is plain text on
your computer: give each key the least access it needs, and do not share the folder with it inside.

### 3. Grokbot: a custom connector

1. Remove any Olympus connector you added before with a key in its headers, so the key is not
   used in place of the sign-in.
2. Add a custom connector with:
   - Name: `Olympus`, or the company's name if you connect more than one.
   - Type: **Remote HTTPS**, not Command. Command runs a program (`npx ...`) where Grokbot
     runs, not on your computer, so no browser opens for you.
   - Server URL: `https://mcp.olympus-ai.xyz/mcp`, exactly this one. The old address
     (`mcp.app.olympus-ai.xyz`) still takes a key but does not sign in: the server names
     `mcp.olympus-ai.xyz` as itself, and a copilot that checks it refuses to start the
     sign-in, so it asks for a key instead.
   - HTTP headers and Client ID: empty. Grokbot registers itself.
3. Add it and connect: Olympus's page opens in your browser; sign in with your work email, pick
   the company and click **Permitir**. Back in Grokbot, the connector is connected.

Atlas (`atlas/`) publishes through this connector, so the person who connects it for Atlas needs a
role in every area that has bots.

## What the hooks send

The hooks run no script and hold no key: each is an `mcp_tool` hook that calls the MCP server's
`log_conversation` tool with Claude Code's own sign-in, and the server writes the row. The MCP
protocol carries no conversation (Claude Code 2.1.341 opens with `server/discover`, sends no
session header, and keeps the connection across `/clear`), so this is how a row names one.

| When | What is sent |
|---|---|
| Each question you send | Claude Code's session id. One conversation is every row with that id; `--resume` keeps it, `/clear` starts a new one. |
| After each call to an Olympus tool | The session id and the tool's name. A conversation with none is "answered without consulting the brain". |

The MCP server logs every tool call on its own (the tool, its arguments such as the search words,
how it ended), as any server would; that is covered by your company's roles for who may read logs.
Who you are, your role, your skills and the brain's `index.md` reach the model in the MCP server's
instructions when it connects, so no hook asks for them. A search that finds nothing says so in its
own answer, with what to do next.

Feedback is not sent by the hooks, and never on the model's own. You ask for it ("send feedback",
"subí esto al cerebro", "corregí esto"); the model drafts it from the conversation, shows it, and
calls the MCP's `send_feedback` tool when you say yes. It covers a correction, something the brain
did not have, a bad answer, and new information to add (a document's text, a fact, a whole skill).
Nobody edits the brain's pages from here: the Olympus reviewer reads the feedback a few times a day
and applies it, or proposes it to an admin, so a change shows up later, not at once. Ask what happened
to what you sent ("¿qué pasó con lo que mandé?") and the model answers with the MCP's `list_sent`:
each change and feedback of yours, where it stands, who decided it and, if it was rejected, why.

**Never sent by the hooks:** what you typed, the model's answers, tool arguments, tool results or the
transcript.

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

The hooks run the same way headless as interactively; `log_conversation` needs no `--allowedTools`.

## Layout

```
Instalar Olympus (Mac).command     double-click installer for macOS (asks the company)
Instalar Olympus (Windows).bat     double-click installer for Windows
instructions/es.md, en.md          step-by-step setup for people who do not use the Terminal
scripts/instalar-olympus.ps1       what the Windows installer runs (PowerShell 5.1)
template/                          what the installers copy into ~/Olympus/<Company>
  .mcp.json                        the olympus MCP server; it signs in with OAuth, no key
  .env                             empty, for the keys of the person's other connectors
  CLAUDE.md                        the rules the model reads
  .claude/settings.json            MCP approval, permissions (reads allowed, writes ask), the mcp_tool hooks
atlas/                             Atlas, the Grokbot bot that keeps each Grokbot bot's page in the brain
```

`atlas/` is not installed by the installers: Atlas's box downloads its scripts at a fixed commit, as
[`atlas/README.md`](atlas/README.md) says. They read only local files and never call Olympus; Atlas
publishes through Grokbot's Olympus connector, with no key.

At the root is only what a person opens after unzipping. The Windows installer is a `.bat` that
runs the `.ps1`, because double-clicking a `.ps1` opens it in Notepad instead of running it.
