<#
.SYNOPSIS
    Release build and packaging script for GearLab (Windows + Android).
.DESCRIPTION
    Performs pre-flight validation (toolchain, semantic version, version sync,
    git state, Android signing), runs flutter pub get / analyze / test, builds
    Windows and/or Android release artifacts with APP_VERSION injected, stages
    clean release packages in dist/, and writes a GNU-compatible SHA256SUMS.txt
    (UTF-8 without BOM, LF line endings).
.PARAMETER Only
    Target platform(s) to build: 'all' (default), 'windows', or 'android'.
.PARAMETER NoAnalyze
    Skip `flutter analyze`.
.PARAMETER NoTest
    Skip `flutter test`.
.PARAMETER Clean
    Run `flutter clean` before fetching dependencies and building.
.PARAMETER RequireCleanGit
    Fail pre-flight if the Git working tree contains uncommitted changes.
.PARAMETER RequireReleaseSigning
    Fail pre-flight when building Android if release keystore signing is not
    configured via `flutter_app/android/key.properties` or `GEARLAB_KEYSTORE_*`.
.PARAMETER CheckOnly
    Run pre-flight checks only and exit without executing Flutter builds.
.PARAMETER Out
    Custom output directory for packaged artifacts (defaults to `<repo>/dist`).
.PARAMETER AndroidAbi
    Android ABI packaging mode: 'arm64' (default, compact 64-bit APK for modern
    devices), 'universal' (arm64 + armv7, excludes x86_64 emulator libs), or
    'split' (separate arm64-v8a and armeabi-v7a APKs).
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -Only windows
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -Only android -RequireReleaseSigning -RequireCleanGit
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -CheckOnly
#>
[CmdletBinding()]
param(
    [ValidateSet('all', 'windows', 'android')]
    [string]$Only = 'all',
    [switch]$NoAnalyze,
    [switch]$NoTest,
    [switch]$Clean,
    [switch]$RequireCleanGit,
    [switch]$RequireReleaseSigning,
    [switch]$CheckOnly,
    [string]$Out = '',
    [ValidateSet('arm64', 'universal', 'split')]
    [string]$AndroidAbi = 'arm64'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$TotalTimer = [System.Diagnostics.Stopwatch]::StartNew()
$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Step {
    param([Parameter(Mandatory = $true)][string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Write-Detail {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][string]$Value
    )
    Write-Host ("  {0,-12}: {1}" -f $Label, $Value)
}

function Invoke-CheckedCommand {
    param(
        [Parameter(Mandatory = $true)][string]$Label,
        [Parameter(Mandatory = $true)][scriptblock]$Action
    )
    Write-Step $Label
    $stepTimer = [System.Diagnostics.Stopwatch]::StartNew()
    $global:LASTEXITCODE = 0
    & $Action
    $code = $LASTEXITCODE
    $stepTimer.Stop()
    if ($code -ne 0) {
        throw "'$Label' failed with exit code $code (after $([Math]::Round($stepTimer.Elapsed.TotalSeconds, 1))s)."
    }
    Write-Host ("    Done in {0:N1}s" -f $stepTimer.Elapsed.TotalSeconds) -ForegroundColor DarkGray
}

function Resolve-OutputDirectory {
    param(
        [Parameter(Mandatory = $true)][string]$RepoRoot,
        [string]$CustomOut
    )
    if ([string]::IsNullOrWhiteSpace($CustomOut)) {
        return (Join-Path $RepoRoot 'dist')
    }
    if ([System.IO.Path]::IsPathRooted($CustomOut)) {
        return [System.IO.Path]::GetFullPath($CustomOut)
    }
    return [System.IO.Path]::GetFullPath((Join-Path (Get-Location).Path $CustomOut))
}

function Get-PubspecVersion {
    param([Parameter(Mandatory = $true)][string]$PubspecPath)

    if (-not (Test-Path -LiteralPath $PubspecPath -PathType Leaf)) {
        throw "Cannot find pubspec.yaml at '$PubspecPath'."
    }
    $versionLine = Select-String -LiteralPath $PubspecPath -Pattern '^\s*version:\s*([^\s#]+)' |
        Select-Object -First 1
    if (-not $versionLine) {
        throw "Failed to parse version field from '$PubspecPath'."
    }
    $raw = $versionLine.Matches[0].Groups[1].Value.Trim()
    if ($raw -notmatch '^(\d+\.\d+\.\d+)\+(\d+)$') {
        throw "Invalid pubspec.yaml version '$raw'. Expected '<major>.<minor>.<patch>+<buildNumber>' (e.g. 1.1.3+3)."
    }
    return [PSCustomObject]@{
        Raw         = $raw
        Version     = $Matches[1]
        BuildNumber = [int]$Matches[2]
    }
}

function Get-GitInfo {
    param([Parameter(Mandatory = $true)][string]$RepoRoot)

    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if (-not $gitCmd) {
        return [PSCustomObject]@{
            Available = $false
            Commit    = 'unknown'
            Branch    = 'unknown'
            Dirty     = $false
        }
    }
    $commit = (& git -C $RepoRoot rev-parse --short HEAD 2>$null)
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($commit)) {
        return [PSCustomObject]@{
            Available = $false
            Commit    = 'unknown'
            Branch    = 'unknown'
            Dirty     = $false
        }
    }
    $branch = (& git -C $RepoRoot rev-parse --abbrev-ref HEAD 2>$null)
    $status = @(& git -C $RepoRoot status --porcelain 2>$null)
    return [PSCustomObject]@{
        Available = $true
        Commit    = $commit.Trim()
        Branch    = if ($branch) { $branch.Trim() } else { 'detached' }
        Dirty     = ($status.Count -gt 0)
    }
}

function Test-AndroidSigning {
    param([Parameter(Mandatory = $true)][string]$FlutterDir)

    $androidDir = Join-Path $FlutterDir 'android'
    $keyPropsPath = Join-Path $androidDir 'key.properties'
    $props = @{}

    if (Test-Path -LiteralPath $keyPropsPath -PathType Leaf) {
        foreach ($line in [System.IO.File]::ReadAllLines($keyPropsPath)) {
            $trimmed = $line.Trim()
            if ([string]::IsNullOrEmpty($trimmed) -or $trimmed.StartsWith('#')) {
                continue
            }
            $sep = $trimmed.IndexOf('=')
            if ($sep -gt 0) {
                $k = $trimmed.Substring(0, $sep).Trim()
                $v = $trimmed.Substring($sep + 1).Trim()
                $props[$k] = $v
            }
        }
    }

    function Get-SigningValue([string]$propKey, [string]$envKey) {
        if ($props.ContainsKey($propKey) -and -not [string]::IsNullOrWhiteSpace($props[$propKey])) {
            return $props[$propKey]
        }
        $envVal = [System.Environment]::GetEnvironmentVariable($envKey)
        if (-not [string]::IsNullOrWhiteSpace($envVal)) {
            return $envVal.Trim()
        }
        return $null
    }

    $storeFile = Get-SigningValue 'storeFile' 'GEARLAB_KEYSTORE_PATH'
    $storePassword = Get-SigningValue 'storePassword' 'GEARLAB_KEYSTORE_PASSWORD'
    $keyAlias = Get-SigningValue 'keyAlias' 'GEARLAB_KEY_ALIAS'
    $keyPassword = Get-SigningValue 'keyPassword' 'GEARLAB_KEY_PASSWORD'

    $anyConfigured = (-not [string]::IsNullOrWhiteSpace($storeFile)) -or
        (-not [string]::IsNullOrWhiteSpace($storePassword)) -or
        (-not [string]::IsNullOrWhiteSpace($keyAlias)) -or
        (-not [string]::IsNullOrWhiteSpace($keyPassword))

    if (-not $anyConfigured) {
        return [PSCustomObject]@{
            Configured = $false
            Source     = 'debug fallback'
            Error      = $null
        }
    }

    if ($storePassword -eq 'CHANGE_ME' -or $keyPassword -eq 'CHANGE_ME') {
        return [PSCustomObject]@{
            Configured = $false
            Source     = 'invalid'
            Error      = "Android signing contains placeholder 'CHANGE_ME' values in android/key.properties."
        }
    }

    if ([string]::IsNullOrWhiteSpace($storeFile) -or
        [string]::IsNullOrWhiteSpace($storePassword) -or
        [string]::IsNullOrWhiteSpace($keyAlias) -or
        [string]::IsNullOrWhiteSpace($keyPassword)) {
        return [PSCustomObject]@{
            Configured = $false
            Source     = 'incomplete'
            Error      = 'Incomplete Android signing configuration: storeFile, storePassword, keyAlias, and keyPassword are all required.'
        }
    }

    $resolvedKeystore = if ([System.IO.Path]::IsPathRooted($storeFile)) {
        $storeFile
    } else {
        Join-Path $androidDir $storeFile
    }
    if (-not (Test-Path -LiteralPath $resolvedKeystore -PathType Leaf)) {
        return [PSCustomObject]@{
            Configured = $false
            Source     = 'missing keystore'
            Error      = "Android keystore file not found at '$resolvedKeystore'."
        }
    }

    $source = if (Test-Path -LiteralPath $keyPropsPath -PathType Leaf) {
        'android/key.properties'
    } else {
        'GEARLAB_KEYSTORE_* env'
    }
    return [PSCustomObject]@{
        Configured = $true
        Source     = $source
        Error      = $null
    }
}

function New-CleanWindowsZip {
    param(
        [Parameter(Mandatory = $true)][string]$ReleaseDir,
        [Parameter(Mandatory = $true)][string]$ZipPath
    )

    $requiredFiles = @('gearlab.exe', 'flutter_windows.dll')
    foreach ($req in $requiredFiles) {
        $reqPath = Join-Path $ReleaseDir $req
        if (-not (Test-Path -LiteralPath $reqPath -PathType Leaf)) {
            throw "Windows release deliverable missing: '$reqPath'."
        }
    }
    $assetsDir = Join-Path $ReleaseDir 'data\flutter_assets'
    if (-not (Test-Path -LiteralPath $assetsDir -PathType Container)) {
        throw "Windows release assets directory missing: '$assetsDir'."
    }

    $excludedDirs = @('userdata', 'exports')
    $excludedExts = @('.pdb', '.exp', '.lib', '.ilk', '.log')
    $stageDir = Join-Path ([System.IO.Path]::GetTempPath()) ("gearlab-win-stage-" + [Guid]::NewGuid().ToString('N'))

    New-Item -ItemType Directory -Force -Path $stageDir | Out-Null
    try {
        foreach ($entry in (Get-ChildItem -LiteralPath $ReleaseDir -Force)) {
            if ($entry.PSIsContainer) {
                if ($excludedDirs -contains $entry.Name.ToLowerInvariant()) {
                    continue
                }
                Copy-Item -LiteralPath $entry.FullName -Destination (Join-Path $stageDir $entry.Name) -Recurse -Force
            } else {
                if ($excludedExts -contains $entry.Extension.ToLowerInvariant()) {
                    continue
                }
                Copy-Item -LiteralPath $entry.FullName -Destination (Join-Path $stageDir $entry.Name) -Force
            }
        }

        if (Test-Path -LiteralPath $ZipPath) {
            Remove-Item -LiteralPath $ZipPath -Force
        }
        $stageItems = @(Get-ChildItem -LiteralPath $stageDir -Force)
        if ($stageItems.Count -eq 0) {
            throw "Windows staging directory '$stageDir' is empty."
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [System.IO.Compression.ZipFile]::CreateFromDirectory(
            $stageDir,
            $ZipPath,
            [System.IO.Compression.CompressionLevel]::Optimal,
            $false
        )
        if (-not (Test-Path -LiteralPath $ZipPath -PathType Leaf)) {
            throw "Failed to create Windows release archive at '$ZipPath'."
        }
    } finally {
        if (Test-Path -LiteralPath $stageDir) {
            Remove-Item -LiteralPath $stageDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Assert-ApkAbiIntegrity {
    param([Parameter(Mandatory = $true)][string]$ApkPath)

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ApkPath)
    try {
        $byAbi = @{}
        foreach ($entry in $zip.Entries) {
            if ($entry.FullName -match '^lib/([^/]+)/([^/]+\.so)$') {
                $abi = $Matches[1]
                $so  = $Matches[2]
                if (-not $byAbi.ContainsKey($abi)) {
                    $byAbi[$abi] = New-Object 'System.Collections.Generic.HashSet[string]'
                }
                [void]$byAbi[$abi].Add($so)
            }
        }
        if ($byAbi.Count -eq 0) {
            throw "APK '$ApkPath' contains no native ABI libraries under lib/."
        }
        foreach ($abi in $byAbi.Keys) {
            $libs = $byAbi[$abi]
            if (-not $libs.Contains('libflutter.so') -or -not $libs.Contains('libapp.so')) {
                throw "APK '$ApkPath' leaks incomplete ABI '$abi' ($($libs -join ', ')) without libflutter.so/libapp.so."
            }
        }
    } finally {
        $zip.Dispose()
    }
}

function Write-ChecksumFile {
    param(
        [Parameter(Mandatory = $true)][string]$DistDir,
        [Parameter(Mandatory = $true)][string]$Version
    )

    $candidates = @(
        "GearLab-Windows-$Version.zip",
        "GearLab-Android-$Version.apk",
        "GearLab-Android-$Version-arm64-v8a.apk",
        "GearLab-Android-$Version-armeabi-v7a.apk"
    )
    $existing = New-Object System.Collections.Generic.List[string]
    foreach ($name in $candidates) {
        $full = Join-Path $DistDir $name
        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $existing.Add($full)
        }
    }
    if ($existing.Count -eq 0) {
        return @()
    }

    $lines = New-Object System.Collections.Generic.List[string]
    $summary = New-Object System.Collections.Generic.List[object]
    foreach ($file in $existing) {
        $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLowerInvariant()
        $leaf = Split-Path -Leaf $file
        $lines.Add("$hash  $leaf")
        $info = Get-Item -LiteralPath $file
        $summary.Add([PSCustomObject]@{
            Name   = $leaf
            SizeMB = [Math]::Round($info.Length / 1MB, 2)
            Sha256 = $hash
        })
    }

    $checksumPath = Join-Path $DistDir 'SHA256SUMS.txt'
    $content = ($lines -join "`n") + "`n"
    [System.IO.File]::WriteAllText($checksumPath, $content, $Utf8NoBom)
    return $summary
}

try {
    $RepoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
    $FlutterDir = Join-Path $RepoRoot 'flutter_app'
    $PubspecPath = Join-Path $FlutterDir 'pubspec.yaml'
    $DistDir = Resolve-OutputDirectory -RepoRoot $RepoRoot -CustomOut $Out

    $BuildWindows = ($Only -eq 'all' -or $Only -eq 'windows')
    $BuildAndroid = ($Only -eq 'all' -or $Only -eq 'android')

    # 1. Pre-flight checks
    $flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
    if (-not $flutterCmd) {
        throw 'Flutter CLI not found in PATH. Install Flutter and ensure it is available in PATH.'
    }

    $VersionInfo = Get-PubspecVersion -PubspecPath $PubspecPath
    $Version = $VersionInfo.Version
    $RawVersion = $VersionInfo.Raw

    $AppUpdatePath = Join-Path $FlutterDir 'lib\domain\app_update.dart'
    if (Test-Path -LiteralPath $AppUpdatePath -PathType Leaf) {
        $defaultVerMatch = Select-String -LiteralPath $AppUpdatePath -Pattern "defaultValue:\s*'([^']+)'" |
            Select-Object -First 1
        if ($defaultVerMatch -and $defaultVerMatch.Matches[0].Groups[1].Value -ne $Version) {
            throw "lib/domain/app_update.dart defaultValue ($($defaultVerMatch.Matches[0].Groups[1].Value)) differs from pubspec.yaml ($Version). Align versions before packaging."
        }
    }

    $RunnerRcPath = Join-Path $FlutterDir 'windows\runner\Runner.rc'
    if (Test-Path -LiteralPath $RunnerRcPath -PathType Leaf) {
        $rcVerMatch = Select-String -LiteralPath $RunnerRcPath -Pattern '#define\s+VERSION_AS_STRING\s+"([^"]+)"' |
            Select-Object -First 1
        if ($rcVerMatch -and $rcVerMatch.Matches[0].Groups[1].Value -ne $Version) {
            throw "windows/runner/Runner.rc VERSION_AS_STRING ($($rcVerMatch.Matches[0].Groups[1].Value)) differs from pubspec.yaml ($Version). Align versions before packaging."
        }
    }

    $ChangelogPath = Join-Path $RepoRoot 'CHANGELOG.md'
    if (Test-Path -LiteralPath $ChangelogPath -PathType Leaf) {
        $changelogMatch = Select-String -LiteralPath $ChangelogPath -Pattern ("^##\s+\[" + [regex]::Escape($Version) + "\]") |
            Select-Object -First 1
        if (-not $changelogMatch) {
            throw "CHANGELOG.md is missing a '## [$Version]' section. Document release changes before packaging."
        }
    }

    $LicensesPath = Join-Path $RepoRoot 'LICENSES.md'
    if (Test-Path -LiteralPath $LicensesPath -PathType Leaf) {
        $licensesMatch = Select-String -LiteralPath $LicensesPath -Pattern ("v" + [regex]::Escape($Version) + "\b") |
            Select-Object -First 1
        if (-not $licensesMatch) {
            throw "LICENSES.md does not reference v$Version. Align release version docs before packaging."
        }
    }

    $GitInfo = Get-GitInfo -RepoRoot $RepoRoot
    if ($RequireCleanGit -and $GitInfo.Available -and $GitInfo.Dirty) {
        throw 'Git working tree has uncommitted changes. Commit or stash changes before packaging with -RequireCleanGit.'
    }

    $SigningStatus = $null
    if ($BuildAndroid) {
        $SigningStatus = Test-AndroidSigning -FlutterDir $FlutterDir
        if ($SigningStatus.Error) {
            throw $SigningStatus.Error
        }
        if (-not $SigningStatus.Configured) {
            if ($RequireReleaseSigning) {
                throw 'Android release signing is required (-RequireReleaseSigning), but neither android/key.properties nor GEARLAB_KEYSTORE_* env vars are configured.'
            }
            Write-Warning 'android/key.properties not found; Android APK will use debug signing fallback.'
        }
    }

    Write-Host 'GearLab Release Packager' -ForegroundColor Green
    Write-Detail 'Version' "$Version ($RawVersion)"
    if ($GitInfo.Available) {
        $dirtyTag = if ($GitInfo.Dirty) { ' (dirty)' } else { ' (clean)' }
        Write-Detail 'Commit' "$($GitInfo.Commit) [$($GitInfo.Branch)]$dirtyTag"
    }
    Write-Detail 'Targets' $Only
    if ($BuildAndroid -and $SigningStatus) {
        Write-Detail 'Signing' $SigningStatus.Source
        Write-Detail 'Android ABI' $AndroidAbi
    }
    Write-Detail 'Output' $DistDir

    if ($CheckOnly) {
        Write-Host "`nPre-flight checks passed (-CheckOnly)." -ForegroundColor Green
        exit 0
    }

    # 2. Prepare dist/ directory (clean only artifacts for the selected target(s))
    New-Item -ItemType Directory -Force -Path $DistDir | Out-Null
    $removePatterns = New-Object System.Collections.Generic.List[string]
    if ($BuildWindows) { $removePatterns.Add('GearLab-Windows-*.zip') }
    if ($BuildAndroid) { $removePatterns.Add('GearLab-Android-*.apk') }
    foreach ($pattern in $removePatterns) {
        Get-ChildItem -LiteralPath $DistDir -File -Filter $pattern -ErrorAction SilentlyContinue |
            Remove-Item -Force -ErrorAction SilentlyContinue
    }

    # 3. Build inside flutter_app/
    Push-Location -LiteralPath $FlutterDir
    try {
        if ($Clean) {
            Invoke-CheckedCommand 'flutter clean' { flutter clean }
        }

        Invoke-CheckedCommand 'flutter pub get' { flutter pub get }

        if (-not $NoAnalyze) {
            Invoke-CheckedCommand 'flutter analyze' { flutter analyze }
        }

        if (-not $NoTest) {
            Invoke-CheckedCommand 'flutter test' { flutter test }
        }

        if ($BuildWindows) {
            $WinReleaseDir = Join-Path $FlutterDir 'build\windows\x64\runner\Release'
            # Purge stale flutter_assets caches from prior incremental builds so
            # deleted assets are never carried into the release ZIP.
            foreach ($staleDir in @(
                (Join-Path $FlutterDir 'build\flutter_assets'),
                (Join-Path $WinReleaseDir 'data\flutter_assets')
            )) {
                if (Test-Path -LiteralPath $staleDir -PathType Container) {
                    Remove-Item -LiteralPath $staleDir -Recurse -Force
                }
            }
            $WinSymbolsDir = Join-Path $FlutterDir 'build\debug-symbols\windows'
            New-Item -ItemType Directory -Force -Path $WinSymbolsDir | Out-Null
            Invoke-CheckedCommand 'flutter build windows --release' {
                flutter build windows --release "--split-debug-info=$WinSymbolsDir" "--dart-define=APP_VERSION=$Version"
            }

            $ZipName = "GearLab-Windows-$Version.zip"
            $ZipPath = Join-Path $DistDir $ZipName
            Write-Step "Packing $ZipName"
            New-CleanWindowsZip -ReleaseDir $WinReleaseDir -ZipPath $ZipPath
        }

        if ($BuildAndroid) {
            $AndroidSymbolsDir = Join-Path $FlutterDir 'build\debug-symbols\android'
            New-Item -ItemType Directory -Force -Path $AndroidSymbolsDir | Out-Null
            $ApkOutDir = Join-Path $FlutterDir 'build\app\outputs\flutter-apk'

            if ($AndroidAbi -eq 'split') {
                Invoke-CheckedCommand 'flutter build apk --release --split-per-abi' {
                    flutter build apk --release --split-per-abi --target-platform android-arm64,android-arm "--split-debug-info=$AndroidSymbolsDir" "--dart-define=APP_VERSION=$Version"
                }
                foreach ($abi in @('arm64-v8a', 'armeabi-v7a')) {
                    $ApkSource = Join-Path $ApkOutDir "app-$abi-release.apk"
                    if (-not (Test-Path -LiteralPath $ApkSource -PathType Leaf)) {
                        throw "Android split release APK not found at '$ApkSource'."
                    }
                    Assert-ApkAbiIntegrity -ApkPath $ApkSource
                    $ApkName = "GearLab-Android-$Version-$abi.apk"
                    $ApkPath = Join-Path $DistDir $ApkName
                    Write-Step "Copying $ApkName"
                    Copy-Item -LiteralPath $ApkSource -Destination $ApkPath -Force
                }
            } else {
                $targetPlatforms = if ($AndroidAbi -eq 'universal') { 'android-arm64,android-arm' } else { 'android-arm64' }
                Invoke-CheckedCommand "flutter build apk --release ($targetPlatforms)" {
                    flutter build apk --release --target-platform $targetPlatforms "--split-debug-info=$AndroidSymbolsDir" "--dart-define=APP_VERSION=$Version"
                }

                $ApkSource = Join-Path $ApkOutDir 'app-release.apk'
                if (-not (Test-Path -LiteralPath $ApkSource -PathType Leaf)) {
                    throw "Android release APK not found at '$ApkSource'."
                }
                Assert-ApkAbiIntegrity -ApkPath $ApkSource
                $ApkName = "GearLab-Android-$Version.apk"
                $ApkPath = Join-Path $DistDir $ApkName
                Write-Step "Copying $ApkName"
                Copy-Item -LiteralPath $ApkSource -Destination $ApkPath -Force
            }
        }
    } finally {
        Pop-Location
    }

    # 4. Generate GNU-compatible SHA256SUMS.txt (UTF-8 without BOM, LF)
    Write-Step 'Generating SHA256SUMS.txt'
    $Summary = @(Write-ChecksumFile -DistDir $DistDir -Version $Version)

    $TotalTimer.Stop()
    Write-Host ("`nPackaging complete in {0:N1}s:" -f $TotalTimer.Elapsed.TotalSeconds) -ForegroundColor Green
    foreach ($item in $Summary) {
        Write-Host ("  - {0,-32} {1,7:N2} MB  sha256:{2}..." -f $item.Name, $item.SizeMB, $item.Sha256.Substring(0, 12))
    }
    Write-Host ("  - {0,-32} ({1} entries, UTF-8 no-BOM LF)" -f 'SHA256SUMS.txt', $Summary.Count)
} catch {
    $TotalTimer.Stop()
    Write-Host "`nPackaging failed: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
