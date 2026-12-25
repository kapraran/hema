# Draws hema.ico: a light "h" and a crimson caret on near-black. Only needed to change the icon.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$sizes = 16, 20, 24, 32, 48, 64, 256
$pngs = foreach ($n in $sizes) {
    $b = New-Object System.Drawing.Bitmap $n, $n
    $g = [System.Drawing.Graphics]::FromImage($b)
    $g.SmoothingMode = 'AntiAlias'
    $d = [single]($n * 0.44)
    $e = [single]($n - $d)
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc(0, 0, $d, $d, 180, 90); $p.AddArc($e, 0, $d, $d, 270, 90)
    $p.AddArc($e, $e, $d, $d, 0, 90); $p.AddArc(0, $e, $d, $d, 90, 90); $p.CloseFigure()
    $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(0x1c, 0x15, 0x17))), $p)
    # The letter is an outline scaled to fit, so it is as sharp at 16 as at 256.
    $a = New-Object System.Drawing.Drawing2D.GraphicsPath
    $a.AddString('h', (New-Object System.Drawing.FontFamily 'Segoe UI Semibold'), 0, 100, (New-Object System.Drawing.PointF 0, 0), [System.Drawing.StringFormat]::GenericTypographic)
    $r = $a.GetBounds()
    $k = $n * 0.56 / $r.Height
    $m = New-Object System.Drawing.Drawing2D.Matrix
    $m.Translate([single]($n * 0.17), [single]($n * 0.22)); $m.Scale([single]$k, [single]$k); $m.Translate(-$r.X, -$r.Y)
    $a.Transform($m)
    $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(0xf2, 0xeb, 0xec))), $a)
    $w = [Math]::Max(2, [Math]::Round($n * 0.09))
    $g.SmoothingMode = 'None'
    $g.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(0xff, 0x3b, 0x57))), [int][Math]::Round($n * 0.71), [int][Math]::Round($n * 0.2), [int]$w, [int][Math]::Round($n * 0.6))
    $g.Dispose()
    $s = New-Object System.IO.MemoryStream
    $b.Save($s, [System.Drawing.Imaging.ImageFormat]::Png)
    , $s.ToArray()
}
$out = New-Object System.IO.MemoryStream
$w = New-Object System.IO.BinaryWriter $out
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
$at = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $n = [byte]($sizes[$i] % 256)
    $w.Write($n); $w.Write($n); $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$pngs[$i].Length); $w.Write([uint32]$at)
    $at += $pngs[$i].Length
}
foreach ($p in $pngs) { $w.Write($p) }
[System.IO.File]::WriteAllBytes((Join-Path $PSScriptRoot 'hema.ico'), $out.ToArray())
