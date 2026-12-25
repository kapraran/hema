# Adds or removes one directory on the per-user PATH without truncating long values.
param(
    [Parameter(Mandatory = $true)][ValidateSet('add', 'remove')][string]$Action,
    [Parameter(Mandatory = $true)][string]$Dir
)
$ErrorActionPreference = 'Stop'
$dir = $Dir.Trim().TrimEnd('\')

$key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
if ($null -eq $key) { throw 'HKCU\Environment is not available' }
try {
    $names = $key.GetValueNames()
    $has = $names -contains 'Path'
    $raw = if ($has) { [string]$key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) } else { '' }
    $kind = if ($has) { $key.GetValueKind('Path') } else { [Microsoft.Win32.RegistryValueKind]::ExpandString }

    $parts = @()
    foreach ($p in ($raw -split ';')) {
        $clean = $p.Trim().Trim('"').TrimEnd('\')
        if ($clean.Length -eq 0) { continue }
        if ($clean.Equals($dir, [StringComparison]::OrdinalIgnoreCase)) { continue }
        $parts += $p
    }
    if ($Action -eq 'add') { $parts += $dir }

    if ($parts.Count -eq 0) {
        if ($has) { $key.DeleteValue('Path', $false) }
        $changed = $has
    } else {
        $next = $parts -join ';'
        $changed = (-not $has) -or ($next -ne $raw)
        if ($changed) { $key.SetValue('Path', $next, $kind) }
    }
    if ($changed) {
        Add-Type @'
using System;
using System.Runtime.InteropServices;
public static class HemaEnvBroadcast {
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, string lParam, uint flags, uint timeout, out IntPtr result);
}
'@
        $result = [IntPtr]::Zero
        [void][HemaEnvBroadcast]::SendMessageTimeout([IntPtr]0xffff, 0x001A, [IntPtr]::Zero, 'Environment', 2, 2000, [ref]$result)
    }
} finally {
    $key.Close()
}
