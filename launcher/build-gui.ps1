<#
.SYNOPSIS
    Compiles the Daru Launcher (DaruLauncher.exe)
    using built-in Windows .NET Framework 4.8 csc.exe (zero external SDK/runtime needed).
#>
[CmdletBinding()]
param(
    [string]$OutputPath = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$scriptDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($OutputPath)) { $OutputPath = Join-Path (Split-Path -Parent $scriptDir) "DaruLauncher.exe" }
$srcFile   = Join-Path $scriptDir "LarpUniversalLauncher.cs"
$icoFile   = Join-Path $scriptDir "daru.ico"
$logoPng   = Join-Path $scriptDir "daru_logo.png"
$cscPath   = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"

if (-not (Test-Path -LiteralPath $srcFile)) {
    throw "Source not found: $srcFile"
}
if (-not (Test-Path -LiteralPath $icoFile)) {
    throw "Icon not found: $icoFile"
}
if (-not (Test-Path -LiteralPath $cscPath)) {
    throw "Compiler csc.exe (.NET 4.8) not found: $cscPath"
}

Write-Host ("Using Daru icon       : {0} ({1:N0} bytes)" -f $icoFile, (Get-Item -LiteralPath $icoFile).Length) -ForegroundColor Cyan

# Ensure output directory exists
$outDir = Split-Path -Parent $OutputPath
if ($outDir -and (-not (Test-Path -LiteralPath $outDir))) {
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
}

# Compile with csc.exe (.NET 4.8)
$cscArgs = @(
    "/nologo",
    "/target:winexe",
    "/platform:x64",
    "/optimize+",
    "/warn:4",
    "/win32icon:$icoFile",
    "/out:$OutputPath",
    "/r:System.dll",
    "/r:System.Core.dll",
    "/r:System.Drawing.dll",
    "/r:System.IO.Compression.dll",
    "/r:System.IO.Compression.FileSystem.dll",
    "/r:System.Windows.Forms.dll",
    "/r:C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF\PresentationCore.dll",
    "/r:C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF\WindowsBase.dll"
)
if (Test-Path -LiteralPath $logoPng) {
    $cscArgs += "/resource:$logoPng,daru_logo.png"
}
$drawnSeedGz = Join-Path $scriptDir "pipeline-seed-drawn.txt.gz"
$quadSeedGz  = Join-Path $scriptDir "pipeline-seed-quad.txt.gz"
if (Test-Path -LiteralPath $drawnSeedGz) {
    $cscArgs += "/resource:$drawnSeedGz,amer_seed_drawn.txt.gz"
}
if (Test-Path -LiteralPath $quadSeedGz) {
    $cscArgs += "/resource:$quadSeedGz,amer_seed_quad.txt.gz"
}
$cscArgs += $srcFile

$prevEap = $ErrorActionPreference
$ErrorActionPreference = "Continue"
$compileOut = & $cscPath @cscArgs 2>&1
$exitCode = $LASTEXITCODE
$ErrorActionPreference = $prevEap

if ($compileOut) {
    $compileOut | ForEach-Object { Write-Host "$_" }
}
if ($exitCode -ne 0) {
    throw "Kompilasi csc.exe gagal dengan exit code $exitCode"
}

$fi = Get-Item -LiteralPath $OutputPath
$sha = (Get-FileHash -LiteralPath $OutputPath -Algorithm SHA256).Hash
Write-Host ("Build SUKSES            : {0}" -f $fi.FullName) -ForegroundColor Green
Write-Host ("Ukuran                  : {0:N0} bytes ({1:N1} KB)" -f $fi.Length, ($fi.Length / 1024.0)) -ForegroundColor Green
Write-Host ("SHA-256                 : {0}" -f $sha) -ForegroundColor DarkCyan
