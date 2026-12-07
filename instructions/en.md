# How to connect Claude to your company's brain

Olympus is your company's brain: clients, products, processes and policies in one place.
This guide connects your Claude to that brain so you can ask it about the company.
It takes about 5 minutes and needs no programming. To learn more about Olympus, see
[olympus-ai.xyz](https://olympus-ai.xyz).

[Versión en castellano](es.md)

## Before you start

- **Your work email**, the one your company added to Olympus. You sign in with it.
- **For option B only, your Olympus key.** Your company's Olympus admin gives it to you. It
  starts with `olk_`. It is personal: do not share it, do not send it in a chat and do not paste it
  into any document.
- **The Claude app** installed on your computer: [claude.ai/download](https://claude.ai/download).

## Where will you use Olympus?

| If you use Claude to… | Follow |
|---|---|
| Chat (ask, write, summarize) | **Option A: the Claude chat** |
| The **Code** tab of the Claude app | **Option B: the installer** |

If you are not sure, start with A.

## Option A: the Claude chat

1. In the Claude app, go to **Customize > Connectors > Add > Custom connector**. If your company
   is on a Team or Enterprise plan, an owner adds it once in **Organization settings > Connectors**
   and you only click **Connect**: go on from step 3.
2. Fill in:
   - Name: `Olympus`. If you will connect more than one company, use each one's name, for
     example `Olympus Pied Piper`.
   - URL: `https://mcp.olympus-ai.xyz/mcp`
   - Nothing else: no key, no header.
3. Click **Connect**. Olympus's page opens: sign in with your work email, pick the company if you
   are in more than one, and click **Permitir** (allow).
4. In the tool permissions, set the ones that read (Search brain, Read item, List items, Item
   history) to **Allow** and leave the rest on **Ask**, since those change things in the brain.
5. Open a new chat and ask your question. Claude uses the brain on its own when it is about the
   company; you can type `@Olympus` to point it there, but you do not have to.

For another company, add another connector with its name and pick that company when you sign in.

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
4. Type `/mcp`, choose `olympus` and **Authenticate**. Olympus's page opens: sign in with your work
   email, pick the same company as in the installer and click **Permitir** (allow). Only the first
   time; the installer's key stays so Olympus sees how you use the brain.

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
| "No tienes acceso" when you sign in | Your email is not in that company's team in Olympus, or your user is disabled. Ask the admin to add you with that email. |
| Claude says the brain is not connected | Quit Claude completely (on a Mac, Cmd+Q) and open it again. Check that you chose the Olympus folder in the Code tab. |
| Claude answers without citing brain pages | Check that you are in the Olympus folder and not another one. |
| Your key leaked or you lost it | Tell the admin so they revoke it and give you a new one. Then run the installer again with the new key. |

If none of this solves it, tell whoever gave you Olympus.
