# Builds (and optionally installs) the サファイア・テーブル Android APK.
#
# The app is authored in ../web (index.html + data.js + leaflet/). This script copies
# that folder into app/src/main/assets, then builds with Gradle.
#
#   ./build-apk.ps1            # sync web + build apk
#   ./build-apk.ps1 -Install   # also install + launch on the Pixel 11
param([switch]$Install)

$ErrorActionPreference = "Stop"
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"

$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.8-hotspot"
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"

Write-Host "==> Syncing web/ -> assets/..."
$assets = Join-Path $PSScriptRoot "app\src\main\assets"
if (Test-Path $assets) { Remove-Item -Recurse -Force $assets }
Copy-Item -Recurse (Join-Path $PSScriptRoot "..\web") $assets

Write-Host "==> Building APK..."
Push-Location $PSScriptRoot
.\gradlew assembleDebug
Pop-Location

$apk = Join-Path $PSScriptRoot "app\build\outputs\apk\debug\app-debug.apk"
Write-Host "==> APK: $apk"

if ($Install) {
    # adb writes harmless warnings to stderr (e.g. "intent delivered to running instance")
    $ErrorActionPreference = "Continue"
    $serial = (& $adb devices | Select-String "adb-66050DLKY003KZ" | ForEach-Object { ($_ -split "\s+")[0] }) | Select-Object -First 1
    if (-not $serial) { throw "Pixel 11 not connected over adb (adb devices)" }
    Write-Host "==> Installing on $serial..."
    & $adb -s $serial install -r $apk
    & $adb -s $serial shell am start -n "com.akismogh.sapphiretables/.MainActivity"
}
