$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$base       = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$artDir     = 'C:\Users\iddy9\.gemini\antigravity\brain\4489c481-1c30-4ac5-95f4-e5979ac511d7'
$mioMenu    = "$base\extracted\MioMenuQ\MioMenuQ-master\Menu"
$stageV3    = "$base\stage_v3"
$v3Dir      = "$stageV3\v3"
$v3Assets   = "$v3Dir\assets"
$scriptsOut = "$stageV3\Scripts"

if (Test-Path $stageV3) { Remove-Item $stageV3 -Recurse -Force }
foreach ($d in @($v3Dir, $v3Assets, $scriptsOut)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

function Write-AsciiFile([string]$path, [string]$text) {
    [System.IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n").Replace("`n", "`r`n"), [System.Text.Encoding]::ASCII)
}
function Write-UnicodeFile([string]$path, [string]$text) {
    [System.IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n").Replace("`n", "`r`n"), [System.Text.Encoding]::Unicode)
}
function New-RoundedRectPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $path.AddArc($x, $y, $d, $d, 180, 90)
    $path.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $path.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $path.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $path.CloseFigure()
    return $path
}
function Save-Bmp24([System.Drawing.Bitmap]$bmp, [string]$path) {
    $bmp24 = New-Object System.Drawing.Bitmap($bmp.Width, $bmp.Height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp24)
    $g.DrawImage($bmp, 0, 0, $bmp.Width, $bmp.Height)
    $g.Dispose()
    $bmp24.Save($path, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bmp24.Dispose()
}

function Draw-TileIcon([System.Drawing.Graphics]$g, [string]$iconType, [float]$cx, [float]$cy, [float]$sz, [System.Drawing.Color]$accent) {
    $pen = New-Object System.Drawing.Pen($accent, [Math]::Max(3.0, $sz * 0.085))
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $brush = New-Object System.Drawing.SolidBrush($accent)
    $softBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(38, $accent.R, $accent.G, $accent.B))

    $badgeR = $sz * 0.72
    $g.FillEllipse($softBrush, $cx - $badgeR, $cy - $badgeR, $badgeR * 2, $badgeR * 2)

    switch ($iconType) {
        'music' {
            $r = $sz * 0.14
            $x1 = $cx - $sz * 0.22; $y1 = $cy + $sz * 0.26
            $x2 = $cx + $sz * 0.22; $y2 = $cy + $sz * 0.18
            $g.FillEllipse($brush, $x1 - $r, $y1 - $r * 0.8, $r * 2.1, $r * 1.6)
            $g.FillEllipse($brush, $x2 - $r, $y2 - $r * 0.8, $r * 2.1, $r * 1.6)
            $g.DrawLine($pen, $x1 + $r * 0.8, $y1, $x1 + $r * 0.8, $cy - $sz * 0.30)
            $g.DrawLine($pen, $x2 + $r * 0.8, $y2, $x2 + $r * 0.8, $cy - $sz * 0.38)
            $g.DrawLine($pen, $x1 + $r * 0.8, $cy - $sz * 0.30, $x2 + $r * 0.8, $cy - $sz * 0.38)
        }
        'speedo' {
            $gr = $sz * 0.42
            $g.DrawArc($pen, $cx - $gr, $cy - $gr, $gr * 2, $gr * 2, 135, 270)
            $g.DrawLine($pen, $cx, $cy, $cx + $gr * 0.65, $cy - $gr * 0.45)
            $dotR = $sz * 0.09
            $g.FillEllipse($brush, $cx - $dotR, $cy - $dotR, $dotR * 2, $dotR * 2)
        }
        'media' {
            $r = $sz * 0.42
            $g.DrawEllipse($pen, $cx - $r, $cy - $r, $r * 2, $r * 2)
            $pts = @(
                [System.Drawing.PointF]::new($cx - $sz * 0.12, $cy - $sz * 0.22),
                [System.Drawing.PointF]::new($cx + $sz * 0.24, $cy),
                [System.Drawing.PointF]::new($cx - $sz * 0.12, $cy + $sz * 0.22)
            )
            $g.FillPolygon($brush, $pts)
        }
        'prayer' {
            $r = $sz * 0.38
            $g.DrawArc($pen, $cx - $r, $cy - $r, $r * 2, $r * 2, 40, 260)
            $g.DrawArc($pen, $cx - $r * 0.45, $cy - $r * 0.88, $r * 1.65, $r * 1.76, 85, 190)
            $sr = $sz * 0.09
            $g.FillEllipse($brush, $cx + $sz * 0.16 - $sr, $cy - $sz * 0.14 - $sr, $sr * 2, $sr * 2)
        }
        'map' {
            $pinR = $sz * 0.28
            $g.DrawEllipse($pen, $cx - $pinR, $cy - $sz * 0.40, $pinR * 2, $pinR * 2)
            $g.DrawLine($pen, $cx - $pinR * 0.85, $cy - $sz * 0.02, $cx, $cy + $sz * 0.42)
            $g.DrawLine($pen, $cx + $pinR * 0.85, $cy - $sz * 0.02, $cx, $cy + $sz * 0.42)
            $dotR = $sz * 0.10
            $g.FillEllipse($brush, $cx - $dotR, $cy - $sz * 0.12 - $dotR, $dotR * 2, $dotR * 2)
        }
        'clock' {
            $r = $sz * 0.40
            $g.DrawEllipse($pen, $cx - $r, $cy - $r, $r * 2, $r * 2)
            $g.DrawLine($pen, $cx, $cy, $cx, $cy - $r * 0.60)
            $g.DrawLine($pen, $cx, $cy, $cx + $r * 0.45, $cy + $r * 0.20)
        }
        'car' {
            $w = $sz * 0.82; $h = $sz * 0.28
            $body = New-RoundedRectPath ($cx - $w/2) ($cy - $sz*0.04) $w $h ($sz*0.08)
            $g.DrawPath($pen, $body); $body.Dispose()
            $g.DrawLine($pen, $cx - $w*0.32, $cy - $sz*0.04, $cx - $w*0.18, $cy - $sz*0.28)
            $g.DrawLine($pen, $cx - $w*0.18, $cy - $sz*0.28, $cx + $w*0.18, $cy - $sz*0.28)
            $g.DrawLine($pen, $cx + $w*0.18, $cy - $sz*0.28, $cx + $w*0.32, $cy - $sz*0.04)
            $wr = $sz * 0.11
            $g.FillEllipse($brush, $cx - $w*0.28 - $wr, $cy + $sz*0.18 - $wr, $wr*2, $wr*2)
            $g.FillEllipse($brush, $cx + $w*0.28 - $wr, $cy + $sz*0.18 - $wr, $wr*2, $wr*2)
        }
        'files' {
            $fw = $sz * 0.76; $fh = $sz * 0.56
            $fx = $cx - $fw / 2; $fy = $cy - $fh / 2 + $sz * 0.04
            $tab = New-RoundedRectPath $fx ($fy - $sz * 0.12) ($fw * 0.42) ($sz * 0.18) ($sz * 0.05)
            $g.FillPath($brush, $tab)
            $body = New-RoundedRectPath $fx $fy $fw $fh ($sz * 0.08)
            $g.DrawPath($pen, $body)
            $tab.Dispose(); $body.Dispose()
        }
        'desktop' {
            $gap = $sz * 0.08; $box = $sz * 0.30
            $x1 = $cx - $box - $gap / 2; $x2 = $cx + $gap / 2
            $y1 = $cy - $box - $gap / 2; $y2 = $cy + $gap / 2
            foreach ($rect in @(@($x1,$y1), @($x2,$y1), @($x1,$y2), @($x2,$y2))) {
                $p = New-RoundedRectPath $rect[0] $rect[1] $box $box ($sz * 0.05)
                $g.DrawPath($pen, $p); $p.Dispose()
            }
        }
        'sysinfo' {
            $r = $sz * 0.40
            $g.DrawEllipse($pen, $cx - $r, $cy - $r, $r * 2, $r * 2)
            $g.DrawLine($pen, $cx, $cy - $sz*0.05, $cx, $cy + $sz*0.22)
            $dr = $sz * 0.06
            $g.FillEllipse($brush, $cx - $dr, $cy - $sz*0.22 - $dr, $dr*2, $dr*2)
        }
        'log' {
            $w = $sz * 0.62; $h = $sz * 0.76
            $p = New-RoundedRectPath ($cx - $w/2) ($cy - $h/2) $w $h ($sz*0.08)
            $g.DrawPath($pen, $p); $p.Dispose()
            $g.DrawLine($pen, $cx - $w*0.28, $cy - $h*0.18, $cx + $w*0.28, $cy - $h*0.18)
            $g.DrawLine($pen, $cx - $w*0.28, $cy,          $cx + $w*0.28, $cy)
            $g.DrawLine($pen, $cx - $w*0.28, $cy + $h*0.18, $cx + $w*0.14, $cy + $h*0.18)
        }
        'calc' {
            $w = $sz * 0.64; $h = $sz * 0.76
            $p = New-RoundedRectPath ($cx - $w/2) ($cy - $h/2) $w $h ($sz*0.08)
            $g.DrawPath($pen, $p); $p.Dispose()
            $g.DrawRectangle($pen, $cx - $w*0.32, $cy - $h*0.34, $w*0.64, $h*0.20)
            $dr = $sz * 0.055
            foreach ($gx in @(-0.20, 0, 0.20)) {
                foreach ($gy in @(0.05, 0.22)) {
                    $g.FillEllipse($brush, $cx + $w*$gx - $dr, $cy + $h*$gy - $dr, $dr*2, $dr*2)
                }
            }
        }
        'game' {
            $pts = @(
                [System.Drawing.PointF]::new($cx, $cy - $sz*0.40),
                [System.Drawing.PointF]::new($cx + $sz*0.32, $cy),
                [System.Drawing.PointF]::new($cx, $cy + $sz*0.40),
                [System.Drawing.PointF]::new($cx - $sz*0.32, $cy)
            )
            $g.DrawPolygon($pen, $pts)
            $dr = $sz * 0.09
            $g.FillEllipse($brush, $cx - $dr, $cy - $dr, $dr*2, $dr*2)
        }
        'exit' {
            $pr = $sz * 0.34
            $g.DrawArc($pen, $cx - $pr, $cy - $pr + $sz * 0.04, $pr * 2, $pr * 2, -55, 290)
            $g.DrawLine($pen, $cx, $cy - $sz * 0.42, $cx, $cy - $sz * 0.02)
        }
    }
    $pen.Dispose(); $brush.Dispose(); $softBrush.Dispose()
}

# BIG 64px Top Navigation Bar (larger fonts & bigger tap zones for 6.1" resistive screen)
function Add-TopNavBar([System.Drawing.Bitmap]$bg, [System.Drawing.Bitmap]$preview, [System.Collections.Generic.List[string]]$iniLines, [string]$activeTab, [bool]$isNight, [string]$pageTag, [string]$pageInd) {
    $g = [System.Drawing.Graphics]::FromImage($bg)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $barColor  = if ($isNight) { [System.Drawing.Color]::FromArgb(245, 6, 6, 8) } else { [System.Drawing.Color]::FromArgb(235, 14, 20, 32) }
    $lineColor = if ($isNight) { [System.Drawing.Color]::FromArgb(180, 245, 130, 32) } else { [System.Drawing.Color]::FromArgb(160, 0, 210, 255) }
    $dotColor  = if ($isNight) { [System.Drawing.Color]::FromArgb(245, 158, 11) } else { [System.Drawing.Color]::FromArgb(0, 210, 255) }
    $titleCol  = if ($isNight) { [System.Drawing.Color]::FromArgb(245, 195, 130) } else { [System.Drawing.Color]::FromArgb(245, 249, 255) }
    $subCol    = if ($isNight) { [System.Drawing.Color]::FromArgb(165, 110, 70) } else { [System.Drawing.Color]::FromArgb(148, 168, 196) }

    $barBrush = New-Object System.Drawing.SolidBrush($barColor)
    $g.FillRectangle($barBrush, 0, 0, 800, 64)
    $barBrush.Dispose()

    $lPen = New-Object System.Drawing.Pen($lineColor, 2)
    $g.DrawLine($lPen, 0, 64, 800, 64)
    $lPen.Dispose()

    $bFont = New-Object System.Drawing.Font('Segoe UI', 14, [System.Drawing.FontStyle]::Bold)
    $sFont = New-Object System.Drawing.Font('Segoe UI', 10, [System.Drawing.FontStyle]::Bold)
    $dBrush = New-Object System.Drawing.SolidBrush($dotColor)
    $tBrush = New-Object System.Drawing.SolidBrush($titleCol)
    $mBrush = New-Object System.Drawing.SolidBrush($subCol)

    $g.FillEllipse($dBrush, 14, 26, 11, 11)
    $g.DrawString('MYVI', $bFont, $tBrush, 30, 10)
    $g.DrawString($pageInd, $sFont, $mBrush, 30, 36)

    $bFont.Dispose(); $sFont.Dispose(); $dBrush.Dispose(); $tBrush.Dispose(); $mBrush.Dispose()
    $g.Dispose()

    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $pg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,800,66)), (New-Object System.Drawing.Rectangle(0,0,800,66)), [System.Drawing.GraphicsUnit]::Pixel)

    $driveIni = if ($isNight) {'\SDMMC\ModMenu\v3\page_drive_night_1.ini'} else {'\SDMMC\ModMenu\v3\page_drive_day_1.ini'}
    $themeLbl = if ($isNight) {'DAY'} else {'NIGHT'}
    $themeIni = if ($isNight) {'\SDMMC\ModMenu\v3\page_drive_day_1.ini'} else {'\SDMMC\ModMenu\v3\page_drive_night_1.ini'}

    $tabs = @(
        @{ id='drive'; label='DRIVE'; x=142; w=104; ini=$driveIni },
        @{ id='clock'; label='CLOCK'; x=254; w=104; ini='\SDMMC\ModMenu\v3\page_clock.ini' },
        @{ id='car';   label='CAR';   x=366; w=90;  ini='\SDMMC\ModMenu\v3\page_car_1.ini' },
        @{ id='tools'; label='TOOLS'; x=464; w=104; ini='\SDMMC\ModMenu\v3\page_tools_1.ini' },
        @{ id='theme'; label=$themeLbl; x=578; w=92; ini=$themeIni }
    )

    foreach ($tb in $tabs) {
        $isAct = ($tb.id -eq $activeTab)
        $tx = $tb.x; $ty = 10; $tw = $tb.w; $th = 44
        foreach ($st in @('n','p')) {
            $bmp = New-Object System.Drawing.Bitmap($tw, $th)
            $tg = [System.Drawing.Graphics]::FromImage($bmp)
            $tg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $tg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $tg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$tw,$th)), (New-Object System.Drawing.Rectangle($tx,$ty,$tw,$th)), [System.Drawing.GraphicsUnit]::Pixel)

            $path = New-RoundedRectPath 1 1 ($tw-3) ($th-3) 11
            if ($tb.id -eq 'theme') {
                $fillC = if ($st -eq 'p') { [System.Drawing.Color]::FromArgb(75, 52, 20) } elseif ($isNight) { [System.Drawing.Color]::FromArgb(48, 32, 12) } else { [System.Drawing.Color]::FromArgb(26, 36, 56) }
                $brdC  = if ($isNight) { [System.Drawing.Color]::FromArgb(245, 158, 11) } else { [System.Drawing.Color]::FromArgb(251, 191, 36) }
                $txtC  = $brdC
            } elseif ($isAct) {
                $fillC = if ($isNight) { [System.Drawing.Color]::FromArgb(185, 92, 20) } else { [System.Drawing.Color]::FromArgb(14, 116, 144) }
                $brdC  = if ($isNight) { [System.Drawing.Color]::FromArgb(251, 146, 60) } else { [System.Drawing.Color]::FromArgb(34, 211, 238) }
                $txtC  = [System.Drawing.Color]::FromArgb(255, 255, 255)
            } else {
                $fillC = if ($st -eq 'p') { [System.Drawing.Color]::FromArgb(45, 58, 80) } elseif ($isNight) { [System.Drawing.Color]::FromArgb(18, 18, 22) } else { [System.Drawing.Color]::FromArgb(24, 34, 52) }
                $brdC  = if ($isNight) { [System.Drawing.Color]::FromArgb(72, 48, 30) } else { [System.Drawing.Color]::FromArgb(62, 82, 112) }
                $txtC  = if ($isNight) { [System.Drawing.Color]::FromArgb(205, 160, 115) } else { [System.Drawing.Color]::FromArgb(200, 215, 235) }
            }
            $fb = New-Object System.Drawing.SolidBrush($fillC)
            $bp = New-Object System.Drawing.Pen($brdC, 1.6)
            $tg.FillPath($fb, $path); $tg.DrawPath($bp, $path)
            $fb.Dispose(); $bp.Dispose(); $path.Dispose()

            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
            $tf = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
            $tbBrush = New-Object System.Drawing.SolidBrush($txtC)
            $tg.DrawString($tb.label, $tf, $tbBrush, [System.Drawing.RectangleF]::new(0, 0, $tw, $th), $sf)
            $sf.Dispose(); $tf.Dispose(); $tbBrush.Dispose(); $tg.Dispose()

            $fname = "tab_${pageTag}_$($tb.id)_${st}.bmp"
            Save-Bmp24 $bmp "$v3Assets\$fname"
            if ($st -eq 'n') { $pg.DrawImage($bmp, $tx, $ty) }
            $bmp.Dispose()
        }

        $iniLines.Add("BITMAPBUTTON")
        $iniLines.Add("x = $tx"); $iniLines.Add("y = $ty"); $iniLines.Add("Width = $tw"); $iniLines.Add("Height = $th")
        $iniLines.Add("NewIni = $($tb.ini)")
        $iniLines.Add("ShutDownAnimation = NoAnimation")
        $iniLines.Add("BitmapNormal = \SDMMC\ModMenu\v3\assets\tab_${pageTag}_$($tb.id)_n.bmp")
        $iniLines.Add("BitmapPushed = \SDMMC\ModMenu\v3\assets\tab_${pageTag}_$($tb.id)_p.bmp"); $iniLines.Add("")
    }

    # Big readable Live Clock
    $clkCol = if ($isNight) { 'F59E0B' } else { 'F4F8FF' }
    $iniLines.Add("TIME")
    $iniLines.Add("x = -14"); $iniLines.Add("y = 14"); $iniLines.Add("Interval = 1000"); $iniLines.Add("Format = HH:mm")
    $iniLines.Add("Color = $clkCol"); $iniLines.Add("Size = 28"); $iniLines.Add("Weight = 700"); $iniLines.Add("CreateFont"); $iniLines.Add("")

    $pf1 = New-Object System.Drawing.Font('Segoe UI', 22, [System.Drawing.FontStyle]::Bold)
    $pb1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($(if ($isNight){245}else{244}), $(if ($isNight){158}else{248}), $(if ($isNight){11}else{255})))
    $psf = New-Object System.Drawing.StringFormat; $psf.Alignment = [System.Drawing.StringAlignment]::Far
    $pg.DrawString('00:10', $pf1, $pb1, [System.Drawing.RectangleF]::new(676, 13, 110, 38), $psf)
    $pf1.Dispose(); $pb1.Dispose(); $psf.Dispose(); $pg.Dispose()
}

# Helper to add GIANT Left/Right Scroll Arrows (< and >) on edges for resistive touch!
function Add-PageArrows([System.Drawing.Bitmap]$bg, [System.Drawing.Bitmap]$preview, [System.Collections.Generic.List[string]]$iniLines, [bool]$isNight, [string]$pageTag, [string]$prevIni, [string]$nextIni) {
    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $arrows = @()
    if ($prevIni -ne '') { $arrows += @{ id='prev'; sym='<'; x=10;  ini=$prevIni } }
    if ($nextIni -ne '') { $arrows += @{ id='next'; sym='>'; x=732; ini=$nextIni } }

    foreach ($ar in $arrows) {
        $ax = $ar.x; $ay = 82; $aw = 58; $ah = 378
        foreach ($st in @('n','p')) {
            $bmp = New-Object System.Drawing.Bitmap($aw, $ah)
            $ag = [System.Drawing.Graphics]::FromImage($bmp)
            $ag.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $ag.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $ag.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$aw,$ah)), (New-Object System.Drawing.Rectangle($ax,$ay,$aw,$ah)), [System.Drawing.GraphicsUnit]::Pixel)

            $p = New-RoundedRectPath 1 1 ($aw-3) ($ah-3) 14
            if ($isNight) {
                $fc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(18, 14, 12) } else { [System.Drawing.Color]::FromArgb(65, 38, 18) }
                $bc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(90, 55, 28) } else { [System.Drawing.Color]::FromArgb(245, 158, 11) }
                $tc = [System.Drawing.Color]::FromArgb(245, 170, 85)
            } else {
                $fc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(24, 34, 52) } else { [System.Drawing.Color]::FromArgb(30, 80, 110) }
                $bc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(65, 88, 122) } else { [System.Drawing.Color]::FromArgb(34, 211, 238) }
                $tc = [System.Drawing.Color]::FromArgb(56, 189, 248)
            }
            $fb = New-Object System.Drawing.SolidBrush($fc); $bp = New-Object System.Drawing.Pen($bc, 1.8)
            $ag.FillPath($fb, $p); $ag.DrawPath($bp, $p); $fb.Dispose(); $bp.Dispose(); $p.Dispose()

            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
            $tf = New-Object System.Drawing.Font('Segoe UI', 28, [System.Drawing.FontStyle]::Bold)
            $tb = New-Object System.Drawing.SolidBrush($tc)
            $ag.DrawString($ar.sym, $tf, $tb, [System.Drawing.RectangleF]::new(0, 0, $aw, $ah), $sf)
            $sf.Dispose(); $tf.Dispose(); $tb.Dispose(); $ag.Dispose()

            Save-Bmp24 $bmp "$v3Assets\arr_${pageTag}_$($ar.id)_${st}.bmp"
            if ($st -eq 'n') { $pg.DrawImage($bmp, $ax, $ay) }
            $bmp.Dispose()
        }
        $iniLines.Add("BITMAPBUTTON")
        $iniLines.Add("x = $ax"); $iniLines.Add("y = $ay"); $iniLines.Add("Width = $aw"); $iniLines.Add("Height = $ah")
        $iniLines.Add("NewIni = $($ar.ini)")
        $iniLines.Add("ShutDownAnimation = NoAnimation")
        $iniLines.Add("BitmapNormal = \SDMMC\ModMenu\v3\assets\arr_${pageTag}_$($ar.id)_n.bmp")
        $iniLines.Add("BitmapPushed = \SDMMC\ModMenu\v3\assets\arr_${pageTag}_$($ar.id)_p.bmp"); $iniLines.Add("")
    }
    $pg.Dispose()
}

# GIANT 2x2 Tile Grid Builder (only 4 huge 314x180 tiles per page — super readable while driving!)
function Build-2x2Page([string]$pageTag, [string]$activeTab, [bool]$isNight, [string]$pageInd, [array]$tiles, [string]$prevIni, [string]$nextIni, [string]$previewName) {
    $bg = New-Object System.Drawing.Bitmap(800, 480)
    $g = [System.Drawing.Graphics]::FromImage($bg)
    $bgRect = New-Object System.Drawing.Rectangle(0, 0, 800, 480)
    if ($isNight) {
        $bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(4, 4, 6))
    } else {
        $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($bgRect, [System.Drawing.Color]::FromArgb(11, 15, 24), [System.Drawing.Color]::FromArgb(20, 29, 46), 45.0)
    }
    $g.FillRectangle($bgBrush, $bgRect); $bgBrush.Dispose(); $g.Dispose()

    $preview = $bg.Clone()
    $iniLines = [System.Collections.Generic.List[string]]::new()
    $iniLines.Add("GLOBALSETTINGS")
    $iniLines.Add("ShowMessage = 0"); $iniLines.Add("QuitOnDoubleClick = no")
    $iniLines.Add("X = 0"); $iniLines.Add("Y = 0"); $iniLines.Add("Width = 800"); $iniLines.Add("Height = 480")
    $iniLines.Add("Arrange = No")
    $iniLines.Add("BackgroundBitmap = \SDMMC\ModMenu\v3\assets\bg_$pageTag.bmp")
    $iniLines.Add("StartUpAnimation = NoAnimation"); $iniLines.Add("ShutDownAnimation = NoAnimation")
    $iniLines.Add("Accelerated = yes"); $iniLines.Add("TopMost = no"); $iniLines.Add("")

    Add-TopNavBar $bg $preview $iniLines $activeTab $isNight $pageTag $pageInd
    Save-Bmp24 $bg "$v3Assets\bg_$pageTag.bmp"
    Add-PageArrows $bg $preview $iniLines $isNight $pageTag $prevIni $nextIni

    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $startX = 80; $startY = 82; $gapX = 16; $gapY = 18
    $tileW = 312; $tileH = 180

    for ($i = 0; $i -lt $tiles.Count; $i++) {
        $t = $tiles[$i]
        $col = $i % 2; $row = [int][Math]::Floor($i / 2)
        $tx = $startX + $col * ($tileW + $gapX)
        $ty = $startY + $row * ($tileH + $gapY)
        $accent = if ($isNight) { [System.Drawing.Color]::FromArgb(235, 130, 35) } else { [System.Drawing.Color]::FromArgb($t.color[0], $t.color[1], $t.color[2]) }
        if ($isNight -and $t.id -eq 'exit') { $accent = [System.Drawing.Color]::FromArgb(220, 75, 75) }

        foreach ($state in @('n', 'p')) {
            $tbmp = New-Object System.Drawing.Bitmap($tileW, $tileH)
            $tg = [System.Drawing.Graphics]::FromImage($tbmp)
            $tg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $tg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $tg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$tileW,$tileH)), (New-Object System.Drawing.Rectangle($tx,$ty,$tileW,$tileH)), [System.Drawing.GraphicsUnit]::Pixel)

            $cardPath = New-RoundedRectPath 1 1 ($tileW - 3) ($tileH - 3) 18
            if ($isNight) {
                $cTop = if ($state -eq 'n') { [System.Drawing.Color]::FromArgb(16, 14, 14) } else { [System.Drawing.Color]::FromArgb(44, 28, 18) }
                $cBot = if ($state -eq 'n') { [System.Drawing.Color]::FromArgb(10, 10, 12) } else { [System.Drawing.Color]::FromArgb(28, 18, 12) }
                $bCol = if ($state -eq 'n') { [System.Drawing.Color]::FromArgb(68, 42, 24) } else { $accent }
            } else {
                $cTop = if ($state -eq 'n') { [System.Drawing.Color]::FromArgb(30, 41, 59) } else { [System.Drawing.Color]::FromArgb(48, 68, 98) }
                $cBot = if ($state -eq 'n') { [System.Drawing.Color]::FromArgb(20, 28, 44) } else { [System.Drawing.Color]::FromArgb(30, 44, 66) }
                $bCol = if ($state -eq 'n') { [System.Drawing.Color]::FromArgb(62, 82, 114) } else { $accent }
            }
            $cBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0,0,$tileW,$tileH)), $cTop, $cBot, 90.0)
            $tg.FillPath($cBrush, $cardPath); $cBrush.Dispose()

            $tg.SetClip($cardPath)
            $topBar = New-Object System.Drawing.SolidBrush($accent)
            $tg.FillRectangle($topBar, 0, 0, $tileW, 5)
            $topBar.Dispose(); $tg.ResetClip()

            $bPen = New-Object System.Drawing.Pen($bCol, 2.0)
            $tg.DrawPath($bPen, $cardPath); $bPen.Dispose(); $cardPath.Dispose()

            # Horizontal layout inside giant 312x180 tile: big icon on left, HUGE bold text on right!
            Draw-TileIcon $tg $t.icon 72 ($tileH / 2.0) 52 $accent

            $tFont = New-Object System.Drawing.Font('Segoe UI', 18.5, [System.Drawing.FontStyle]::Bold)
            $sFont = New-Object System.Drawing.Font('Segoe UI', 12.5, [System.Drawing.FontStyle]::Regular)
            $tBrush = New-Object System.Drawing.SolidBrush($(if ($isNight) { [System.Drawing.Color]::FromArgb(245, 200, 145) } else { [System.Drawing.Color]::FromArgb(248, 250, 255) }))
            $sBrush = New-Object System.Drawing.SolidBrush($(if ($isNight) { [System.Drawing.Color]::FromArgb(165, 115, 75) } else { [System.Drawing.Color]::FromArgb(158, 176, 200) }))

            $tg.DrawString($t.title, $tFont, $tBrush, [System.Drawing.RectangleF]::new(124, 52, 180, 40))
            $tg.DrawString($t.sub,   $sFont, $sBrush, [System.Drawing.RectangleF]::new(124, 96, 180, 32))
            $tFont.Dispose(); $sFont.Dispose(); $tBrush.Dispose(); $sBrush.Dispose(); $tg.Dispose()

            $fname = "btn_${pageTag}_$($t.id)_${state}.bmp"
            Save-Bmp24 $tbmp "$v3Assets\$fname"
            if ($state -eq 'n') { $pg.DrawImage($tbmp, $tx, $ty) }
            $tbmp.Dispose()
        }

        $iniLines.Add("BITMAPBUTTON")
        $iniLines.Add("x = $tx"); $iniLines.Add("y = $ty"); $iniLines.Add("Width = $tileW"); $iniLines.Add("Height = $tileH")
        if ($t.ContainsKey('newIni')) {
            $iniLines.Add("NewIni = $($t.newIni)")
            $iniLines.Add("ShutDownAnimation = NoAnimation")
        } elseif ($t.ContainsKey('quit')) {
            $iniLines.Add("QuitOnExecute = yes")
        } else {
            $iniLines.Add("Command = $($t.cmd)")
        }
        $iniLines.Add("BitmapNormal = \SDMMC\ModMenu\v3\assets\btn_${pageTag}_$($t.id)_n.bmp")
        $iniLines.Add("BitmapPushed = \SDMMC\ModMenu\v3\assets\btn_${pageTag}_$($t.id)_p.bmp"); $iniLines.Add("")
    }

    $pg.Dispose()
    if ($previewName) { $preview.Save("$artDir\$previewName", [System.Drawing.Imaging.ImageFormat]::Png) }
    $preview.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$v3Dir\page_$pageTag.ini" ($iniLines -join "`n")
}

# ==============================================================================
# DRIVE PAGES (2x2 GIANT TILES — PAGE 1/2 & 2/2, BOTH DAY & NIGHT!)
# ==============================================================================
$driveP1 = @(
    @{ id='music';  title='Direct Music';  sub='Play SD Music';   icon='music';  color=@(16, 204, 154); cmd='"\SDMMC\ModMenu\Tools\TCPMP\player.exe" "\SDMMC\ModMenu\music.m3u"' },
    @{ id='speedo'; title='Speedometer';   sub='Live GPS HUD';    icon='speedo'; color=@(34, 211, 238); cmd='\SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe' },
    @{ id='prayer'; title='Prayer Times';  sub='JAKIM e-Solat';   icon='prayer'; color=@(52, 211, 153); cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"' },
    @{ id='media';  title='Media Player';  sub='MP3 & Video';     icon='media';  color=@(251, 146, 60); cmd='\SDMMC\ModMenu\Tools\TCPMP\player.exe' }
)
$driveP2 = @(
    @{ id='clock';  title='Night Clock';   sub='Giant HUD Clock'; icon='clock';  color=@(167, 139, 250); newIni='\SDMMC\ModMenu\v3\page_clock.ini' },
    @{ id='car';    title='Car Guide';     sub='Tires & Fuses';   icon='car';    color=@(251, 191, 36);  newIni='\SDMMC\ModMenu\v3\page_car_1.ini' },
    @{ id='altnav'; title='Alt GPS Slot';  sub='iGO / Papago';    icon='map';    color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_altnav.mscr"' },
    @{ id='exit';   title='Exit Radio';    sub='Factory Audio';   icon='exit';   color=@(248, 113, 113); quit=$true }
)

Build-2x2Page 'drive_day_1'   'drive' $false 'PAGE 1 / 2' $driveP1 '\SDMMC\ModMenu\v3\page_drive_day_2.ini'   '\SDMMC\ModMenu\v3\page_drive_day_2.ini'   'v31_drive_day_1.png'
Build-2x2Page 'drive_day_2'   'drive' $false 'PAGE 2 / 2' $driveP2 '\SDMMC\ModMenu\v3\page_drive_day_1.ini'   '\SDMMC\ModMenu\v3\page_drive_day_1.ini'   'v31_drive_day_2.png'
Build-2x2Page 'drive_night_1' 'drive' $true  'NIGHT 1 / 2' $driveP1 '\SDMMC\ModMenu\v3\page_drive_night_2.ini' '\SDMMC\ModMenu\v3\page_drive_night_2.ini' 'v31_drive_night_1.png'
Build-2x2Page 'drive_night_2' 'drive' $true  'NIGHT 2 / 2' $driveP2 '\SDMMC\ModMenu\v3\page_drive_night_1.ini' '\SDMMC\ModMenu\v3\page_drive_night_1.ini' ''

# ==============================================================================
# TOOLS PAGES (2x2 GIANT TILES — PAGE 1/2 & 2/2)
# ==============================================================================
$toolsP1 = @(
    @{ id='files';   title='File Manager'; sub='Total Cmdr CE';  icon='files';   color=@(251, 191, 36);  cmd='\SDMMC\ModMenu\Tools\TotalCommander\cecmd.exe' },
    @{ id='desktop'; title='WinCE Desk';   sub='Explorer & Cfg'; icon='desktop'; color=@(167, 139, 250); cmd='\Windows\explorer.exe' },
    @{ id='sysinfo'; title='System Info';  sub='RAM & Storage';  icon='sysinfo'; color=@(34, 211, 238);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_sysinfo.mscr"' },
    @{ id='log';     title='Service Log';  sub='Oil & Roadtax';  icon='log';     color=@(16, 204, 154);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' }
)
$toolsP2 = @(
    @{ id='calc';    title='Fuel Calc';    sub='RON95 Trip RM';  icon='calc';    color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"' },
    @{ id='game';    title='Mini Game';    sub='Waiting Game';   icon='game';    color=@(244, 114, 182); cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_game.mscr"' },
    @{ id='media';   title='Media Player'; sub='Browse Files';   icon='media';   color=@(251, 146, 60);  cmd='\SDMMC\ModMenu\Tools\TCPMP\player.exe' },
    @{ id='exit';    title='Exit Radio';   sub='Factory Audio';  icon='exit';    color=@(248, 113, 113); quit=$true }
)
Build-2x2Page 'tools_1' 'tools' $false 'TOOLS 1 / 2' $toolsP1 '\SDMMC\ModMenu\v3\page_tools_2.ini' '\SDMMC\ModMenu\v3\page_tools_2.ini' 'v31_tools_1.png'
Build-2x2Page 'tools_2' 'tools' $false 'TOOLS 2 / 2' $toolsP2 '\SDMMC\ModMenu\v3\page_tools_1.ini' '\SDMMC\ModMenu\v3\page_tools_1.ini' ''

# ==============================================================================
# CAR GUIDE — SEPARATED INTO 3 GIANT SINGLE-CARD VIEWS (1/3, 2/3, 3/3)
# ==============================================================================
function Build-SingleCarCard([string]$pageTag, [string]$pageInd, [string]$cardTitle, [array]$accentRgb, [array]$rows, [string]$prevIni, [string]$nextIni, [hashtable]$actionBtn, [string]$previewName) {
    $bg = New-Object System.Drawing.Bitmap(800, 480)
    $kg = [System.Drawing.Graphics]::FromImage($bg)
    $kg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $kg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0,0,800,480)), [System.Drawing.Color]::FromArgb(11,15,24), [System.Drawing.Color]::FromArgb(20,29,46), 45.0)
    $kg.FillRectangle($bgBrush, 0, 0, 800, 480); $bgBrush.Dispose()

    $acc = [System.Drawing.Color]::FromArgb($accentRgb[0], $accentRgb[1], $accentRgb[2])
    $cx = 82; $cy = 82; $cw = 636; $ch = $(if ($actionBtn) { 300 } else { 378 })
    $cp = New-RoundedRectPath $cx $cy $cw $ch 18
    $fb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, 34, 52))
    $bp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(62, 82, 114), 2.0)
    $kg.FillPath($fb, $cp); $kg.SetClip($cp)
    $ab = New-Object System.Drawing.SolidBrush($acc)
    $kg.FillRectangle($ab, $cx, $cy, $cw, 6)
    $kg.ResetClip(); $kg.DrawPath($bp, $cp)

    $hFont = New-Object System.Drawing.Font('Segoe UI', 20, [System.Drawing.FontStyle]::Bold)
    $kFont = New-Object System.Drawing.Font('Segoe UI', 16, [System.Drawing.FontStyle]::Bold)
    $vFont = New-Object System.Drawing.Font('Segoe UI', 16, [System.Drawing.FontStyle]::Regular)
    $kBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(158, 178, 206))
    $vBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 249, 255))
    $divPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(42, 56, 80), 1)

    $kg.DrawString($cardTitle, $hFont, $ab, ($cx + 24), ($cy + 18))
    $ry = $cy + 68
    $rowStep = [int][Math]::Floor(($ch - 80) / $rows.Count)
    foreach ($r in $rows) {
        $kg.DrawLine($divPen, ($cx + 24), ($ry - 6), ($cx + $cw - 24), ($ry - 6))
        $kg.DrawString($r[0], $kFont, $kBrush, ($cx + 24), $ry)
        $kg.DrawString($r[1], $vFont, $vBrush, ($cx + 250), $ry)
        $ry += $rowStep
    }
    $fb.Dispose(); $bp.Dispose(); $ab.Dispose(); $cp.Dispose()
    $hFont.Dispose(); $kFont.Dispose(); $vFont.Dispose(); $kBrush.Dispose(); $vBrush.Dispose(); $divPen.Dispose()
    $kg.Dispose()

    $prev = $bg.Clone()
    $ini = [System.Collections.Generic.List[string]]::new()
    $ini.Add("GLOBALSETTINGS")
    $ini.Add("ShowMessage = 0"); $ini.Add("QuitOnDoubleClick = no")
    $ini.Add("X = 0"); $ini.Add("Y = 0"); $ini.Add("Width = 800"); $ini.Add("Height = 480")
    $ini.Add("Arrange = No")
    $ini.Add("BackgroundBitmap = \SDMMC\ModMenu\v3\assets\bg_$pageTag.bmp")
    $ini.Add("StartUpAnimation = NoAnimation"); $ini.Add("ShutDownAnimation = NoAnimation")
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = no"); $ini.Add("")

    Add-TopNavBar $bg $prev $ini 'car' $false $pageTag $pageInd
    Save-Bmp24 $bg "$v3Assets\bg_$pageTag.bmp"
    Add-PageArrows $bg $prev $ini $false $pageTag $prevIni $nextIni

    if ($actionBtn) {
        $apg = [System.Drawing.Graphics]::FromImage($prev)
        $bx = 82; $by = 396; $bw = 636; $bh = 64
        foreach ($st in @('n','p')) {
            $bmp = New-Object System.Drawing.Bitmap($bw, $bh)
            $dg = [System.Drawing.Graphics]::FromImage($bmp)
            $dg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $dg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $dg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$bw,$bh)), (New-Object System.Drawing.Rectangle($bx,$by,$bw,$bh)), [System.Drawing.GraphicsUnit]::Pixel)
            $p = New-RoundedRectPath 1 1 ($bw-3) ($bh-3) 14
            $fc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(26, 38, 58) } else { [System.Drawing.Color]::FromArgb(42, 65, 96) }
            $fbr = New-Object System.Drawing.SolidBrush($fc); $bpn = New-Object System.Drawing.Pen($acc, 2.0)
            $dg.FillPath($fbr, $p); $dg.DrawPath($bpn, $p); $fbr.Dispose(); $bpn.Dispose(); $p.Dispose()
            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
            $tf = New-Object System.Drawing.Font('Segoe UI', 15, [System.Drawing.FontStyle]::Bold)
            $tbr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 249, 255))
            $dg.DrawString($actionBtn.label, $tf, $tbr, [System.Drawing.RectangleF]::new(0,0,$bw,$bh), $sf)
            $sf.Dispose(); $tf.Dispose(); $tbr.Dispose(); $dg.Dispose()
            Save-Bmp24 $bmp "$v3Assets\caract_${pageTag}_${st}.bmp"
            if ($st -eq 'n') { $apg.DrawImage($bmp, $bx, $by) }
            $bmp.Dispose()
        }
        $apg.Dispose()
        $ini.Add("BITMAPBUTTON")
        $ini.Add("x = $bx"); $ini.Add("y = $by"); $ini.Add("Width = $bw"); $ini.Add("Height = $bh")
        $ini.Add("Command = $($actionBtn.cmd)"); $ini.Add("QuitOnExecute = no")
        $ini.Add("BitmapNormal = \SDMMC\ModMenu\v3\assets\caract_${pageTag}_n.bmp")
        $ini.Add("BitmapPushed = \SDMMC\ModMenu\v3\assets\caract_${pageTag}_p.bmp"); $ini.Add("")
    }

    if ($previewName) { $prev.Save("$artDir\$previewName", [System.Drawing.Imaging.ImageFormat]::Png) }
    $prev.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$v3Dir\page_$pageTag.ini" ($ini -join "`n")
}

Build-SingleCarCard 'car_1' 'CAR 1 / 3' 'TIRES, BATTERY & WIPERS' @(34,211,238) @(
    @('Tyre Size',    '175/65 R14 82S  (Up: 185/55 R15)'),
    @('Rim / PCD',    '14" x 5J  |  4x100  |  CB 54.1mm'),
    @('Tyre Pressure','220 kPa (32 PSI)  Front / Rear / Spare'),
    @('Battery',      'NS40ZL / 38B20L (Small Pole)'),
    @('Wiper Blades', '20" Driver  /  16" Pass  /  12" Rear'),
    @('Headlights',   'H4 (Standard)  /  H11 (SE)')
) '\SDMMC\ModMenu\v3\page_car_3.ini' '\SDMMC\ModMenu\v3\page_car_2.ini' $null 'v31_car_1_tires.png'

Build-SingleCarCard 'car_2' 'CAR 2 / 3' 'FLUIDS & SERVICE INTERVALS' @(16,204,154) @(
    @('Next Service', '193,344 km  (Engine Oil)'),
    @('Engine Oil',   '0W-20 / 5W-30  (3.1L - 3.5L)'),
    @('ATF Fluid',    'Perodua D3-SP  (Every 40,000 km)'),
    @('Spark Plugs',  'Every 20,000 - 40,000 km'),
    @('Coolant / Tank','LLC (40,000 km)  |  40L RON95')
) '\SDMMC\ModMenu\v3\page_car_1.ini' '\SDMMC\ModMenu\v3\page_car_3.ini' @{ label='OPEN MY SERVICE LOG'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' } 'v31_car_2_fluids.png'

Build-SingleCarCard 'car_3' 'CAR 3 / 3' 'KEY FUSES & MALAYSIA SOS' @(251,191,36) @(
    @('Audio / 12V',     '15A ACC   |   Headlights: 15A'),
    @('Horn / Wipers',   '10A Horn  |   20A Front Wipers'),
    @('A/C / Fuel Pump', '30A Blower  |  15A EFI Fuel'),
    @('MERS Emergency',  '999   (Police / Ambulance / Bomba)'),
    @('PLUS / Perodua',  '1800-88-0000  |  1800-88-5555')
) '\SDMMC\ModMenu\v3\page_car_2.ini' '\SDMMC\ModMenu\v3\page_car_1.ini' @{ label='OPEN RON95 FUEL CALCULATOR'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"' } 'v31_car_3_fuses.png'

# ==============================================================================
# GIANT NIGHT CLOCK PAGE (with updated 64px top bar)
# ==============================================================================
$cBg = New-Object System.Drawing.Bitmap(800, 480)
$cg = [System.Drawing.Graphics]::FromImage($cBg)
$cg.Clear([System.Drawing.Color]::FromArgb(4, 4, 6))
$lp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(65, 245, 130, 32), 1.5)
$cg.DrawLine($lp, 26, 376, 774, 376); $lp.Dispose(); $cg.Dispose()

$cPrev = $cBg.Clone()
$cIni = [System.Collections.Generic.List[string]]::new()
$cIni.Add("GLOBALSETTINGS")
$cIni.Add("ShowMessage = 0"); $cIni.Add("QuitOnDoubleClick = no")
$cIni.Add("X = 0"); $cIni.Add("Y = 0"); $cIni.Add("Width = 800"); $cIni.Add("Height = 480")
$cIni.Add("Arrange = No")
$cIni.Add("BackgroundBitmap = \SDMMC\ModMenu\v3\assets\bg_clock.bmp")
$cIni.Add("StartUpAnimation = NoAnimation"); $cIni.Add("ShutDownAnimation = NoAnimation")
$cIni.Add("Accelerated = yes"); $cIni.Add("TopMost = no"); $cIni.Add("")

Add-TopNavBar $cBg $cPrev $cIni 'clock' $true 'clock' 'NIGHT HUD'
Save-Bmp24 $cBg "$v3Assets\bg_clock.bmp"

$cIni.Add("TIME")
$cIni.Add("x = 200"); $cIni.Add("y = 98"); $cIni.Add("Interval = 1000"); $cIni.Add("Format = HH:mm")
$cIni.Add("Color = F5B971"); $cIni.Add("Size = 152"); $cIni.Add("Weight = 700"); $cIni.Add("CreateFont"); $cIni.Add("")
$cIni.Add("DATE")
$cIni.Add("x = 220"); $cIni.Add("y = 285"); $cIni.Add("Format = dddd, dd MMMM yyyy")
$cIni.Add("Color = B47A40"); $cIni.Add("Size = 28"); $cIni.Add("Weight = 400"); $cIni.Add("CreateFont"); $cIni.Add("")

$dockBtns = @(
    @{ id='prayer'; label='PRAYER TIMES'; x=26;  w=178; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"' },
    @{ id='music';  label='DIRECT MUSIC'; x=216; w=178; cmd='"\SDMMC\ModMenu\Tools\TCPMP\player.exe" "\SDMMC\ModMenu\music.m3u"' },
    @{ id='speedo'; label='SPEEDOMETER';  x=406; w=178; cmd='\SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe' },
    @{ id='back';   label='BACK TO DRIVE';x=596; w=178; newIni='\SDMMC\ModMenu\v3\page_drive_day_1.ini' }
)
foreach ($db in $dockBtns) {
    foreach ($st in @('n','p')) {
        $bmp = New-Object System.Drawing.Bitmap($db.w, 66)
        $dg = [System.Drawing.Graphics]::FromImage($bmp)
        $dg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $dg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $dg.Clear([System.Drawing.Color]::FromArgb(4, 4, 6))
        $p = New-RoundedRectPath 1 1 ($db.w-3) 63 14
        $fc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(18, 15, 14) } else { [System.Drawing.Color]::FromArgb(52, 32, 18) }
        $bc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(80, 50, 26) } else { [System.Drawing.Color]::FromArgb(245, 158, 11) }
        $fb = New-Object System.Drawing.SolidBrush($fc); $bp = New-Object System.Drawing.Pen($bc, 1.8)
        $dg.FillPath($fb, $p); $dg.DrawPath($bp, $p); $fb.Dispose(); $bp.Dispose(); $p.Dispose()
        $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $tf = New-Object System.Drawing.Font('Segoe UI', 12, [System.Drawing.FontStyle]::Bold)
        $tb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 195, 130))
        $dg.DrawString($db.label, $tf, $tb, [System.Drawing.RectangleF]::new(0,0,$db.w,66), $sf)
        $sf.Dispose(); $tf.Dispose(); $tb.Dispose(); $dg.Dispose()
        Save-Bmp24 $bmp "$v3Assets\dock_$($db.id)_${st}.bmp"
        $bmp.Dispose()
    }
    $cIni.Add("BITMAPBUTTON")
    $cIni.Add("x = $($db.x)"); $cIni.Add("y = 394"); $cIni.Add("Width = $($db.w)"); $cIni.Add("Height = 66")
    if ($db.ContainsKey('newIni')) {
        $cIni.Add("NewIni = $($db.newIni)")
        $cIni.Add("ShutDownAnimation = NoAnimation")
    } else {
        $cIni.Add("Command = $($db.cmd)")
    }
    $cIni.Add("BitmapNormal = \SDMMC\ModMenu\v3\assets\dock_$($db.id)_n.bmp")
    $cIni.Add("BitmapPushed = \SDMMC\ModMenu\v3\assets\dock_$($db.id)_p.bmp"); $cIni.Add("")
}
$cPrev.Dispose(); $cBg.Dispose()
Write-UnicodeFile "$v3Dir\page_clock.ini" ($cIni -join "`n")

Write-Output "Myvi Car OS v3.1 (Large-Print 2x2 Paged) build complete!"
Get-ChildItem $v3Dir -Recurse | Measure-Object -Property Length -Sum | Format-Table Count, Sum -AutoSize
