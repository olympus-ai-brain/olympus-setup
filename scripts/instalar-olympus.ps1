# Double-click installer for Windows. "Instalar Olympus (Windows).bat" at the root of the repo runs it.
#
# Same job as "Instalar Olympus (Mac).command" on a Mac: asks for the company name and the key, checks
# the key against the brain, saves it in Windows's Credential Manager under that company's profile
# (%USERPROFILE%\.olympus\credentials keeps the profile and its addresses, and a key still there is
# moved), sets up the folder %USERPROFILE%\Olympus\<Company> pinned to that profile, and opens Claude.
#
# Claude Code runs the hooks and the MCP headers helper with Git Bash on Windows, so the folder gets
# the same bash scripts as on a Mac. This installer checks for Git for Windows and offers to
# install it (and jq, which the usage logs need) with winget.
#
# -NoGui reads two lines from stdin instead of showing dialogs: the company name, then the key.
# Written for Windows PowerShell 5.1. Saved as UTF-8 with BOM so 5.1 reads the accents right.

param([switch]$NoGui)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Src = Join-Path $Root 'template'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Utf8 = New-Object System.Text.UTF8Encoding $false

if (-not $NoGui) {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  [System.Windows.Forms.Application]::EnableVisualStyles()
}

function Say([string]$Text, [string]$Icon = 'Information') {
  # Write-Host: shown even when the caller captures the output ($Api = Address ...).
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

# One window with the two questions. Returns @{Name; Key}, or $null when cancelled.
function Ask {
  $form = New-Object System.Windows.Forms.Form
  $form.Text = 'Instalar Olympus'
  $form.StartPosition = 'CenterScreen'
  $form.FormBorderStyle = 'FixedDialog'
  $form.MaximizeBox = $false
  $form.MinimizeBox = $false
  $form.ClientSize = New-Object System.Drawing.Size(420, 210)
  $form.Font = New-Object System.Drawing.Font('Segoe UI', 10)

  $l1 = New-Object System.Windows.Forms.Label
  $l1.Text = 'Empresa (elegí una guardada o escribí otra)'
  $l1.SetBounds(16, 14, 388, 22)
  $name = New-Object System.Windows.Forms.ComboBox
  $name.DropDownStyle = 'DropDown'
  foreach ($n in $Saved.Keys) { [void]$name.Items.Add($n) }
  if ($name.Items.Count -gt 0) { $name.SelectedIndex = 0 }
  $name.SetBounds(16, 38, 388, 26)

  $l2 = New-Object System.Windows.Forms.Label
  $l2.Text = 'Tu clave de Olympus (empieza con olk_). Si ya la guardaste, dejala vacía.'
  $l2.SetBounds(16, 74, 388, 40)
  $key = New-Object System.Windows.Forms.TextBox
  $key.UseSystemPasswordChar = $true
  $key.SetBounds(16, 118, 388, 26)

  $ok = New-Object System.Windows.Forms.Button
  $ok.Text = 'Seguir'
  $ok.DialogResult = 'OK'
  $ok.SetBounds(220, 164, 88, 30)
  $cancel = New-Object System.Windows.Forms.Button
  $cancel.Text = 'Cancelar'
  $cancel.DialogResult = 'Cancel'
  $cancel.SetBounds(316, 164, 88, 30)

  $form.Controls.AddRange(@($l1, $name, $l2, $key, $ok, $cancel))
  $form.AcceptButton = $ok
  $form.CancelButton = $cancel
  $form.Topmost = $true
  if ($form.ShowDialog() -ne 'OK') { return $null }
  return @{ Name = $name.Text; Key = $key.Text }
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

# The key in Windows's Credential Manager, as the hooks read it (lib.sh): PasswordVault, resource
# olympus, user the profile. Built into Windows PowerShell 5.1, so no compiled code and no
# cmdkey, whose arguments any process list shows.
function Vault {
  [void][Windows.Security.Credentials.PasswordVault, Windows.Security.Credentials, ContentType = WindowsRuntime]
  return New-Object Windows.Security.Credentials.PasswordVault
}

function Vault-Key([string]$ProfileName) {
  try { $c = (Vault).Retrieve('olympus', $ProfileName); $c.RetrievePassword(); return $c.Password } catch { return '' }
}

# When the new key does not read back, the old one is put back, so a failed install loses nothing.
function Vault-Put([string]$ProfileName, [string]$Key) {
  $v = Vault
  try { $v.Remove($v.Retrieve('olympus', $ProfileName)) } catch { }
  try { $v.Add((New-Object Windows.Security.Credentials.PasswordCredential('olympus', $ProfileName, $Key))) } catch { }
  return ((Vault-Key $ProfileName) -ceq $Key)
}

function Vault-Save([string]$ProfileName, [string]$Key) {
  $old = Vault-Key $ProfileName
  if (Vault-Put $ProfileName $Key) { return }
  if ($old) { [void](Vault-Put $ProfileName $old) }
  throw 'The key did not read back from Credential Manager.'
}

# The profile's key: Credential Manager's, else the api_key a former install left in the file.
function Get-Key([string]$File, [string]$ProfileName) {
  $k = Vault-Key $ProfileName
  if ($k) { return $k }
  return (Saved-Setting $File $ProfileName 'api_key')
}

# Each profile with a key, by the name of the Olympus folder pinned to it (or the profile itself).
function Saved-Companies([string]$File) {
  $byName = [ordered]@{}
  if (-not (Test-Path $File)) { return $byName }
  $folders = @{}
  foreach ($d in (Get-ChildItem -Directory (Join-Path $env:USERPROFILE 'Olympus') -ErrorAction SilentlyContinue)) {
    try { $p = (Get-Content -Raw (Join-Path $d.FullName '.claude\settings.local.json') | ConvertFrom-Json).env.OLYMPUS_PROFILE } catch { $p = $null }
    if ($p) { $folders[$p] = $d.Name }
  }
  foreach ($line in [IO.File]::ReadAllLines($File)) {
    $t = $line -replace '\s', ''
    if ($t -cnotmatch '^\[(.+)\]$') { continue }
    $section = $Matches[1]
    if (-not (Get-Key $File $section)) { continue }
    $n = if ($folders[$section]) { $folders[$section] } else { $section }
    if (-not $byName.Contains($n)) { $byName[$n] = $section }
  }
  return $byName
}

# A setting of the profile (api_key, api_url, mcp_url), or ''. Case counts, as in the hooks.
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

# Where the key goes (backlog M5-03), the hooks' rule (lib.sh): the address saved in the profile
# beside its key, which must be https or http to this machine, else Olympus's. Never from the
# environment. A saved one that breaks the rule stops the installer.
function Address([string]$File, [string]$ProfileName, [string]$Name, [string]$Default) {
  $url = Saved-Setting $File $ProfileName $Name
  if (-not $url) { return $Default }
  if ($url -cnotmatch '@' -and $url -cmatch '^(https://.+|http://(127\.0\.0\.1|localhost)([:/].*)?)$') { return $url.TrimEnd('/') }
  Fail "La dirección $Name de tu perfil ($url) no es https: corregila en $File o borrala."
}

# The key to Credential Manager, then the credentials file rewritten: the profile's header kept
# (appended when new) with no api_key, every other line kept. LF line endings and no BOM, so the
# bash hooks read it.
function Save-Key([string]$File, [string]$ProfileName, [string]$Key) {
  Vault-Save $ProfileName $Key
  $dir = Split-Path -Parent $File
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
  $out = New-Object System.Collections.Generic.List[string]
  $section = ''
  $written = $false
  if (Test-Path $File) {
    foreach ($line in [IO.File]::ReadAllLines($File)) {
      $t = $line -replace '\s', ''
      if ($t -cmatch '^\[(.+)\]$') {
        $section = $Matches[1]
        $out.Add($line)
        if ($section -ceq $ProfileName) { $written = $true }
        continue
      }
      if ($t -clike 'api_key=*' -and $section -ceq $ProfileName) { continue }
      $out.Add($line)
    }
  }
  if (-not $written) {
    if ($out.Count -gt 0) { $out.Add('') }
    $out.Add("[$ProfileName]")
  }
  [IO.File]::WriteAllText($File, (($out -join "`n") + "`n"), $Utf8)
}

# --- Files from a downloaded zip carry the "came from the internet" mark; clear it on ours.
Get-ChildItem -Path $Root -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue

# --- Git for Windows: Claude Code runs the hooks and the headers helper with its bash.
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

# --- jq: only the usage logs need it, so a failure here does not stop the install.
$jqMissing = -not (Get-Command jq.exe -ErrorAction SilentlyContinue)
if ($jqMissing) { if (Winget-Install 'jqlang.jq') { $jqMissing = $false } }

# --- The two answers.
$credentials = if ($env:OLYMPUS_SHARED_CREDENTIALS_FILE) { $env:OLYMPUS_SHARED_CREDENTIALS_FILE } else { Join-Path $env:USERPROFILE '.olympus\credentials' }
$Saved = Saved-Companies $credentials
if ($NoGui) {
  $answers = @{ Name = [Console]::In.ReadLine(); Key = [Console]::In.ReadLine() }
} else {
  $answers = Ask
  if (-not $answers) { exit 0 }
}
$name = ("" + $answers.Name).Trim() -replace '[\\/:*?"<>|]', ''
$key = ("" + $answers.Key) -replace '\s', ''
$answers = $null
if (-not $name) { Fail 'Falta el nombre de la empresa. Volvé a abrir el instalador.' }

# The profile: the name without accents, in lowercase, with dashes (Café Martínez -> cafe-martinez).
$plain = -join ($name.Normalize([Text.NormalizationForm]::FormD).ToCharArray() |
  Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })
$profileName = if ($Saved.Contains($name)) { $Saved[$name] } else { ($plain.ToLowerInvariant() -replace '[^a-z0-9]+', '-').Trim('-') }
if (-not $profileName) { Fail 'Usá letras o números en el nombre de la empresa.' }

# An empty key uses the one already saved for this company.
if (-not $key) { $key = Get-Key $credentials $profileName }
if (-not $key) { Fail 'Falta la clave. Volvé a abrir el instalador.' }

$Api = Address $credentials $profileName 'api_url' 'https://api.olympus-ai.xyz'
$Mcp = Address $credentials $profileName 'mcp_url' 'https://mcp.olympus-ai.xyz/mcp'

# --- Check the key before saving it.
try {
  $null = Invoke-WebRequest -Uri "$Api/v1/me" -Headers @{ Authorization = "Bearer $key" } -UseBasicParsing -TimeoutSec 10 -MaximumRedirection 0
} catch {
  $status = 0
  if ($_.Exception.Response) { $status = [int]$_.Exception.Response.StatusCode }
  if ($status -eq 401 -or $status -eq 403) {
    Fail 'La clave no es válida o fue revocada. Revisá que la copiaste entera o pedile una nueva al admin de Olympus de tu empresa.'
  }
  Fail 'No se pudo llegar a Olympus (sin internet, o el servidor no respondió). Probá de nuevo en un rato.'
}

# --- The key, in Credential Manager, where the bash scripts read it; the profile in the same file
# they read (Git Bash's ~ is %USERPROFILE%).
try { Save-Key $credentials $profileName $key } catch { Fail 'No se pudo guardar la clave en el Administrador de credenciales de Windows. Volvé a abrir el instalador; si sigue, pedile ayuda a quien te pasó Olympus.' }
$key = $null

# --- The folder: a copy of template\ pinned to the profile. It is the installer's own folder,
# so its Olympus files are replaced on every run; settings.local.json keeps what else it had.
$folder = Join-Path $env:USERPROFILE "Olympus\$name"
try {
  $claude = Join-Path $folder '.claude'
  $hooks = Join-Path $claude 'hooks\olympus'
  if (Test-Path $hooks) { Remove-Item -Recurse -Force $hooks }
  New-Item -ItemType Directory -Force -Path $hooks | Out-Null
  Copy-Item (Join-Path $Src '.claude\hooks\olympus\*') $hooks -Force
  Copy-Item (Join-Path $Src '.claude\settings.json') $claude -Force
  # The address as a JSON value, not text pasted in: ConvertFrom-Json and back escape it.
  $mcpJson = Get-Content -Raw (Join-Path $Src '.mcp.json') | ConvertFrom-Json
  $mcpJson.mcpServers.olympus.url = $Mcp
  [IO.File]::WriteAllText((Join-Path $folder '.mcp.json'), ($mcpJson | ConvertTo-Json -Depth 5), $Utf8)
  $md = "<!-- olympus-setup start -->`n" + [IO.File]::ReadAllText((Join-Path $Src 'CLAUDE.md')).TrimEnd() + "`n<!-- olympus-setup end -->`n"
  [IO.File]::WriteAllText((Join-Path $folder 'CLAUDE.md'), $md, $Utf8)

  $localFile = Join-Path $claude 'settings.local.json'
  $local = $null
  if (Test-Path $localFile) { try { $local = Get-Content -Raw $localFile | ConvertFrom-Json } catch { $local = $null } }
  if (-not $local) { $local = New-Object PSObject }
  if (-not $local.PSObject.Properties['env']) { $local | Add-Member -NotePropertyName env -NotePropertyValue (New-Object PSObject) }
  $local.env | Add-Member -NotePropertyName OLYMPUS_PROFILE -NotePropertyValue $profileName -Force
  [IO.File]::WriteAllText($localFile, ($local | ConvertTo-Json -Depth 20) + "`n", $Utf8)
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
  "Claude se abre en esa carpeta, en una sesión de Claude Code. Si no, en Claude abrí la pestaña Code y elegí esa carpeta. La primera vez te pregunta si confiás en la carpeta y si aprobás el servidor olympus: decile que sí a las dos.`n`n" +
  "Para otra empresa, volvé a abrir este instalador."
if ($jqMissing) {
  $done += "`n`nNota: no se pudo instalar jq, así que Olympus funciona pero no registra el uso. Avisale a quien te pasó Olympus."
}
Say $done
