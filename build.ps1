# Release build of hema.exe without a console window.
param([string]$Out = 'hema.exe', [switch]$Installer, [switch]$Sign)
$ErrorActionPreference = 'Stop'
$env:PATH = "$env:LOCALAPPDATA\Programs\Blood\bin;C:\Users\nikos\dev\blood\tools\llvm\LLVM\bin;$env:PATH"
Set-Location $PSScriptRoot

# The version lives in package.blood; cli/cli.blood repeats it for `hema --version`.
$pkg = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'package.blood') -Raw
if ($pkg -notmatch 'version:\s*"([^"]+)"') { throw 'no version in package.blood' }
$version = $Matches[1]
$cliSource = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'cli\cli.blood') -Raw
if ($cliSource -notmatch ('HEMA_VERSION: str = "' + [regex]::Escape($version) + '"')) {
    throw "cli/cli.blood HEMA_VERSION must match package.blood ($version)"
}

blood build hema.main -o $Out --release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Blood 0.0.22 refuses /SUBSYSTEM:WINDOWS in package ld_flags, so set it in the PE header.
# Keep a console-subsystem copy (`hema.com`) so typing `hema` in a terminal runs synchronously
# with stdout (Windows PATHEXT prefers .com over .exe), while `hema.exe` stays GUI-only.
$exe = Join-Path $PSScriptRoot $Out
$cliExe = Join-Path $PSScriptRoot 'hema.com'
Copy-Item -Force $exe $cliExe
"hema.com: console subsystem"

$bytes = [System.IO.File]::ReadAllBytes($exe)
$pe = [BitConverter]::ToInt32($bytes, 0x3C)
$subsystem = $pe + 24 + 68
if ($bytes[$subsystem] -eq 3) {
    $bytes[$subsystem] = 2
    [System.IO.File]::WriteAllBytes($exe, $bytes)
}
"${Out}: GUI subsystem"

# Blood has no way to add resources either, so the icon goes in afterwards.
Add-Type @'
using System; using System.IO; using System.Runtime.InteropServices;
public static class ExeIcon {
    [DllImport("kernel32", CharSet = CharSet.Unicode, SetLastError = true)] static extern IntPtr BeginUpdateResource(string file, bool clear);
    [DllImport("kernel32", SetLastError = true)] static extern bool UpdateResource(IntPtr h, IntPtr type, IntPtr name, ushort lang, byte[] data, int size);
    [DllImport("kernel32", SetLastError = true)] static extern bool EndUpdateResource(IntPtr h, bool discard);
    public static void Set(string exe, string ico) {
        byte[] f = File.ReadAllBytes(ico);
        int n = BitConverter.ToUInt16(f, 4);
        // A GROUP_ICON is the .ico directory with resource ids in place of file offsets.
        byte[] group = new byte[6 + 14 * n];
        Array.Copy(f, group, 6);
        IntPtr h = BeginUpdateResource(exe, false);
        if (h == IntPtr.Zero) throw new System.ComponentModel.Win32Exception();
        bool ok = true;
        for (int i = 0; i < n; i++) {
            int entry = 6 + 16 * i;
            byte[] image = new byte[BitConverter.ToInt32(f, entry + 8)];
            Array.Copy(f, BitConverter.ToInt32(f, entry + 12), image, 0, image.Length);
            Array.Copy(f, entry, group, 6 + 14 * i, 12);
            group[6 + 14 * i + 12] = (byte)(i + 1);
            ok &= UpdateResource(h, (IntPtr)3, (IntPtr)(i + 1), 0, image, image.Length);
        }
        ok &= UpdateResource(h, (IntPtr)14, (IntPtr)1, 0, group, group.Length);
        if (!EndUpdateResource(h, !ok) || !ok) throw new System.ComponentModel.Win32Exception();
    }
}
'@
# Both files need it: typing `hema` in a terminal opens the window from hema.com.
foreach ($f in $exe, $cliExe) {
    [ExeIcon]::Set($f, (Join-Path $PSScriptRoot 'assets\hema.ico'))
    "$(Split-Path -Leaf $f): icon"
}

function Invoke-Sign([string[]]$Files) {
    if (-not $Sign) { return }
    if (-not $env:HEMA_CERT_FILE) { throw 'Sign needs HEMA_CERT_FILE (PFX path) and HEMA_CERT_PASS' }
    $signtool = $null
    $cmd = Get-Command signtool.exe -ErrorAction SilentlyContinue
    if ($cmd) { $signtool = $cmd.Source }
    else {
        $base = "${env:ProgramFiles(x86)}\Windows Kits\10\bin"
        if (Test-Path -LiteralPath $base) {
            $hit = Get-ChildItem -LiteralPath $base -Recurse -Filter signtool.exe -ErrorAction SilentlyContinue |
                Where-Object { $_.FullName -match '\\x64\\' } | Sort-Object FullName -Descending | Select-Object -First 1
            if ($hit) { $signtool = $hit.FullName }
        }
    }
    if (-not $signtool) { throw 'signtool.exe not found' }
    foreach ($f in $Files) {
        & $signtool sign /fd SHA256 /f $env:HEMA_CERT_FILE /p $env:HEMA_CERT_PASS /tr http://timestamp.digicert.com /td SHA256 $f
        if ($LASTEXITCODE -ne 0) { throw "signing failed for $f" }
        "${f}: signed"
    }
}

Invoke-Sign @($exe, $cliExe)

if ($Installer) {
    $makensis = Get-Command makensis.exe -ErrorAction SilentlyContinue
    if (-not $makensis) { throw 'makensis.exe not found on PATH (install NSIS 3)' }
    New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot 'dist') | Out-Null
    $v4 = '0.0.0.0'
    if ($version -match '^(\d+)\.(\d+)\.(\d+)') { $v4 = "$($Matches[1]).$($Matches[2]).$($Matches[3]).0" }
    & $makensis.Source "/DHEMA_VERSION=$version" "/DHEMA_V4=$v4" "/DHEMA_SOURCE=$PSScriptRoot" (Join-Path $PSScriptRoot 'installer\hema.nsi')
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    $setup = Join-Path $PSScriptRoot "dist\hema-$version-setup.exe"
    if (-not (Test-Path -LiteralPath $setup)) { throw "installer not produced: $setup" }
    Invoke-Sign @($setup)
    "dist\hema-$version-setup.exe"
}
