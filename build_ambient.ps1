$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$base = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$prayerSrc = "$base\prayer_data"
$stageMod = "$base\stage\ModMenu"
$assetsDir = "$stageMod\assets"
$ambientDir = "$stageMod\Ambient"

New-Item -ItemType Directory -Force -Path $ambientDir | Out-Null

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
function Save-Bmp16([System.Drawing.Bitmap]$bmp, [string]$path) {
    $bmp16 = New-Object System.Drawing.Bitmap($bmp.Width, $bmp.Height, [System.Drawing.Imaging.PixelFormat]::Format16bppRgb565)
    $g = [System.Drawing.Graphics]::FromImage($bmp16)
    $g.DrawImage($bmp, 0, 0, $bmp.Width, $bmp.Height)
    $g.Dispose()
    $bmp16.Save($path, [System.Drawing.Imaging.ImageFormat]::Bmp)
    $bmp16.Dispose()
}

# 1. Render ULTRA HIGH-CONTRAST DAYLIGHT-READABLE Ambient Screensaver (800x480)
# Pure black background + bright crisp card borders + HUGE bold white fonts (21:1 contrast)
$W = 800; $H = 480
$bg = New-Object System.Drawing.Bitmap($W, $H)
$g = [System.Drawing.Graphics]::FromImage($bg)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

# Pure jet-black canvas for maximum TFT contrast in bright sunlight & zero glare at night
$g.Clear([System.Drawing.Color]::FromArgb(0, 0, 0))

# Top header separator line (bright cyan)
$divPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(0, 230, 255), 2.5)
$g.DrawLine($divPen, 20, 68, $W - 20, 68)
$divPen.Dispose()

# Top-left high-contrast brand header
$dotBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(0, 255, 160))
$g.FillEllipse($dotBrush, 24, 27, 14, 14)
$dotBrush.Dispose()

$brandFont = New-Object System.Drawing.Font('Segoe UI', 16, [System.Drawing.FontStyle]::Bold)
$brandBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 255, 255))
$g.DrawString('MYVI LAGI BEST  •  SOLAT', $brandFont, $brandBrush, 48, 18)
$brandFont.Dispose(); $brandBrush.Dispose()

# Bottom 5 High-Contrast Prayer Time Cards (Subuh, Zohor, Asar, Maghrib, Isyak)
$cardPadX = 16; $cardGap = 10; $cardY = 318; $cardH = 146
$cardW = [int][Math]::Floor(($W - 2 * $cardPadX - 4 * $cardGap) / 5) # 145px each
$prayers = @(
    @{ name='SUBUH';   accent=@(0, 255, 160) },
    @{ name='ZOHOR';   accent=@(255, 230, 0) },
    @{ name='ASAR';    accent=@(255, 155, 25) },
    @{ name='MAGHRIB'; accent=@(255, 95, 165) },
    @{ name='ISYAK';   accent=@(120, 175, 255) }
)

$lblFont = New-Object System.Drawing.Font('Segoe UI', 13.5, [System.Drawing.FontStyle]::Bold)
$sfCenter = New-Object System.Drawing.StringFormat; $sfCenter.Alignment = [System.Drawing.StringAlignment]::Center

for ($i = 0; $i -lt 5; $i++) {
    $cx = $cardPadX + $i * ($cardW + $cardGap)
    $acc = [System.Drawing.Color]::FromArgb($prayers[$i].accent[0], $prayers[$i].accent[1], $prayers[$i].accent[2])
    $cp = New-RoundedRectPath $cx $cardY $cardW $cardH 14

    # High-contrast dark charcoal card fill
    $cb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(20, 26, 36))
    $g.FillPath($cb, $cp); $cb.Dispose()

    # Thick bright top accent bar
    $g.SetClip($cp)
    $ab = New-Object System.Drawing.SolidBrush($acc)
    $g.FillRectangle($ab, $cx, $cardY, $cardW, 7)
    $ab.Dispose()
    $g.ResetClip()

    # Crisp bright border for sunlight separation
    $bp = New-Object System.Drawing.Pen($acc, 2.2)
    $g.DrawPath($bp, $cp); $bp.Dispose()
    $cp.Dispose()

    $lb = New-Object System.Drawing.SolidBrush($acc)
    $g.DrawString($prayers[$i].name, $lblFont, $lb, [System.Drawing.RectangleF]::new($cx, $cardY + 20, $cardW, 28), $sfCenter)
    $lb.Dispose()
}
$lblFont.Dispose(); $sfCenter.Dispose()
$g.Dispose()

Save-Bmp16 $bg "$assetsDir\ambient_bg_800x480.bmp"

# Helper for bright, bold high-contrast top-right pill buttons
function Make-PillButton([string]$id, [string]$label, [int]$bx, [int]$by, [int]$bw, [int]$bh, [int[]]$rgb) {
    $acc = [System.Drawing.Color]::FromArgb($rgb[0], $rgb[1], $rgb[2])
    foreach ($state in @('normal', 'pushed')) {
        $pb = New-Object System.Drawing.Bitmap($bw, $bh)
        $pg = [System.Drawing.Graphics]::FromImage($pb)
        $pg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $pg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

        $pg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$bw,$bh)), (New-Object System.Drawing.Rectangle($bx,$by,$bw,$bh)), [System.Drawing.GraphicsUnit]::Pixel)

        $path = New-RoundedRectPath 2 2 ($bw - 5) ($bh - 5) ($bh / 2 - 3)
        if ($state -eq 'normal') {
            $fill = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, 34, 48))
            $pen = New-Object System.Drawing.Pen($acc, 2.6)
        } else {
            $fill = New-Object System.Drawing.SolidBrush($acc)
            $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 2.6)
        }
        $pg.FillPath($fill, $path)
        $pg.DrawPath($pen, $path)
        $fill.Dispose(); $pen.Dispose(); $path.Dispose()

        $f = New-Object System.Drawing.Font('Segoe UI', 13, [System.Drawing.FontStyle]::Bold)
        $sf = New-Object System.Drawing.StringFormat
        $sf.Alignment = [System.Drawing.StringAlignment]::Center
        $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $tb = New-Object System.Drawing.SolidBrush($(if ($state -eq 'normal') { [System.Drawing.Color]::White } else { [System.Drawing.Color]::Black }))
        $pg.DrawString($label, $f, $tb, [System.Drawing.RectangleF]::new(0, 0, $bw, $bh), $sf)
        $f.Dispose(); $sf.Dispose(); $tb.Dispose(); $pg.Dispose()

        Save-Bmp16 $pb "$assetsDir\amb_${id}_${state}.bmp"
        $pb.Dispose()
    }
}

# Top-right pills: GPS, RADIO, ZONE (bigger & brighter!)
Make-PillButton 'gps'   'GPS'   468 13 94 44 @(0, 230, 255)
Make-PillButton 'radio' 'RADIO' 572 13 108 44 @(255, 165, 0)
Make-PillButton 'zone'  'ZONE'  690 13 92 44 @(0, 255, 160)

# Top-left brand tap -> opens 8-tile Apps Dashboard
$hdrW = 420; $hdrH = 64
$hdrBmp = New-Object System.Drawing.Bitmap($hdrW, $hdrH)
$hg = [System.Drawing.Graphics]::FromImage($hdrBmp)
$hg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$hdrW,$hdrH)), (New-Object System.Drawing.Rectangle(0,0,$hdrW,$hdrH)), [System.Drawing.GraphicsUnit]::Pixel)
$hg.Dispose()
Save-Bmp16 $hdrBmp "$assetsDir\amb_hdr_apps.bmp"
$hdrBmp.Dispose()

# Preview PNG showing huge high-contrast fonts
$prev = $bg.Clone()
$pg = [System.Drawing.Graphics]::FromImage($prev)
$pg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$pg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
foreach ($b in @(@('gps',468,13), @('radio',572,13), @('zone',690,13))) {
    $ib = [System.Drawing.Bitmap]::FromFile("$assetsDir\amb_$($b[0])_normal.bmp")
    $pg.DrawImage($ib, $b[1], $b[2]); $ib.Dispose()
}
$cf = New-Object System.Drawing.Font('Segoe UI', 96, [System.Drawing.FontStyle]::Bold)
$df = New-Object System.Drawing.Font('Segoe UI', 24, [System.Drawing.FontStyle]::Bold)
$zf = New-Object System.Drawing.Font('Segoe UI', 16, [System.Drawing.FontStyle]::Bold)
$tf = New-Object System.Drawing.Font('Segoe UI', 33, [System.Drawing.FontStyle]::Bold)
$wb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$cb2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(220, 240, 255))
$eb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(0, 255, 160))
$sfC = New-Object System.Drawing.StringFormat; $sfC.Alignment = [System.Drawing.StringAlignment]::Center

$pg.DrawString('11:30', $cf, $wb, 22, 68)
$pg.DrawString('Monday, 30 Nov 2026', $df, $cb2, 32, 224)
$pg.DrawString('JHR04 MUAR  •  HIJRI 1448-06-20  •  SYURUK 07:03', $zf, $eb, 32, 270)

$sampleTimes = @('05:44','12:55','16:18','18:54','20:10')
for ($i = 0; $i -lt 5; $i++) {
    $cx = $cardPadX + $i * ($cardW + $cardGap)
    $pg.DrawString($sampleTimes[$i], $tf, $wb, [System.Drawing.RectangleF]::new($cx, $cardY + 62, $cardW, 60), $sfC)
}
$cf.Dispose(); $df.Dispose(); $zf.Dispose(); $tf.Dispose(); $wb.Dispose(); $cb2.Dispose(); $eb.Dispose(); $sfC.Dispose()
$pg.Dispose()
$prev.Save("$base\ambient_highcontrast_preview_800x480.png", [System.Drawing.Imaging.ImageFormat]::Png)
$prev.Dispose()
$bg.Dispose()

# 2. Regenerate 365 daily UTF-16 LE BOM INI files for all 14 JAKIM zones with HUGE HIGH-CONTRAST FONTS
$zoneNames = @{
    'JHR04'='JHR04 MUAR / BATU PAHAT'; 'JHR02'='JHR02 JOHOR BAHRU'; 'MLK01'='MLK01 MELAKA';
    'NGS02'='NGS02 SEREMBAN'; 'WLY01'='WLY01 KUALA LUMPUR'; 'SGR01'='SGR01 SELANGOR';
    'PRK02'='PRK02 IPOH'; 'PNG01'='PNG01 PULAU PINANG'; 'PHG02'='PHG02 KUANTAN';
    'KTN01'='KTN01 KOTA BHARU'; 'TRG01'='TRG01 K. TERENGGANU'; 'KDH01'='KDH01 ALOR SETAR';
    'SBH07'='SBH07 KOTA KINABALU'; 'SWK08'='SWK08 KUCHING'
}

$totalInis = 0
foreach ($z in $zoneNames.Keys) {
    $zOut = "$ambientDir\$z"
    New-Item -ItemType Directory -Force -Path $zOut | Out-Null
    $zLabel = $zoneNames[$z]
    $lines = Get-Content "$prayerSrc\$z.ini"
    foreach ($ln in $lines) {
        if ($ln -notmatch '^(\d\d-\d\d)=(.+)$') { continue }
        $mmdd = $Matches[1]
        $p = $Matches[2] -split '\|'
        $hijri = $p[0]; $fajr = $p[2]; $syuruk = $p[3]; $dhuhr = $p[4]; $asr = $p[5]; $maghrib = $p[6]; $isha = $p[7]
        $tVals = @($fajr, $dhuhr, $asr, $maghrib, $isha)

        $sbIni = New-Object System.Text.StringBuilder
        [void]$sbIni.AppendLine("GLOBALSETTINGS")
        [void]$sbIni.AppendLine("ShowMessage = 0")
        [void]$sbIni.AppendLine("QuitOnDoubleClick = no")
        [void]$sbIni.AppendLine("X = 0")
        [void]$sbIni.AppendLine("Y = 0")
        [void]$sbIni.AppendLine("Width = 800")
        [void]$sbIni.AppendLine("Height = 480")
        [void]$sbIni.AppendLine("Arrange = No")
        [void]$sbIni.AppendLine("BackgroundBitmap = \SDMMC\ModMenu\assets\ambient_bg_800x480.bmp")
        [void]$sbIni.AppendLine("StartUpAnimation = NoAnimation")
        [void]$sbIni.AppendLine("ShutDownAnimation = NoAnimation")
        [void]$sbIni.AppendLine("Accelerated = yes")
        [void]$sbIni.AppendLine("TopMost = no")
        [void]$sbIni.AppendLine("")

        # HUGE Daylight-Readable Digital Clock (124px pure white bold)
        [void]$sbIni.AppendLine("TIME")
        [void]$sbIni.AppendLine("x = 28")
        [void]$sbIni.AppendLine("y = 76")
        [void]$sbIni.AppendLine("Interval = 1000")
        [void]$sbIni.AppendLine("Format = HH:mm")
        [void]$sbIni.AppendLine("Color = FFFFFF")
        [void]$sbIni.AppendLine("Size = 124")
        [void]$sbIni.AppendLine("Weight = 700")
        [void]$sbIni.AppendLine("CreateFont")
        [void]$sbIni.AppendLine("")

        # Bright Bold Date (32px)
        [void]$sbIni.AppendLine("DATE")
        [void]$sbIni.AppendLine("x = 32")
        [void]$sbIni.AppendLine("y = 222")
        [void]$sbIni.AppendLine("Format = dd MMMM yyyy")
        [void]$sbIni.AppendLine("Color = DCF0FF")
        [void]$sbIni.AppendLine("Size = 32")
        [void]$sbIni.AppendLine("Weight = 700")
        [void]$sbIni.AppendLine("CreateFont")
        [void]$sbIni.AppendLine("")

        # Bright Neon-Mint Zone + Hijri + Syuruk (23px bold)
        [void]$sbIni.AppendLine("TEXT")
        [void]$sbIni.AppendLine("x = 32")
        [void]$sbIni.AppendLine("y = 268")
        [void]$sbIni.AppendLine("Text = $zLabel  |  HIJRI $hijri  |  SYURUK $syuruk")
        [void]$sbIni.AppendLine("Color = 00FFA0")
        [void]$sbIni.AppendLine("Size = 23")
        [void]$sbIni.AppendLine("Weight = 700")
        [void]$sbIni.AppendLine("CreateFont")
        [void]$sbIni.AppendLine("")

        # HUGE Pure White Bold Prayer Times inside the 5 bottom cards (44px bold!)
        for ($i = 0; $i -lt 5; $i++) {
            $tx = $cardPadX + $i * ($cardW + $cardGap) + 18
            [void]$sbIni.AppendLine("TEXT")
            [void]$sbIni.AppendLine("x = $tx")
            [void]$sbIni.AppendLine("y = 382")
            [void]$sbIni.AppendLine("Text = $($tVals[$i])")
            [void]$sbIni.AppendLine("Color = FFFFFF")
            [void]$sbIni.AppendLine("Size = 44")
            [void]$sbIni.AppendLine("Weight = 700")
            [void]$sbIni.AppendLine("CreateFont")
            [void]$sbIni.AppendLine("")
        }

        # Top-left brand tap -> 8-tile Apps Dashboard
        [void]$sbIni.AppendLine("BITMAPBUTTON")
        [void]$sbIni.AppendLine("x = 0")
        [void]$sbIni.AppendLine("y = 0")
        [void]$sbIni.AppendLine("Width = 420")
        [void]$sbIni.AppendLine("Height = 64")
        [void]$sbIni.AppendLine("Command = \SDMMC\ModMenu\Tools\Scripts\launch_apps.exe")
        [void]$sbIni.AppendLine("QuitOnExecute = no")
        [void]$sbIni.AppendLine("BitmapNormal = \SDMMC\ModMenu\assets\amb_hdr_apps.bmp")
        [void]$sbIni.AppendLine("BitmapPushed = \SDMMC\ModMenu\assets\amb_hdr_apps.bmp")
        [void]$sbIni.AppendLine("")

        # Top-right GPS pill
        [void]$sbIni.AppendLine("BITMAPBUTTON")
        [void]$sbIni.AppendLine("x = 468")
        [void]$sbIni.AppendLine("y = 13")
        [void]$sbIni.AppendLine("Width = 94")
        [void]$sbIni.AppendLine("Height = 44")
        [void]$sbIni.AppendLine("Command = \SDMMC\ModMenu\Tools\Scripts\launch_lokatoo.exe")
        [void]$sbIni.AppendLine("QuitOnExecute = no")
        [void]$sbIni.AppendLine("BitmapNormal = \SDMMC\ModMenu\assets\amb_gps_normal.bmp")
        [void]$sbIni.AppendLine("BitmapPushed = \SDMMC\ModMenu\assets\amb_gps_pushed.bmp")
        [void]$sbIni.AppendLine("")

        # Top-right RADIO pill
        [void]$sbIni.AppendLine("BITMAPBUTTON")
        [void]$sbIni.AppendLine("x = 572")
        [void]$sbIni.AppendLine("y = 13")
        [void]$sbIni.AppendLine("Width = 108")
        [void]$sbIni.AppendLine("Height = 44")
        [void]$sbIni.AppendLine("Command = \SDMMC\ModMenu\Tools\Scripts\launch_exit.exe")
        [void]$sbIni.AppendLine("QuitOnExecute = no")
        [void]$sbIni.AppendLine("BitmapNormal = \SDMMC\ModMenu\assets\amb_radio_normal.bmp")
        [void]$sbIni.AppendLine("BitmapPushed = \SDMMC\ModMenu\assets\amb_radio_pushed.bmp")
        [void]$sbIni.AppendLine("")

        # Top-right ZONE pill
        [void]$sbIni.AppendLine("BITMAPBUTTON")
        [void]$sbIni.AppendLine("x = 690")
        [void]$sbIni.AppendLine("y = 13")
        [void]$sbIni.AppendLine("Width = 92")
        [void]$sbIni.AppendLine("Height = 44")
        [void]$sbIni.AppendLine("Command = \SDMMC\ModMenu\Tools\Scripts\launch_prayer.exe")
        [void]$sbIni.AppendLine("QuitOnExecute = no")
        [void]$sbIni.AppendLine("BitmapNormal = \SDMMC\ModMenu\assets\amb_zone_normal.bmp")
        [void]$sbIni.AppendLine("BitmapPushed = \SDMMC\ModMenu\assets\amb_zone_pushed.bmp")
        [void]$sbIni.AppendLine("")

        Write-UnicodeFile "$zOut\$mmdd.ini" $sbIni.ToString()
        $totalInis++
    }
}

# Refresh pre-seeded ambient_live.ini to today (11-30)
Copy-Item "$ambientDir\JHR04\11-30.ini" "$ambientDir\ambient_live.ini" -Force
Write-Output "High-contrast Ambient Screensaver built! Generated $totalInis daily Unicode INIs."
