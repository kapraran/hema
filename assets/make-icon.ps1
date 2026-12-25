# Draws hema.ico: a white Greek alpha, the first letter of "aima", on crimson. Only needed to change the icon.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$sizes = 16, 20, 24, 32, 48, 64, 256
$pngs = foreach ($n in $sizes) {
    $b = New-Object System.Drawing.Bitmap $n, $n
    $g = [System.Drawing.Graphics]::FromImage($b)
    $g.SmoothingMode = 'AntiAlias'
    # Without this, GDI+ puts pixel centres on whole numbers and blurs every edge.
    $g.PixelOffsetMode = 'Half'
    $d = [single]($n * 0.44)
    $e = [single]($n - $d)
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $p.AddArc(0, 0, $d, $d, 180, 90); $p.AddArc($e, 0, $d, $d, 270, 90)
    $p.AddArc($e, $e, $d, $d, 0, 90); $p.AddArc(0, $e, $d, $d, 90, 90); $p.CloseFigure()
    $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(0xe0, 0x21, 0x3f))), $p)
    # One stroke, on a 100-unit grid: down from the top right, round the bowl, out at the bottom right.
    $a = New-Object System.Drawing.Drawing2D.GraphicsPath
    [System.Drawing.PointF[]]$line = foreach ($q in (78,27),(66,52),(56,75),(38,75),(25,75),(19,63),(19,50),(19,37),(25,25),(38,25),(56,25),(64,50),(79,74)) {
        New-Object System.Drawing.PointF ([single]($q[0] * $n / 100)), ([single]($q[1] * $n / 100))
    }
    $a.AddBeziers($line)
    $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(0xff, 0xf5, 0xf3)), ([single]($n * 0.13))
    $pen.StartCap = 'Round'; $pen.EndCap = 'Round'; $pen.LineJoin = 'Round'
    $g.DrawPath($pen, $a)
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
foreach ($to in 'hema.ico', '..\docs\hema.ico') { [System.IO.File]::WriteAllBytes((Join-Path $PSScriptRoot $to), $out.ToArray()) }
