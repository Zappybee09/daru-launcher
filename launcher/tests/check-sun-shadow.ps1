[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"
$framework = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319"
$compiler = Join-Path $framework "csc.exe"
if (-not (Test-Path -LiteralPath $compiler)) { throw "Windows .NET Framework compiler not found." }
$launcher = Split-Path -Parent $PSScriptRoot
$output = Join-Path ([IO.Path]::GetTempPath()) ("daru-shadow-check-" + [Guid]::NewGuid().ToString("N") + ".exe")
$references = @(
    "/r:System.dll", "/r:System.Core.dll", "/r:System.Drawing.dll",
    "/r:System.IO.Compression.dll", "/r:System.IO.Compression.FileSystem.dll",
    "/r:System.Windows.Forms.dll",
    "/r:$(Join-Path $framework 'WPF\PresentationCore.dll')",
    "/r:$(Join-Path $framework 'WPF\WindowsBase.dll')"
)
try {
    & $compiler /nologo /target:exe /platform:x64 /optimize+ /warn:4 /main:SunShadowWorkaroundCheck ("/out:" + $output) $references (Join-Path $launcher "LarpUniversalLauncher.cs") (Join-Path $PSScriptRoot "SunShadowWorkaroundCheck.cs")
    if ($LASTEXITCODE -ne 0) { throw "Shadow check compilation failed." }
    & $output
    if ($LASTEXITCODE -ne 0) { throw "Shadow checks failed." }
}
finally {
    if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Force }
}
