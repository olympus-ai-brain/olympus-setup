# How to connect Claude to your company's brain

Olympus is your company's brain: clients, products, processes and policies in one place.
This guide connects your Claude to that brain so you can ask it about the company.
It takes about 5 minutes and needs no programming. To learn more about Olympus, see
[olympus-ai.xyz](https://olympus-ai.xyz).

[Versión en castellano](es.md)

## Before you start

- **Your Olympus key.** Your company's Olympus admin gives it to you. It starts with `olk_`.
  It is personal: do not share it, do not send it in a chat and do not paste it into any document.
- **The Claude app** installed on your computer: [claude.ai/download](https://claude.ai/download).

## Where will you use Olympus?

| If you use Claude to… | Follow |
|---|---|
| Chat (ask, write, summarize) | **Option A: the Claude chat** |
| The **Code** tab of the Claude app | **Option B: the installer** |

If you are not sure, start with A.

## Option A: the Claude chat

1. In the Claude app, go to **Customize > Connectors**, click **+ Add** and choose **Add custom
   connector**.
2. For the URL, paste `https://mcp.olympus-ai.xyz/mcp` and click **Continue**.
3. For the name, use `Olympus`. If you will connect more than one company, use each one's name,
   for example `Olympus Pied Piper`.
4. Under **Sign-in method**, choose **API key**:
   - Paste your key.
   - Under **Send as**, choose **Authorization: Bearer**.
5. Click **Add**.
6. Open the **Olympus** connector, **Permissions** tab. Set the tools that read (Search brain,
   Read item, List items, Item history) to **Always allow** and leave the rest on **Needs
   approval**, since those change things in the brain.
7. Open a new chat. With the **+** button (bottom left), go to **Connectors** and check that
   **Olympus** is on. Then ask your question: Claude uses the brain when it is about the company.

If you see **Authentication** instead of **Sign-in method**, choose **No sign in** and, under
**Request headers**, add one named `Authorization` with the value `Bearer ` (with a space) followed
by your key.

For another company, repeat these steps with that company's key.

**If Claude asks for approval every time it reads the brain** ("Your organization requires your
approval"), that is a rule of your company's Claude account. You can click **Allow once**: those
tools only read. To stop it asking, your company's Claude admin goes to **Organization settings >
Connectors > Olympus**, **Tools** tab, and sets the reading tools to **Always allow**.

## Option B: the installer (Code tab)

### 1. Get the installer

Download the zip of this repository you were given and unzip it (double-click the zip).

You only open the installer for your system. The `instructions` folder holds this guide: if you
double-click `en.md` and the Mac says no application is set to open it, that is expected; open it
with right-click > **Open With > TextEdit**, or keep reading here.

### 2. Open it

**On a Mac:**

1. Check your version in the Apple menu, top left > **About This Mac**. It needs **macOS 15 or
   newer**. On an older one, update macOS or use **Option A**: there the installer opens, but
   stops with "Falta jq".
2. Double-click **Instalar Olympus (Mac).command**.
3. The first time, the Mac blocks it with a warning that the developer cannot be verified or that
   the file may contain malware. That is expected: the installer is not signed by Apple. Click
   **OK** or **Done** (not **Move to Trash**), then:
   1. Open **System Settings > Privacy & Security**.
   2. Scroll to the bottom and click **Open Anyway** next to "Instalar Olympus (Mac).command".
   3. Confirm with your Mac password. If it asks again, click **Open**.

**On Windows:** double-click **Instalar Olympus (Windows).bat**.

If "Windows protected your PC" appears, click **More info**, then **Run anyway**.
If it offers to install **Git for Windows**, accept: Claude needs it to connect to Olympus.

### 3. Fill in the two fields

The installer's windows are in Spanish:

- **Nombre de la empresa** (company name): whatever you want to call it, for example `Pied Piper`.
- **Tu clave de Olympus** (your key): paste it whole. It is hidden while you type; that is normal.

If you already have companies saved, the installer lists them first: pick one and it does not ask for
the key (on Windows, leave it empty). For a new one, pick **Otra empresa…** (on Windows, type the name).

The installer checks that the key works. If it does, it creates an **Olympus/Pied Piper** folder inside
your user folder and opens Claude.

### 4. Open the folder in Claude

1. In the Claude app, go to the **Code** tab.
2. Choose the **Olympus/Pied Piper** folder (the one the installer created).
3. The first time, Claude asks two questions: whether you trust the folder and whether you approve
   the `olympus` server. Answer yes to both.

### 5. Try it

Ask something about the company, for example: *"Which clients do we have?"*. The answer should
cite the brain page it comes from (something like `clientes/acme.md`).

## If you work with more than one company

Open the installer again and enter the other company's name and key. Each one gets its own folder
(`Olympus/Pied Piper`, `Olympus/Other`). In Claude, the folder you choose decides which brain you talk to.

## If something does not work

| What happens | What to do |
|---|---|
| "La clave no es válida o fue revocada" (the key is invalid or revoked) | Copy it again, whole. If it still fails, ask the admin for a new one. |
| "No se pudo llegar a Olympus" (could not reach Olympus) | Check your internet connection and try again in a while. |
| Claude says the brain is not connected | Quit Claude completely (on a Mac, Cmd+Q) and open it again. Check that you chose the Olympus folder in the Code tab. |
| Claude answers without citing brain pages | Check that you are in the Olympus folder and not another one. |
| Your key leaked or you lost it | Tell the admin so they revoke it and give you a new one. Then run the installer again with the new key. |

If none of this solves it, tell whoever gave you Olympus.

## What the brain does

This comes with every Olympus brain, with nothing for you to set up. The right-hand column says what
to ask Claude to use each one, or **Automatic** if the brain does it on its own. These are not exact
commands: say it in your own words.

| What it does | How you use it |
|---|---|
| **Everything in one place.** Clients, products, processes, policies and people, in pages organized by area and linked to each other. Every fact says which document it comes from. | *"What does the brain know about…?"* · *"Which areas does the brain have?"* |
| **Everyone sees their part.** Your key says which role you have in each area, and Claude only sees, and shows you, what your role allows. | **Automatic.** |
| **It answers with sources.** Every answer says which page it used. If something is not in the brain, Claude says so instead of making it up. | **Automatic.** If an answer cites nothing: *"Look it up in the brain."* |
| **Skills for your role.** Step-by-step recipes your company wrote for recurring tasks. They arrive on their own based on your role, and Claude follows them when a task calls for it. | *"Which skills do I have, and what is each one for?"* |
| **Feedback from the chat.** Anyone can correct a fact, fill in what is missing or add a document. Claude shows you the draft and sends nothing until you confirm. | *"This is wrong, correct it in the brain."* · *"Add this to the brain."* · *"Add this document to the brain."* |
| **A reviewer agent that keeps it current.** An Olympus agent reads the team's feedback a few times a day and updates the pages. Anything that needs a decision goes to an admin. | **Automatic.** If you are an admin: *"Which changes are waiting for my approval?"* |
| **An automatic review.** It looks for pages that contradict each other, outdated facts and gaps, and leaves them noted for the admin. | **Automatic.** If you are an admin: *"Search the whole brain and give me all the inconsistencies I have to review, not just the first few."* · *"What feedback has the team sent?"* |
| **Every page's history.** Nothing is deleted: each change is kept with its version, who decided it and why. | *"What changed on this page, and why?"* |
| **It learns from use.** It records how it is used (what was searched for and what was not found) to learn what it is missing. It does not keep your conversations or Claude's answers. | **Automatic.** |

## Getting the most out of the brain

Once connected, the brain is like a colleague who knows the whole company and always tells you
where an answer comes from. This is what is worth knowing to make the most of it.

### 1. Ask it about the company

Ask the way you would ask someone who has been at the company for years. For example:

- *"What is the process for setting up a new client?"*
- *"Who handles purchasing, and what do they need from me?"*
- *"What is our returns policy?"*
- *"Summarize what we know about this client before tomorrow's meeting."*
- *"What changed in this policy, and who decided it?"*

You can also have it work with what it knows: *"Using the brain, answer this email"*, *"Put
together the onboarding for a new person in my area"*.

What helps:

- **Be specific.** Name the client, the area or the date. "What did we promise this client in the
  last proposal?" works better than "tell me about the client".
- **Check where it comes from.** Every answer cites the brain page it used. If it cites nothing,
  it answered from memory: ask it to look in the brain.
- **If it is not there, it says so.** The brain does not make things up: if something is missing,
  Claude tells you. That is useful too, because it is a gap to fill (see point 3).
- **Everyone sees their part.** You see what your role allows. If something you expected does not
  show up, it may be a permissions matter: check with the admin.
- **One chat per topic.** For something new, open a new chat.

### 2. Ask it what it can do

Besides pages, the brain has **skills**: step-by-step recipes your company wrote for recurring tasks,
such as preparing a meeting, writing a proposal or drafting a report. Each role sees its own. Ask:

- *"Which skills do I have, and what is each one for?"*
- *"Is there a skill for preparing a client meeting?"*

When a skill covers what you ask for, Claude reads it and follows it on its own. You do not need
to name it.

### 3. Send feedback when something is missing or wrong

The brain gets better with what the team corrects. When an answer is wrong, outdated or incomplete,
say so in your own words:

- *"This is wrong: someone else is in charge now. Correct it in the brain."*
- *"Add what we discussed in this meeting to the brain."* (paste the notes)
- *"Add this document to the brain."* (attach it or paste the text)

Claude shows you the draft before sending it, and sends it only when you say yes. It never sends
feedback on its own. It does not show up in the brain at once: the Olympus reviewer reads it a few
times a day and applies it, or passes it to an admin to approve.

### 4. If you are an admin

If your role is admin (or superadmin), the brain keeps things for you to review: the inconsistencies
its automatic review finds (pages that contradict each other, outdated facts, gaps) and the feedback
the team sends. Do not wait for them to show up; ask:

- *"Search the whole brain and give me all the inconsistencies I have to review, not just the first few."*
- *"What feedback has the team sent?"*
- *"Which changes are waiting for my approval?"*

It lists them numbered, with the evidence for each. Answer in your own words ("number 2 is like
this; ignore number 3") and Claude sends it to the reviewer, who updates the pages. A short while
each week is enough to keep the brain current.

The more the team uses it and corrects it, the better its answers get.
