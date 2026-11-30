<#
.SYNOPSIS
    One-time setup: creates the Whisker Isles Android signing key and (optionally)
    uploads it to GitHub as the three secrets the build workflow needs.

.DESCRIPTION
    Every APK must be signed with the SAME key, or Android refuses to install an
    update over the old version (and uninstalling wipes the kittens' save data).
    Run this ONCE. It never overwrites an existing keystore.

    Creates (outside the repo, never commit these):
        <OutDir>\whisker-isles.keystore        the signing key
        <OutDir>\whisker-isles.keystore.b64    base64 copy for the GitHub secret
        <OutDir>\KEEP-SAFE.txt                 alias + password (back this folder up!)

    Then sets these GitHub repository secrets (if you agree and gh is logged in):
        ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_ALIAS, ANDROID_KEYSTORE_PASSWORD

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\android\create_keystore.ps1
#>
param(
    [string]$OutDir = (Join-Path $env:USERPROFILE "Documents\WhiskerIsles-Signing"),
    [string]$Alias  = "whiskerisles",
    [string]$Repo   = "dacronje-quant/3d-kitten-game"
)

$ErrorActionPreference = "Stop"

function Find-Tool([string]$exe, [string[]]$globs) {
    $cmd = Get-Command $exe -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    foreach ($g in $globs) {
        $hit = Get-ChildItem $g -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    return $null
}

function Find-Keytool {
    $globs = @()
    if ($env:JAVA_HOME) { $globs += (Join-Path $env:JAVA_HOME "bin\keytool.exe") }
    $globs += "C:\Program Files\Eclipse Adoptium\*\bin\keytool.exe",
              "C:\Program Files\Microsoft\jdk-*\bin\keytool.exe",
              "C:\Program Files\Java\*\bin\keytool.exe",
              "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe"
    return Find-Tool "keytool.exe" $globs
}

# --- 1. Never overwrite an existing key ------------------------------------
$keystore = Join-Path $OutDir "whisker-isles.keystore"
$b64File  = Join-Path $OutDir "whisker-isles.keystore.b64"
$safeFile = Join-Path $OutDir "KEEP-SAFE.txt"

if (Test-Path $keystore) {
    Write-Host "A keystore already exists at $keystore" -ForegroundColor Yellow
    Write-Host "Not touching it. Delete it yourself only if you really want a NEW key"
    Write-Host "(the tablet would then need the old app uninstalled first)."
    exit 1
}

# --- 2. Find (or install) keytool, which ships with any Java JDK -----------
$keytool = Find-Keytool
if (-not $keytool) {
    Write-Host "keytool (part of a Java JDK) was not found." -ForegroundColor Yellow
    $answer = Read-Host "Install Eclipse Temurin JDK 17 with winget now? (y/n)"
    if ($answer -notmatch '^[yY]') { Write-Host "Install a JDK 17, then run this again."; exit 1 }
    winget install --id EclipseAdoptium.Temurin.17.JDK -e --accept-package-agreements --accept-source-agreements
    $keytool = Find-Keytool
    if (-not $keytool) { Write-Host "JDK installed but keytool still not found. Open a new terminal and run this again."; exit 1 }
}
Write-Host "Using keytool: $keytool"

# --- 3. Create the key -------------------------------------------------------
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# Random 32-char letters+digits password (no symbols, so nothing needs escaping).
$chars = [char[]]"ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789"
$rng   = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 32
$rng.GetBytes($bytes)
$password = -join ($bytes | ForEach-Object { $chars[$_ % $chars.Length] })

& $keytool -genkeypair -noprompt `
    -keystore $keystore -storetype PKCS12 `
    -alias $Alias -keyalg RSA -keysize 2048 -validity 10000 `
    -storepass $password -keypass $password `
    -dname "CN=Whisker Isles, O=dacronje-quant"
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $keystore)) { throw "keytool failed (exit $LASTEXITCODE)" }

$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($keystore))
[IO.File]::WriteAllText($b64File, $b64)

$fingerprint = (& $keytool -list -v -keystore $keystore -storepass $password -alias $Alias |
    Select-String "SHA256:" | Select-Object -First 1).Line.Trim()

@"
Whisker Isles - Android signing key
===================================
Created:   $(Get-Date -Format "yyyy-MM-dd HH:mm")
Keystore:  $keystore
Alias:     $Alias
Password:  $password   (store password = key password)
$fingerprint

BACK UP THIS WHOLE FOLDER (e.g. a USB stick or password manager).
If the key is lost, future builds cannot update the installed game;
you would have to uninstall it (losing save data) and start a new key.
Never commit these files to git.

GitHub secrets for ${Repo}:
  ANDROID_KEYSTORE_BASE64   = contents of whisker-isles.keystore.b64
  ANDROID_KEYSTORE_ALIAS    = $Alias
  ANDROID_KEYSTORE_PASSWORD = (the password above)
"@ | Set-Content -Path $safeFile -Encoding ASCII

Write-Host ""
Write-Host "Key created in $OutDir" -ForegroundColor Green
Write-Host "  $fingerprint"
Write-Host "  Alias + password are in KEEP-SAFE.txt. Back that folder up!"

# --- 4. Upload the secrets with the GitHub CLI (optional) --------------------
$gh = Find-Tool "gh.exe" @("C:\Program Files\GitHub CLI\gh.exe")
$uploaded = $false
if ($gh) {
    & $gh auth status *> $null
    if ($LASTEXITCODE -eq 0) {
        $answer = Read-Host "Upload the 3 secrets to GitHub repo $Repo now? (y/n)"
        if ($answer -match '^[yY]') {
            & $gh secret set ANDROID_KEYSTORE_BASE64   --repo $Repo --body $b64
            & $gh secret set ANDROID_KEYSTORE_ALIAS    --repo $Repo --body $Alias
            & $gh secret set ANDROID_KEYSTORE_PASSWORD --repo $Repo --body $password
            & $gh secret list --repo $Repo
            $uploaded = $true
        }
    } else {
        Write-Host "GitHub CLI found but not logged in (run: gh auth login)."
    }
}

if (-not $uploaded) {
    Write-Host ""
    Write-Host "Add the secrets by hand:" -ForegroundColor Yellow
    Write-Host "  https://github.com/$Repo/settings/secrets/actions  ->  New repository secret"
    Write-Host "  ANDROID_KEYSTORE_BASE64   = paste the whole of $b64File"
    Write-Host "  ANDROID_KEYSTORE_ALIAS    = $Alias"
    Write-Host "  ANDROID_KEYSTORE_PASSWORD = the password in $safeFile"
}
