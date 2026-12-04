# Builds the Windows installer people download: dist\Instalar Olympus (Windows).exe, signed with the
# company's code-signing certificate, so Windows names the publisher instead of "Unknown publisher".
# A .bat cannot carry a signature, so the .exe is an IExpress package (built into Windows) that
# unpacks the installer (scripts\instalar-olympus.ps1, itself signed, and template\) and runs it.
#
# Needs Windows with signtool.exe (Windows SDK) and one name, the certificate's thumbprint; the
# certificate and its key stay in the Windows certificate store or on its hardware token:
#   OLYMPUS_SIGN_CERT_SHA1   e.g. 0123456789ABCDEF0123456789ABCDEF01234567
# It builds only what is committed, and refuses to run without the certificate.
#
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\build-windows.ps1

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root
$Timestamp = 'http://timestamp.digicert.com'

function Die([string]$Text) { [Console]::Error.WriteLine("build-windows: $Text"); exit 1 }

$thumb = ("" + $env:OLYMPUS_SIGN_CERT_SHA1) -replace '\s', ''
if (-not $thumb) { Die 'set OLYMPUS_SIGN_CERT_SHA1 (README, "Build and sign the installers").' }
$cert = Get-ChildItem Cert:\CurrentUser\My, Cert:\LocalMachine\My |
  Where-Object { $_.Thumbprint -eq $thumb -and $_.HasPrivateKey -and ($_.EnhancedKeyUsageList.ObjectId -contains '1.3.6.1.5.5.7.3.3') } |
  Select-Object -First 1
if (-not $cert) { Die "no code-signing certificate $thumb with its private key in the certificate store." }
$signtool = Get-Command signtool.exe -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source
if (-not $signtool) {
  $signtool = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\signtool.exe" -ErrorAction SilentlyContinue |
    Sort-Object FullName | Select-Object -Last 1 -ExpandProperty FullName
}
if (-not $signtool) { Die 'signtool.exe not found: install the Windows SDK.' }
if (& git status --porcelain) { Die 'commit or stash first: the signed installer is built from what is committed.' }

$out = Join-Path $Root 'dist'
$stage = Join-Path $out 'windows'
$payload = Join-Path $stage 'payload'
$exe = Join-Path $out 'Instalar Olympus (Windows).exe'
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory -Force -Path (Join-Path $payload 'scripts') | Out-Null

# Only what is committed: git archive leaves out ignored files (settings.local.json, *.env).
$tar = Join-Path $stage 'committed.tar'
& git archive --format=tar -o $tar HEAD scripts/instalar-olympus.ps1 template
if ($LASTEXITCODE -ne 0) { Die 'git archive failed.' }
& tar.exe -xf $tar -C $payload
if ($LASTEXITCODE -ne 0) { Die 'could not unpack the committed files.' }
Remove-Item $tar
# Signed too, so it runs where Group Policy sets AllSigned, which overrides -ExecutionPolicy Bypass.
$sig = Set-AuthenticodeSignature -FilePath (Join-Path $payload 'scripts\instalar-olympus.ps1') -Certificate $cert -HashAlgorithm SHA256 -TimestampServer $Timestamp
if ($sig.Status -ne 'Valid') { Die "signing instalar-olympus.ps1 ended $($sig.Status)." }

# IExpress keeps no folders, so the tree goes as one zip; run.cmd unpacks it into a folder of its
# own and runs the installer as the .bat does.
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($payload, (Join-Path $stage 'olympus.zip'))
$run = @'
@echo off
set "d=%TEMP%\olympus-%RANDOM%%RANDOM%"
set "z=%~dp0olympus.zip"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Expand-Archive -LiteralPath $env:z -DestinationPath $env:d"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%d%\scripts\instalar-olympus.ps1"
set c=%errorlevel%
rmdir /s /q "%d%"
if not "%c%"=="0" pause
exit /b %c%
'@
[IO.File]::WriteAllText((Join-Path $stage 'run.cmd'), ($run -replace "`r?`n", "`r`n"))

$sed = @"
[Version]
Class=IEXPRESS
SEDVersion=3
[Options]
PackagePurpose=InstallApp
ShowInstallProgramWindow=0
HideExtractAnimation=1
UseLongFileName=1
InsideCompressed=0
CAB_FixedSize=0
CAB_ResvCodeSigning=0
RebootMode=N
InstallPrompt=
DisplayLicense=
FinishMessage=
TargetName=$exe
FriendlyName=Instalar Olympus
AppLaunched=cmd.exe /d /c run.cmd
PostInstallCmd=<None>
AdminQuietInstCmd=
UserQuietInstCmd=
SourceFiles=SourceFiles
[SourceFiles]
SourceFiles0=$stage\
[SourceFiles0]
run.cmd=
olympus.zip=
"@
$sedFile = Join-Path $stage 'olympus.sed'
[IO.File]::WriteAllText($sedFile, $sed)
& "$env:SystemRoot\System32\iexpress.exe" /N /Q $sedFile | Out-Null
for ($i = 0; $i -lt 60 -and -not (Test-Path $exe); $i++) { Start-Sleep -Seconds 1 }
if (-not (Test-Path $exe)) { Die 'IExpress did not build the .exe.' }

& $signtool sign /sha1 $thumb /fd sha256 /tr $Timestamp /td sha256 /d 'Instalar Olympus' $exe
if ($LASTEXITCODE -ne 0) { Die 'signtool could not sign the .exe.' }
& $signtool verify /pa /v $exe | Out-Null
if ($LASTEXITCODE -ne 0) { Die 'the signed .exe does not verify.' }

Remove-Item -Recurse -Force $stage
Write-Host "build-windows: $exe"
