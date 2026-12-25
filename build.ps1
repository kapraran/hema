# Release build of aima.exe without a console window.
param([string]$Out = 'aima.exe')
$ErrorActionPreference = 'Stop'
$env:PATH = "$env:LOCALAPPDATA\Programs\Blood\bin;C:\Users\nikos\dev\blood\tools\llvm\LLVM\bin;$env:PATH"
Set-Location $PSScriptRoot
blood build aima.main -o $Out --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Blood 0.0.22 refuses /SUBSYSTEM:WINDOWS in package ld_flags, so set it in the PE header.
$exe = Join-Path $PSScriptRoot $Out
$bytes = [System.IO.File]::ReadAllBytes($exe)
$pe = [BitConverter]::ToInt32($bytes, 0x3C)
$subsystem = $pe + 24 + 68
if ($bytes[$subsystem] -eq 3) {
    $bytes[$subsystem] = 2
    [System.IO.File]::WriteAllBytes($exe, $bytes)
}
"${Out}: GUI subsystem"
