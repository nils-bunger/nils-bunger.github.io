<#
.SYNOPSIS
    Regenerates the favicons in public/.

.DESCRIPTION
    LOCAL DEV TOOL. CI never runs this; the outputs are committed and the
    workflow only consumes them. Run it when the mark changes, then commit
    whatever it produces. The link-preview image comes from og-card.html.

        pwsh tools\make-images.ps1

    Outputs: favicon.ico (16+32), favicon-16x16.png, favicon-32x32.png,
    apple-touch-icon.png (180).

    Windows only — uses System.Drawing and the Segoe UI font.
#>
param(
    [string]$OutDir  = (Join-Path $PSScriptRoot '..\public')
)

Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'

# The mark's teal is the site's original accent. It is deliberately NOT the
# current --accent: keeping it means re-running this script reproduces the
# committed icons byte for byte.
$MarkTeal = [System.Drawing.ColorTranslator]::FromHtml('#0d9488')

$OutDir = (Resolve-Path $OutDir).Path

# ---------------------------------------------------------------- favicons --

function New-Mark {
    param([int]$Size, [bool]$Rounded = $true)

    $bmp = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $g.Clear([System.Drawing.Color]::Transparent)

    $brush = New-Object System.Drawing.SolidBrush($MarkTeal)
    if ($Rounded) {
        $r = [int][Math]::Max(2, $Size * 0.18)
        $path = New-Object System.Drawing.Drawing2D.GraphicsPath
        $d = $r * 2
        $path.AddArc(0, 0, $d, $d, 180, 90)
        $path.AddArc($Size - $d, 0, $d, $d, 270, 90)
        $path.AddArc($Size - $d, $Size - $d, $d, $d, 0, 90)
        $path.AddArc(0, $Size - $d, $d, $d, 90, 90)
        $path.CloseFigure()
        $g.FillPath($brush, $path)
        $path.Dispose()
    } else {
        $g.FillRectangle($brush, 0, 0, $Size, $Size)
    }

    $font = New-Object System.Drawing.Font('Segoe UI', ($Size * 0.62), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $fmt = New-Object System.Drawing.StringFormat
    $fmt.Alignment = [System.Drawing.StringAlignment]::Center
    $fmt.LineAlignment = [System.Drawing.StringAlignment]::Center
    $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $rect = New-Object System.Drawing.RectangleF(0, ($Size * -0.04), $Size, $Size)
    $g.DrawString('N', $font, $white, $rect, $fmt)

    $g.Dispose(); $brush.Dispose(); $white.Dispose(); $font.Dispose(); $fmt.Dispose()
    return $bmp
}

function Get-PngBytes {
    param($Bitmap)
    $ms = New-Object System.IO.MemoryStream
    $Bitmap.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
    $bytes = $ms.ToArray()
    $ms.Dispose()
    return ,$bytes   # leading comma: stops PowerShell unrolling byte[] to object[]
}

$b16  = New-Mark -Size 16
$b32  = New-Mark -Size 32
$b180 = New-Mark -Size 180 -Rounded $false

$b16.Save((Join-Path $OutDir 'favicon-16x16.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$b32.Save((Join-Path $OutDir 'favicon-32x32.png'), [System.Drawing.Imaging.ImageFormat]::Png)
$b180.Save((Join-Path $OutDir 'apple-touch-icon.png'), [System.Drawing.Imaging.ImageFormat]::Png)

# ICO container holding the 16 and 32 PNGs.
$entries = @(
    @{ Size = 16; Bytes = (Get-PngBytes $b16) },
    @{ Size = 32; Bytes = (Get-PngBytes $b32) }
)
$ms = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter($ms)
$bw.Write([uint16]0)                    # reserved
$bw.Write([uint16]1)                    # type: icon
$bw.Write([uint16]$entries.Count)
$offset = 6 + (16 * $entries.Count)
foreach ($e in $entries) {
    $bw.Write([byte]$e.Size)            # width  (0 would mean 256)
    $bw.Write([byte]$e.Size)            # height
    $bw.Write([byte]0)                  # palette size
    $bw.Write([byte]0)                  # reserved
    $bw.Write([uint16]1)                # colour planes
    $bw.Write([uint16]32)               # bits per pixel
    $bw.Write([uint32]$e.Bytes.Length)
    $bw.Write([uint32]$offset)
    $offset += $e.Bytes.Length
}
# Explicit byte[] overload: without it the payload is skipped and the .ico
# writes as a valid-looking 40-byte header containing no image at all.
foreach ($e in $entries) { $bw.Write([byte[]]$e.Bytes, 0, $e.Bytes.Length) }
$bw.Flush()
[System.IO.File]::WriteAllBytes((Join-Path $OutDir 'favicon.ico'), $ms.ToArray())
$bw.Dispose(); $ms.Dispose()
$b16.Dispose(); $b32.Dispose(); $b180.Dispose()

Get-ChildItem $OutDir -File | Select-Object Name, Length | Format-Table -AutoSize
