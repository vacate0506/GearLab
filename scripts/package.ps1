<#
.SYNOPSIS
    One-click release packaging script for GearLab (Windows + Android).
.DESCRIPTION
    Runs static analysis, unit/widget tests, builds Windows and/or Android
    release artifacts, and packages them into the top-level dist/ directory
    along with SHA256SUMS.txt.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -Only windows
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -Only android -NoTest
#>
[CmdletBinding()]
param(
    [ValidateSet('all', 'windows', 'android')]
    [string]$Only = 'all',
    [switch]$NoAnalyze,
    [switch]$NoTest,
    [string]$Out = ''
)

$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$FlutterDir = Join-Path $RepoRoot 'flutter_app'
$PubspecPath = Join-Path $FlutterDir 'pubspec.yaml'
$DistDir = if ([string]::IsNullOrWhiteSpace($Out)) {
    Join-Path $RepoRoot 'dist'
} else {
    $Out
}

function Invoke-Checked {
    param(
        [string]$Label,
        [scriptblock]$Action
    )
    Write-Host "`n==> $Label" -ForegroundColor Cyan
    & $Action
    if ($LASTEXITCODE -ne 0) {
        throw "$Label failed with exit code $LASTEXITCODE"
    }
}

# 1. Read version from pubspec.yaml
if (-not (Test-Path $PubspecPath)) {
    throw "Cannot find pubspec.yaml at $PubspecPath"
}
$VersionLine = Select-String -Path $PubspecPath -Pattern '^\s*version:\s*([^\s#]+)' | Select-Object -First 1
if (-not $VersionLine) {
    throw "Failed to parse version from $PubspecPath"
}
$RawVersion = $VersionLine.Matches[0].Groups[1].Value.Trim()
$Version = ($RawVersion -split '\+')[0]

Write-Host "GearLab Release Packager" -ForegroundColor Green
Write-Host "  Version : $Version ($RawVersion)"
Write-Host "  Targets : $Only"
Write-Host "  Output  : $DistDir"

# 2. Prepare dist/ folder (replace only generated package files so any
#    user-extracted test folders inside dist/ are not disturbed).
New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
Get-ChildItem -Path $DistDir -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like 'GearLab-Windows-*.zip' -or $_.Name -like 'GearLab-Android-*.apk' -or $_.Name -eq 'SHA256SUMS.txt' } |
    Remove-Item -Force -ErrorAction SilentlyContinue

$Artifacts = New-Object System.Collections.Generic.List[string]

Push-Location $FlutterDir
try {
    Invoke-Checked 'flutter pub get' { flutter pub get }

    if (-not $NoAnalyze) {
        Invoke-Checked 'flutter analyze' { flutter analyze }
    }

    if (-not $NoTest) {
        Invoke-Checked 'flutter test' { flutter test }
    }

    # 3. Build & package Windows
    if ($Only -eq 'all' -or $Only -eq 'windows') {
        Invoke-Checked 'flutter build windows --release' { flutter build windows --release }

        $WinReleaseDir = Join-Path $FlutterDir 'build\windows\x64\runner\Release'
        $WinExe = Join-Path $WinReleaseDir 'gearlab.exe'
        if (-not (Test-Path $WinExe)) {
            throw "Windows release binary not found: $WinExe"
        }

        $ZipName = "GearLab-Windows-$Version.zip"
        $ZipPath = Join-Path $DistDir $ZipName
        Write-Host "`n==> Packing $ZipName" -ForegroundColor Cyan

        # Pack release files directly at archive root (no redundant outer folder).
        $Items = Get-ChildItem -Path $WinReleaseDir -Force | ForEach-Object { $_.FullName }
        Compress-Archive -Path $Items -DestinationPath $ZipPath -CompressionLevel Optimal -Force
        $Artifacts.Add($ZipPath)
    }

    # 4. Build & package Android
    if ($Only -eq 'all' -or $Only -eq 'android') {
        Invoke-Checked 'flutter build apk --release' { flutter build apk --release }

        $ApkSource = Join-Path $FlutterDir 'build\app\outputs\flutter-apk\app-release.apk'
        if (-not (Test-Path $ApkSource)) {
            throw "Android release APK not found: $ApkSource"
        }

        $ApkName = "GearLab-Android-$Version.apk"
        $ApkPath = Join-Path $DistDir $ApkName
        Write-Host "`n==> Copying $ApkName" -ForegroundColor Cyan
        Copy-Item -Path $ApkSource -Destination $ApkPath -Force
        $Artifacts.Add($ApkPath)
    }
} finally {
    Pop-Location
}

# 5. Generate SHA256SUMS.txt
$ChecksumPath = Join-Path $DistDir 'SHA256SUMS.txt'
$ChecksumLines = foreach ($File in $Artifacts) {
    $Hash = (Get-FileHash -Path $File -Algorithm SHA256).Hash.ToLowerInvariant()
    "$Hash  $(Split-Path -Leaf $File)"
}
Set-Content -Path $ChecksumPath -Value $ChecksumLines -Encoding UTF8

# 6. Print summary
Write-Host "`nPackaging complete:" -ForegroundColor Green
Get-ChildItem -Path $DistDir -File | ForEach-Object {
    $SizeMB = [Math]::Round($_.Length / 1MB, 2)
    Write-Host ("  - {0,-34} {1,7:N2} MB" -f $_.Name, $SizeMB)
}
