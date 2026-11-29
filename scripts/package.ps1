#Requires -Version 5.1
# 注意：本文件必须保存为 UTF-8 with BOM + CRLF。Windows PowerShell 5.1 在没有 BOM 时
# 会按 GBK 读取脚本，中文输出的同时还会把解析搞坏。用编辑器改完请确认 BOM 还在。
<#
.SYNOPSIS
    一键打包 GearLab：Windows 便携包 + Android APK + SHA256 校验和。

.DESCRIPTION
    版本号从 flutter_app/pubspec.yaml 读取（例如 `version: 1.1.0+1001000`）：
      · 文件名用前两段，得到 1.1
      · `+` 后面那串是 Android 的 versionCode

    Windows 压缩包解压出来就是应用文件本身（gearlab.exe 位于压缩包根目录），
    不再套一层 GearLab-Flutter-Windows-x.y/ 文件夹。

.PARAMETER Out
    产物目录，默认仓库根部 dist/（每次打包前会被清空）。

.PARAMETER Only
    all（默认）/ windows / android。

.PARAMETER NoTest
    跳过 flutter test。

.PARAMETER NoAnalyze
    跳过 flutter analyze。

.PARAMETER Flutter
    flutter 可执行文件路径；不填则找 PATH，再退回 D:\flutter\flutter\bin\flutter.bat。

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File scripts\package.ps1 -Only windows -NoTest
#>
param(
    [string]$Out = '',
    [ValidateSet('all', 'windows', 'android')]
    [string]$Only = 'all',
    [switch]$NoTest,
    [switch]$NoAnalyze,
    [string]$Flutter = ''
)

$ErrorActionPreference = 'Stop'
$script:Timer = [System.Diagnostics.Stopwatch]::StartNew()
$script:Root = Split-Path -Parent $PSScriptRoot
if (-not $Out) { $Out = Join-Path $script:Root 'dist' }
$script:App = Join-Path $script:Root 'flutter_app'

function Write-Step([string]$Text) {
    Write-Host ''
    Write-Host "==> $Text" -ForegroundColor Cyan
}

function Write-Ok([string]$Text) {
    Write-Host "    $Text" -ForegroundColor DarkGray
}

function Fail([string]$Text) {
    Write-Host ''
    Write-Host "打包失败：$Text" -ForegroundColor Red
    exit 1
}

# --- 定位 flutter ---------------------------------------------------------
function Resolve-Flutter([string]$Given) {
    if ($Given) {
        if (Test-Path $Given) { return (Resolve-Path $Given).Path }
        Fail "找不到 flutter：$Given"
    }
    $cmd = Get-Command flutter -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $fallback = 'D:\flutter\flutter\bin\flutter.bat'
    if (Test-Path $fallback) { return $fallback }
    Fail '找不到 flutter，请用 -Flutter 指定路径'
}

# flutter 会把提示写到 stderr，在 $ErrorActionPreference='Stop' 下直接 `2>&1` 会被
# 当成终止性错误，所以统一走 Start-Process 重定向到临时文件。
function Invoke-Flutter {
    param([string[]]$Arguments, [string]$Label)
    Write-Host "    $Label" -ForegroundColor DarkGray
    $stdout = [System.IO.Path]::GetTempFileName()
    $stderr = [System.IO.Path]::GetTempFileName()
    $runner = [System.IO.Path]::GetTempFileName() + '.cmd'
    $code = [System.IO.Path]::GetTempFileName()
    try {
        # 不能直接用 Start-Process：-Wait 要等整棵进程树结束，而 Gradle / Kotlin
        # 守护进程在构建完成后仍会存活，脚本会一直挂起；只用 -PassThru 又读不到
        # 退出码。所以交给临时 cmd 脚本重定向，并让它把退出码写进文件。
        $command = 'call "{0}" {1} > "{2}" 2> "{3}"' -f $script:FlutterExe, ($Arguments -join ' '), $stdout, $stderr
        Set-Content -LiteralPath $runner -Value @('@echo off', $command, ('echo %errorlevel% > "{0}"' -f $code)) -Encoding OEM
        $proc = Start-Process -FilePath $env:ComSpec -ArgumentList '/c', ('"{0}"' -f $runner) -NoNewWindow -PassThru
        $proc.WaitForExit()
        $exitCode = -1
        $codeText = Get-Content -LiteralPath $code -Raw -ErrorAction SilentlyContinue
        if ($codeText -and $codeText.Trim() -match '^-?\d+$') { $exitCode = [int]$codeText.Trim() }
        $out = Get-Content -LiteralPath $stdout -Raw -ErrorAction SilentlyContinue
        $err = Get-Content -LiteralPath $stderr -Raw -ErrorAction SilentlyContinue
        if ($exitCode -ne 0) {
            if ($out) { Write-Host $out -ForegroundColor DarkYellow }
            if ($err) { Write-Host $err -ForegroundColor DarkYellow }
            Fail "$Label 退出码 $exitCode"
        }
        return ($out.Trim())
    } finally {
        [System.IO.File]::Delete($stdout)
        [System.IO.File]::Delete($stderr)
        if (Test-Path -LiteralPath $runner) { [System.IO.File]::Delete($runner) }
        if (Test-Path -LiteralPath $code) { [System.IO.File]::Delete($code) }
    }
}

function Get-LastLine([string]$Text) {
    $lines = @($Text -split "`n" | Where-Object { $_.Trim() })
    if ($lines.Count -eq 0) { return '' }
    return $lines[$lines.Count - 1].Trim()
}

# --- 读取版本 -------------------------------------------------------------
$pubspec = Join-Path $script:App 'pubspec.yaml'
if (-not (Test-Path $pubspec)) { Fail "找不到 $pubspec" }
$versionLine = Select-String -Path $pubspec -Pattern '^version:\s*(\S+)' | Select-Object -First 1
if (-not $versionLine) { Fail 'pubspec.yaml 里没有 version:' }
$fullVersion = $versionLine.Matches[0].Groups[1].Value          # 1.1.0+1001000
$buildName = ($fullVersion -split '\+')[0]                      # 1.1.0
if ($fullVersion -match '\+(.+)$') { $buildNumber = $Matches[1] } else { $buildNumber = '0' }
$parts = $buildName.Split('.')
$minor = '0'
if ($parts.Length -gt 1) { $minor = $parts[1] }
$shortVersion = "$($parts[0]).$minor"                           # 1.1

# gradle 的 versionName 必须与 pubspec 一致，否则手机上显示的版本会和产物名对不上
$gradlePath = Join-Path $script:App 'android\app\build.gradle.kts'
if (Test-Path $gradlePath) {
    $gradleHit = Select-String -Path $gradlePath -Pattern 'versionName\s*=\s*"([^"]+)"' | Select-Object -First 1
    if ($gradleHit) {
        $declaredName = $gradleHit.Matches[0].Groups[1].Value
        if ($declaredName -ne $shortVersion) {
            Fail "版本不一致：pubspec 是 $buildName，build.gradle.kts 的 versionName 是 $declaredName"
        }
    }
}

Write-Step "GearLab $shortVersion  (build $buildName+$buildNumber)"
$script:FlutterExe = Resolve-Flutter $Flutter
Write-Ok "flutter   : $script:FlutterExe"
Write-Ok "输出目录  : $Out"

$doWindows = $Only -eq 'all' -or $Only -eq 'windows'
$doAndroid = $Only -eq 'all' -or $Only -eq 'android'

# --- 检查与测试 -----------------------------------------------------------
Push-Location $script:App
try {
    if (-not $NoAnalyze) {
        Write-Step '静态检查 flutter analyze'
        Invoke-Flutter -Arguments @('analyze') -Label 'analyze' | Out-Null
        Write-Ok 'analyze 通过'
    }
    if (-not $NoTest) {
        Write-Step '单元测试 flutter test'
        $testOutput = Invoke-Flutter -Arguments @('test') -Label 'test'
        $lastLine = Get-LastLine $testOutput
        if ($lastLine) { Write-Ok $lastLine }
    }
} finally {
    Pop-Location
}

# --- 清空产物目录 ---------------------------------------------------------
if (Test-Path $Out) {
    $resolvedOut = (Resolve-Path $Out).Path
    if ($resolvedOut.TrimEnd('\') -eq $script:Root.TrimEnd('\') -or $resolvedOut.Length -lt 4) {
        Fail "拒绝清空目录：$resolvedOut"
    }
    Write-Step "清空旧的产物 $resolvedOut"
    Get-ChildItem -LiteralPath $resolvedOut -Force | ForEach-Object {
        if ($_.PSIsContainer) {
            [System.IO.Directory]::Delete($_.FullName, $true)
        } else {
            [System.IO.File]::Delete($_.FullName)
        }
    }
} else {
    New-Item -ItemType Directory -Path $Out -Force | Out-Null
}

$artifacts = New-Object System.Collections.ArrayList

# --- Windows --------------------------------------------------------------
if ($doWindows) {
    Write-Step '构建 Windows release'
    Push-Location $script:App
    try {
        Invoke-Flutter -Arguments @('build', 'windows', '--release') -Label 'build windows' | Out-Null
    } finally {
        Pop-Location
    }
    $releaseDir = Join-Path $script:App 'build\windows\x64\runner\Release'
    $exe = Join-Path $releaseDir 'gearlab.exe'
    if (-not (Test-Path $exe)) { Fail "没找到构建产物 $exe" }

    $exeVersion = (Get-Item $exe).VersionInfo.FileVersion
    if ($exeVersion -and $exeVersion -notlike "$buildName*") {
        Write-Host "    [提醒] exe 文件版本是 $exeVersion，pubspec 是 $buildName" -ForegroundColor Yellow
    }

    Write-Step '整理 Windows 便携包'
    $stage = Join-Path $env:TEMP ('gearlab-stage-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stage -Force | Out-Null
    $zipPath = Join-Path $Out "GearLab-Flutter-Windows-$shortVersion.zip"
    try {
        # userdata/ 与 exports/ 是运行时在 exe 旁边自动生成的，不能进包
        robocopy $releaseDir $stage /E /XD userdata exports /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { Fail "复制构建产物失败 (robocopy exit $LASTEXITCODE)" }

        $fileCount = (Get-ChildItem -LiteralPath $stage -Recurse -File | Measure-Object).Count
        Write-Ok "$fileCount 个文件"

        # 压缩包根目录直接放应用文件（不再套一层文件夹）
        Add-Type -AssemblyName System.IO.Compression
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        if (Test-Path $zipPath) { [System.IO.File]::Delete($zipPath) }
        $archive = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($file in Get-ChildItem -LiteralPath $stage -Recurse -File) {
                $relative = $file.FullName.Substring($stage.Length + 1).Replace('\', '/')
                $entry = $archive.CreateEntry($relative, [System.IO.Compression.CompressionLevel]::Optimal)
                $entry.LastWriteTime = [System.DateTimeOffset]$file.LastWriteTime
                $entryStream = $entry.Open()
                $source = [System.IO.File]::OpenRead($file.FullName)
                try { $source.CopyTo($entryStream) } finally { $source.Dispose(); $entryStream.Dispose() }
            }
        } finally {
            $archive.Dispose()
        }

        # 校验：解压后的根目录必须直接看到 gearlab.exe
        $check = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
        try {
            $rootNames = @($check.Entries | ForEach-Object { $_.FullName.Split('/')[0] })
            if ($rootNames -notcontains 'gearlab.exe') {
                Fail '压缩包根目录里没有 gearlab.exe，结构不符合预期'
            }
            $topLevel = @($rootNames | Select-Object -Unique)
            Write-Ok ("根目录: " + ($topLevel -join ', '))
        } finally {
            $check.Dispose()
        }
    } finally {
        [System.IO.Directory]::Delete($stage, $true)
    }
    [void]$artifacts.Add($zipPath)
}

# --- Android --------------------------------------------------------------
if ($doAndroid) {
    Write-Step '构建 Android release APK'
    Push-Location $script:App
    try {
        Invoke-Flutter -Arguments @('build', 'apk', '--release') -Label 'build apk' | Out-Null
    } finally {
        Pop-Location
    }
    $apk = Join-Path $script:App 'build\app\outputs\flutter-apk\app-release.apk'
    if (-not (Test-Path $apk)) { Fail "没找到构建产物 $apk" }
    $apkOut = Join-Path $Out "GearLab-Android-$shortVersion.apk"
    Copy-Item $apk $apkOut -Force
    Write-Ok "versionCode $buildNumber / versionName $shortVersion"
    [void]$artifacts.Add($apkOut)
}

# --- 校验和 ---------------------------------------------------------------
if ($artifacts.Count -gt 0) {
    Write-Step '生成 SHA256 校验和'
    $lines = @()
    foreach ($path in $artifacts) {
        $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLower()
        $name = Split-Path -Leaf $path
        $lines += "$hash  $name"
        $sizeMb = '{0:N1} MB' -f ((Get-Item -LiteralPath $path).Length / 1MB)
        Write-Ok "$name  $sizeMb"
    }
    $sums = Join-Path $Out 'SHA256SUMS-Flutter.txt'
    Set-Content -LiteralPath $sums -Value $lines -Encoding UTF8
    Write-Host ''
    $lines | ForEach-Object { Write-Host "    $_" -ForegroundColor DarkGray }
}

Write-Step "完成，产物在 $Out（用时 $([int]$script:Timer.Elapsed.TotalSeconds) 秒）"
exit 0
