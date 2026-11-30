# Genera el ícono de Auralis y los gráficos de la ficha de Google Play.
# Uso (desde la raíz del proyecto):  powershell -File tool\generar_graficos.ps1
#
# El símbolo es una «A» que también es una antena: dos ondas de «aura» salen
# de la punta y la barra de la A es una onda de sonido. Va en degradado neón
# (rosa → violeta → índigo) sobre un fondo azul noche, como el diseño de la app.
#
# Salidas:
#   assets/icon/icon.png             1024x1024, ícono completo (iOS y Play)
#   assets/icon/icon_background.png  1024x1024, fondo del ícono adaptable
#   assets/icon/icon_foreground.png  1024x1024, símbolo del ícono adaptable
#   assets/icon/icon_monochrome.png  1024x1024, símbolo blanco (íconos temáticos de Android 13+)
#   assets/icon/splash.png           768x768,   logo de la pantalla de carga
#   assets/icon/splash_android12.png 1152x1152, ídem para Android 12 o superior
#   play_store/icon-512.png          512x512,   ícono de la ficha de Play
#
# La imagen destacada y las capturas de la ficha las genera tool/generar_promo.ps1.

Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot

function C([string]$hex, [int]$alpha = 255) {
    $v = [Convert]::ToInt32($hex.TrimStart('#'), 16)
    return [System.Drawing.Color]::FromArgb($alpha, ($v -shr 16) -band 255, ($v -shr 8) -band 255, $v -band 255)
}

# Colores de la marca (los mismos de lib/core/theme.dart).
$bgTop = C '#24124F'      # violeta profundo
$bgBottom = C '#070A18'   # azul noche
$neonPink = C '#FF5FA8'
$neonViolet = C '#A463FF'
$neonIndigo = C '#5B6CFF'

function New-Graphics($bitmap) {
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.SmoothingMode = 'AntiAlias'
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.PixelOffsetMode = 'HighQuality'
    $g.CompositingQuality = 'HighQuality'
    return $g
}

function New-Canvas([int]$size) {
    $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = New-Graphics $bmp
    $g.Clear([System.Drawing.Color]::Transparent)
    return @($bmp, $g)
}

# Trazos del símbolo en un cuadrado de lado $s con esquina en ($ox, $oy).
# Devuelve una lista de @(GraphicsPath, grosor relativo).
function Get-GlyphStrokes([float]$ox, [float]$oy, [float]$s) {
    function P([float]$x, [float]$y) { return New-Object System.Drawing.PointF(($ox + $x * $s), ($oy + $y * $s)) }
    $strokes = @()

    # La «A»: dos patas que se unen en la punta (la antena).
    $a = New-Object System.Drawing.Drawing2D.GraphicsPath
    $a.AddLines([System.Drawing.PointF[]]@((P 0.245 0.870), (P 0.500 0.320), (P 0.755 0.870)))
    $strokes += , @($a, 0.115)

    # La barra de la A es una onda de sonido.
    $wave = New-Object System.Drawing.Drawing2D.GraphicsPath
    $wave.AddBezier((P 0.300 0.735), (P 0.415 0.625), (P 0.585 0.845), (P 0.700 0.735))
    $strokes += , @($wave, 0.068)

    # Ondas de «aura» que salen de la punta.
    foreach ($r in 0.135, 0.255) {
        $arc = New-Object System.Drawing.Drawing2D.GraphicsPath
        $arc.AddArc(($ox + (0.5 - $r) * $s), ($oy + (0.320 - $r) * $s), (2 * $r * $s), (2 * $r * $s), 224, 92)
        $strokes += , @($arc, 0.060)
    }
    return $strokes
}

function New-NeonBrush([float]$ox, [float]$oy, [float]$s) {
    # El rectángulo cubre todo el símbolo y más, para que el degradado no se
    # repita en los bordes.
    $rect = New-Object System.Drawing.RectangleF(($ox - 0.2 * $s), ($oy - 0.05 * $s), (1.4 * $s), (1.0 * $s))
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $neonPink, $neonIndigo, 90.0)
    $blend = New-Object System.Drawing.Drawing2D.ColorBlend(4)
    $blend.Colors = [System.Drawing.Color[]]@($neonPink, $neonPink, $neonViolet, $neonIndigo)
    $blend.Positions = [single[]]@(0.0, 0.12, 0.5, 1.0)
    $brush.InterpolationColors = $blend
    $brush.WrapMode = [System.Drawing.Drawing2D.WrapMode]::TileFlipXY
    return $brush
}

function New-RoundPen($brushOrColor, [float]$width) {
    $pen = New-Object System.Drawing.Pen($brushOrColor, $width)
    $pen.StartCap = 'Round'; $pen.EndCap = 'Round'; $pen.LineJoin = 'Round'
    return $pen
}

# Dibuja el símbolo. $glow agrega el halo de neón; $mono lo dibuja en blanco.
function Draw-Glyph($g, [float]$ox, [float]$oy, [float]$s, [bool]$glow, [bool]$mono) {
    $strokes = Get-GlyphStrokes $ox $oy $s
    if ($glow) { Draw-Glow $g $ox $oy $s }
    $brush = if ($mono) { New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White) } else { New-NeonBrush $ox $oy $s }
    foreach ($st in $strokes) {
        $pen = New-RoundPen $brush ($st[1] * $s)
        $g.DrawPath($pen, $st[0]); $pen.Dispose()
    }
    if (-not $mono) {
        # Núcleo más claro, como un tubo de neón.
        foreach ($st in $strokes) {
            $pen = New-RoundPen (C '#FFFFFF' 38) ($st[1] * 0.42 * $s)
            $g.DrawPath($pen, $st[0]); $pen.Dispose()
        }
    }
    $brush.Dispose()
}

# Amplía (o reduce) una imagen con interpolación bicúbica.
function Resize-Bitmap($src, [int]$size) {
    $dst = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = New-Graphics $dst
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.DrawImage($src, 0, 0, $size, $size)
    $g.Dispose()
    return $dst
}

# Halo de neón suave: el símbolo se dibuja grueso, se reduce mucho y se vuelve
# a ampliar por pasos. La interpolación bicúbica lo difumina sin bandas.
function Draw-Glow($g, [float]$ox, [float]$oy, [float]$s) {
    $work = 512
    $pad = 0.18
    $inner = $work / (1 + 2 * $pad)
    $bmp = New-Object System.Drawing.Bitmap($work, $work, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $wg = New-Graphics $bmp
    $wg.Clear([System.Drawing.Color]::Transparent)
    $o = $inner * $pad
    $brush = New-NeonBrush $o $o $inner
    foreach ($st in (Get-GlyphStrokes $o $o $inner)) {
        $pen = New-RoundPen $brush (($st[1] + 0.02) * $inner)
        $wg.DrawPath($pen, $st[0]); $pen.Dispose()
    }
    $brush.Dispose(); $wg.Dispose()
    $current = $bmp
    foreach ($size in 128, 40, 20, 48, 128, 512) {
        $next = Resize-Bitmap $current $size
        $current.Dispose(); $current = $next
    }
    $attributes = New-Object System.Drawing.Imaging.ImageAttributes
    $matrix = New-Object System.Drawing.Imaging.ColorMatrix
    $matrix.Matrix33 = 0.6
    $attributes.SetColorMatrix($matrix)
    $full = $s * (1 + 2 * $pad)
    $dest = New-Object System.Drawing.Rectangle([int]($ox - $s * $pad), [int]($oy - $s * $pad), [int]$full, [int]$full)
    $g.DrawImage($current, $dest, 0, 0, $work, $work, [System.Drawing.GraphicsUnit]::Pixel, $attributes)
    $attributes.Dispose(); $current.Dispose()
}

function Fill-Background($g, [int]$size) {
    $rect = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
    $grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $bgTop, $bgBottom, 60.0)
    $g.FillRectangle($grad, $rect); $grad.Dispose()
    # Resplandor violeta detrás del símbolo.
    $glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
    $glowPath.AddEllipse([float](0.12 * $size), [float](0.10 * $size), [float](0.76 * $size), [float](0.80 * $size))
    $radial = New-Object System.Drawing.Drawing2D.PathGradientBrush($glowPath)
    $radial.CenterColor = C '#7C3AED' 120
    $radial.SurroundColors = [System.Drawing.Color[]]@((C '#7C3AED' 0))
    $g.FillPath($radial, $glowPath); $radial.Dispose(); $glowPath.Dispose()
}

function New-Background([int]$size) {
    $bmp, $g = New-Canvas $size
    Fill-Background $g $size
    $g.Dispose()
    return $bmp
}

function New-GlyphBitmap([int]$size, [float]$ratio, [bool]$glow = $true, [bool]$mono = $false) {
    $bmp, $g = New-Canvas $size
    $s = $size * $ratio
    Draw-Glyph $g (($size - $s) / 2) (($size - $s) / 2) $s $glow $mono
    $g.Dispose()
    return $bmp
}

function New-FullIcon([int]$size) {
    $bmp, $g = New-Canvas $size
    Fill-Background $g $size
    $s = $size * 0.74
    Draw-Glyph $g (($size - $s) / 2) (($size - $s) / 2) $s $true $false
    $g.Dispose()
    return $bmp
}

function Save-Png($bmp, [string]$relative) {
    $path = Join-Path $root $relative
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    "  $relative"
}

"Generando graficos:"
Save-Png (New-FullIcon 1024) 'assets/icon/icon.png'
Save-Png (New-Background 1024) 'assets/icon/icon_background.png'
# Zona segura del ícono adaptable: el símbolo ocupa el 60 % central.
Save-Png (New-GlyphBitmap 1024 0.60) 'assets/icon/icon_foreground.png'
Save-Png (New-GlyphBitmap 1024 0.60 $false $true) 'assets/icon/icon_monochrome.png'
Save-Png (New-GlyphBitmap 768 0.70) 'assets/icon/splash.png'
# Android 12+ recorta el logo de la pantalla de carga en un círculo de 768 px.
Save-Png (New-GlyphBitmap 1152 0.50) 'assets/icon/splash_android12.png'
Save-Png (New-FullIcon 512) 'play_store/icon-512.png'
