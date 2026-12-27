# Double-click installer for Windows. "Instalar Olympus (Windows).bat" at the root of the repo runs it.
#
# Same job as "Instalar Olympus (Mac).command" on a Mac: asks for the company name, sets up the folder
# %USERPROFILE%\Olympus\<Company> and opens Claude. It asks for no key: Claude Code signs in to the
# MCP server the first time. It checks for Git for Windows, which Claude Code uses to run its
# commands, and offers to install it with winget.
#
# -NoGui reads the company name from stdin instead of showing a dialog.
# Written for Windows PowerShell 5.1. Saved as UTF-8 with BOM so 5.1 reads the accents right.

param([switch]$NoGui)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Src = Join-Path $Root 'template'
$Utf8 = New-Object System.Text.UTF8Encoding $false

if (-not $NoGui) {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  [System.Windows.Forms.Application]::EnableVisualStyles()
}

function Say([string]$Text, [string]$Icon = 'Information') {
  # Write-Host: shown even when the caller captures the output ($Mcp = Address ...).
  if ($NoGui) { Write-Host $Text; return }
  [void][System.Windows.Forms.MessageBox]::Show($Text, 'Olympus', 'OK', $Icon)
}

function Fail([string]$Text) {
  Say $Text 'Error'
  exit 1
}

function Ask-YesNo([string]$Text) {
  if ($NoGui) { return $true }
  return ([System.Windows.Forms.MessageBox]::Show($Text, 'Olympus', 'YesNo', 'Question') -eq 'Yes')
}

# The company's name, or $null when cancelled.
function Ask {
  $form = New-Object System.Windows.Forms.Form
  $form.Text = 'Instalar Olympus'
  $form.StartPosition = 'CenterScreen'
  $form.FormBorderStyle = 'FixedDialog'
  $form.MaximizeBox = $false
  $form.MinimizeBox = $false
  $form.ClientSize = New-Object System.Drawing.Size(420, 130)
  $form.Font = New-Object System.Drawing.Font('Segoe UI', 10)

  $l1 = New-Object System.Windows.Forms.Label
  $l1.Text = 'Nombre de la empresa (por ejemplo: Pied Piper)'
  $l1.SetBounds(16, 14, 388, 22)
  $name = New-Object System.Windows.Forms.TextBox
  $name.SetBounds(16, 38, 388, 26)

  $ok = New-Object System.Windows.Forms.Button
  $ok.Text = 'Seguir'
  $ok.DialogResult = 'OK'
  $ok.SetBounds(220, 84, 88, 30)
  $cancel = New-Object System.Windows.Forms.Button
  $cancel.Text = 'Cancelar'
  $cancel.DialogResult = 'Cancel'
  $cancel.SetBounds(316, 84, 88, 30)

  $form.Controls.AddRange(@($l1, $name, $ok, $cancel))
  $form.AcceptButton = $ok
  $form.CancelButton = $cancel
  $form.Topmost = $true
  if ($form.ShowDialog() -ne 'OK') { return $null }
  return $name.Text
}

function Find-GitBash {
  $candidates = @()
  if ($env:CLAUDE_CODE_GIT_BASH_PATH) { $candidates += $env:CLAUDE_CODE_GIT_BASH_PATH }
  $git = Get-Command git.exe -ErrorAction SilentlyContinue
  if ($git) { $candidates += (Join-Path (Split-Path -Parent (Split-Path -Parent $git.Source)) 'bin\bash.exe') }
  $candidates += (Join-Path $env:ProgramFiles 'Git\bin\bash.exe')
  if ($env:LOCALAPPDATA) { $candidates += (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe') }
  foreach ($c in $candidates) { if ($c -and (Test-Path $c)) { return $c } }
  return $null
}

function Winget-Install([string]$Id) {
  if (-not (Get-Command winget.exe -ErrorAction SilentlyContinue)) { return $false }
  & winget.exe install --id $Id -e --silent --accept-source-agreements --accept-package-agreements | Out-Null
  return ($LASTEXITCODE -eq 0)
}

# A setting of the profile (mcp_url), or ''. Case counts, as in the Mac installer.
function Saved-Setting([string]$File, [string]$ProfileName, [string]$Name) {
  if (-not (Test-Path $File)) { return '' }
  $section = ''
  foreach ($line in [IO.File]::ReadAllLines($File)) {
    $t = $line -replace '\s', ''
    if ($t -clike '#*' -or $t -clike ';*') { continue }
    if ($t -cmatch '^\[(.+)\]$') { $section = $Matches[1]; continue }
    if ($t -clike "$Name=?*" -and $section -ceq $ProfileName) { return $t.Substring($Name.Length + 1) }
  }
  return ''
}

# The MCP's address, the Mac installer's rule: the one saved in the profile, which must be https or
# http to this machine, else Olympus's. Never from the environment. A saved one that breaks the
# rule stops the installer.
function Address([string]$File, [string]$ProfileName, [string]$Name, [string]$Default) {
  $url = Saved-Setting $File $ProfileName $Name
  if (-not $url) { return $Default }
  if ($url -cnotmatch '@' -and $url -cmatch '^(https://.+|http://(127\.0\.0\.1|localhost)([:/].*)?)$') { return $url.TrimEnd('/') }
  Fail "La dirección $Name de tu perfil ($url) no es https: corregila en $File o borrala."
}

# --- Files from a downloaded zip carry the "came from the internet" mark; clear it on ours.
Get-ChildItem -Path $Root -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue

# --- Git for Windows: Claude Code runs its commands with its bash.
$bash = Find-GitBash
if (-not $bash) {
  if (-not (Ask-YesNo "Olympus necesita Git para Windows, que Claude Code usa para correr sus scripts.`n`n¿Lo instalo ahora? Tarda un par de minutos.")) {
    Fail "Sin Git para Windows no se puede seguir. Instalalo desde https://git-scm.com/download/win y volvé a abrir este instalador."
  }
  if (-not (Winget-Install 'Git.Git')) {
    Fail "No se pudo instalar Git para Windows. Instalalo desde https://git-scm.com/download/win y volvé a abrir este instalador."
  }
  $bash = Find-GitBash
  if (-not $bash) { Fail "Git para Windows quedó instalado, pero hay que reiniciar la computadora. Después volvé a abrir este instalador." }
}

# --- The company.
$credentials = if ($env:OLYMPUS_SHARED_CREDENTIALS_FILE) { $env:OLYMPUS_SHARED_CREDENTIALS_FILE } else { Join-Path $env:USERPROFILE '.olympus\credentials' }
if ($NoGui) {
  $answer = [Console]::In.ReadLine()
} else {
  $answer = Ask
  if ($null -eq $answer) { exit 0 }
}
$name = ("" + $answer).Trim() -replace '[\\/:*?"<>|]', ''
if (-not $name) { Fail 'Falta el nombre de la empresa. Volvé a abrir el instalador.' }

# The profile: the name without accents, in lowercase, with dashes (Café Martínez -> cafe-martinez).
$plain = -join ($name.Normalize([Text.NormalizationForm]::FormD).ToCharArray() |
  Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
$profileName = ($plain.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-')
if (-not $profileName) { Fail 'Usá letras o números en el nombre de la empresa.' }

$Mcp = Address $credentials $profileName 'mcp_url' 'https://mcp.olympus-ai.xyz/mcp'
$folder = Join-Path $env:USERPROFILE "Olympus\$name"

# --- The folder: a copy of template\, its Olympus files replaced on every run. What the person adds
# stays: the other servers in .mcp.json, and .env, written only when it is missing.
# X-Olympus-Profile tells the folders apart: Claude Code keeps one sign-in per server setup, so
# without it a second company's folder would answer with the first one's sign-in.
$mcpFile = Join-Path $folder '.mcp.json'
$current = $null
try {
  if (Test-Path -LiteralPath $mcpFile) { $current = [IO.File]::ReadAllText($mcpFile) | ConvertFrom-Json }
} catch {
  Fail "El archivo .mcp.json de $folder no es un JSON válido: corregilo o borralo, y volvé a abrir el instalador."
}
try {
  $claude = Join-Path $folder '.claude'
  New-Item -ItemType Directory -Force -Path $claude | Out-Null
  Copy-Item (Join-Path $Src '.claude\settings.json') $claude -Force
  # The address as a JSON value, not text pasted in: ConvertFrom-Json and back escape it.
  $mcpJson = Get-Content -Raw (Join-Path $Src '.mcp.json') | ConvertFrom-Json
  $mcpJson.mcpServers.olympus.url = $Mcp
  $mcpJson.mcpServers.olympus.headers | Add-Member -NotePropertyName 'X-Olympus-Profile' -NotePropertyValue $profileName -Force
  if ($current -and $current.mcpServers) {
    $current.mcpServers | Add-Member -NotePropertyName 'olympus' -NotePropertyValue $mcpJson.mcpServers.olympus -Force
    $mcpJson = $current
  }
  [IO.File]::WriteAllText($mcpFile, ($mcpJson | ConvertTo-Json -Depth 20), $Utf8)
  $envFile = Join-Path $folder '.env'
  if (-not (Test-Path -LiteralPath $envFile)) { Copy-Item (Join-Path $Src '.env') $envFile }
  $md = "<!-- olympus-setup start -->`n" + [IO.File]::ReadAllText((Join-Path $Src 'CLAUDE.md')).TrimEnd() + "`n<!-- olympus-setup end -->`n"
  [IO.File]::WriteAllText((Join-Path $folder 'CLAUDE.md'), $md, $Utf8)
} catch {
  Fail "No se pudo preparar la carpeta $folder."
}

if (-not $NoGui) {
  Start-Process explorer.exe $folder
  # The link the Finder's "New Claude Code Session Here" uses on a Mac; not documented, so the app alone is the fallback.
  $app = Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe'
  try { Start-Process ('claude://code/new?folder=' + [Uri]::EscapeDataString($folder) + '&source=services') }
  catch { if (Test-Path $app) { Start-Process $app } }
}

$done = "Listo. Olympus de $name quedó en la carpeta Olympus\$name (dentro de tu usuario).`n`n" +
  "Claude se abre en esa carpeta, en una sesión de Claude Code. Si no, en Claude abrí la pestaña Code y elegí esa carpeta. La primera vez te pregunta si confiás en la carpeta y si aprobás el servidor olympus: decile que sí a las dos. Después escribí /mcp, elegí olympus y Authenticate: entrá con tu email de trabajo y elegí $name.`n`n" +
  "Para otra empresa, volvé a abrir este instalador."
Say $done
