$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$base       = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$artDir     = 'C:\Users\iddy9\.gemini\antigravity\brain\546adace-6639-4e89-b954-c9d7b509885c'
$masjidDir  = "$base\masjid_photos"
$prayerSrc  = "$base\prayer_data"
$weatherSrc = "$base\weather_data"
$stageDir   = "$base\stage_v32"
$bulooOut   = "$stageDir\Buloo"
$assetsOut  = "$bulooOut\v3assets"
$weatherOut = "$stageDir\ModMenu\Weather"
$scriptsOut = "$stageDir\ModMenu\Tools\Scripts"

if (Test-Path $stageDir) { Remove-Item $stageDir -Recurse -Force }
foreach ($d in @($bulooOut, $assetsOut, $weatherOut, $scriptsOut)) {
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
function Draw-ImageCover([System.Drawing.Graphics]$g, [System.Drawing.Image]$img, [int]$dstW, [int]$dstH, [float]$yBias = 0.5) {
    $srcRatio = $img.Width / [double]$img.Height
    $dstRatio = $dstW / [double]$dstH
    if ($srcRatio -gt $dstRatio) {
        $cropH = $img.Height
        $cropW = [int][Math]::Round($cropH * $dstRatio)
        $srcX = [int][Math]::Round(($img.Width - $cropW) / 2.0)
        $srcY = 0
    } else {
        $cropW = $img.Width
        $cropH = [int][Math]::Round($cropW / $dstRatio)
        $srcX = 0
        $srcY = [int][Math]::Round(($img.Height - $cropH) * $yBias)
    }
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawImage($img, (New-Object System.Drawing.Rectangle(0, 0, $dstW, $dstH)), (New-Object System.Drawing.Rectangle($srcX, $srcY, $cropW, $cropH)), [System.Drawing.GraphicsUnit]::Pixel)
}

function Get-WmoSummary([int]$code) {
    switch ($code) {
        0 { return 'Clear Sky' }
        1 { return 'Mainly Clear' }
        2 { return 'Partly Cloudy' }
        3 { return 'Overcast' }
        45 { return 'Foggy' }
        48 { return 'Foggy' }
        51 { return 'Light Drizzle' }
        53 { return 'Drizzle' }
        55 { return 'Heavy Drizzle' }
        61 { return 'Light Rain' }
        63 { return 'Rain' }
        65 { return 'Heavy Rain' }
        80 { return 'Rain Showers' }
        81 { return 'Mod Showers' }
        82 { return 'Heavy Showers' }
        95 { return 'Thunderstorm' }
        96 { return 'T-Storm + Hail' }
        99 { return 'Heavy T-Storm' }
        default { return 'Tropical Cloud' }
    }
}

# ==============================================================================
# 1. BUILD WEATHER DATA (Open-Meteo 7-day Muar forecast + 12-month Malaysia Climate)
# ==============================================================================
$wJsonPath = "$weatherSrc\muar_forecast.json"
$wTodayCond = 'Thunderstorm'
$wTodayMin  = '24'
$wTodayMax  = '30'
$wTodayRain = '100%'
$wTodayDate = (Get-Date).ToString('yyyy-MM-dd')
$forecastLines = [System.Collections.Generic.List[string]]::new()

if (Test-Path $wJsonPath) {
    $wj = Get-Content $wJsonPath -Raw | ConvertFrom-Json
    for ($i = 0; $i -lt $wj.daily.time.Count; $i++) {
        $dt = $wj.daily.time[$i]
        $cond = Get-WmoSummary ([int]$wj.daily.weathercode[$i])
        $tmin = [int][Math]::Round([double]$wj.daily.temperature_2m_min[$i])
        $tmax = [int][Math]::Round([double]$wj.daily.temperature_2m_max[$i])
        $rpct = [int]$wj.daily.precipitation_probability_max[$i]
        $forecastLines.Add("$dt=$cond|$tmin|$tmax|$rpct%")
        if ($i -eq 0) {
            $wTodayDate = $dt
            $wTodayCond = $cond
            $wTodayMin  = "$tmin"
            $wTodayMax  = "$tmax"
            $wTodayRain = "$rpct%"
        }
    }
}

$weatherIni = @"
[Meta]
City=Muar, Johor (JHR04)
Updated=$wTodayDate
Season=NE Monsoon (Nov-Mar)

[Forecast]
$($forecastLines -join "`n")

[Climate]
01=NE Monsoon|23-31C|High Rain|Wet roads common in afternoon/evening. Check wipers & tyre tread.
02=Late NE Monsoon|24-32C|Moderate Rain|Warm mornings, isolated afternoon showers.
03=Transition|24-33C|Moderate Rain|Warm days with brief late-day thunderstorms.
04=Inter-Monsoon|24-33C|High T-Storm|Sudden heavy afternoon thunderstorms & flash-flood risk.
05=Inter-Monsoon|25-33C|High T-Storm|Humid & warm; watch for sudden downpours on PLUS highway.
06=SW Monsoon|24-33C|Low-Med Rain|Drier season, hot midday sun. Good highway visibility.
07=SW Monsoon|24-32C|Low-Med Rain|Generally dry & breezy; occasional morning coastal showers.
08=SW Monsoon|24-32C|Low-Med Rain|Warm with occasional haze or brief squalls.
09=Late SW Monsoon|24-32C|Moderate Rain|Increasing afternoon showers toward end of month.
10=Inter-Monsoon|24-32C|High T-Storm|Frequent evening thunderstorms & slippery roads.
11=NE Monsoon|24-31C|High Rain|Peak wet season starts; keep headlights on in heavy rain.
12=Peak NE Monsoon|23-30C|Very High Rain|Heavy monsoon showers & ponding risk. Drive cautiously.

[Regions]
Johor=Johor / Muar: 24-31C | NE Monsoon wettest Nov-Jan. Watch ponding on PLUS South.
Melaka=Melaka / N.Sembilan: 24-32C | Afternoon coastal squalls & warm humid mornings.
KL=KL / Selangor: 24-33C | Frequent late-afternoon thunderstorms (4PM-7PM); flash flood alert.
North=Perak / Penang / Kedah: 24-33C | Drier Dec-Feb; heavy inter-monsoon rain Apr-May & Oct.
East=Pahang / Terengganu / Kelantan: 23-30C | Heavy NE Monsoon rain Nov-Jan; flood watch on coastal roads.
Borneo=Sabah / Sarawak: 24-32C | Tropical showers year-round; heaviest Nov-Feb in Sarawak.
"@
Write-AsciiFile "$weatherOut\weather.ini" $weatherIni

# 1-click PC Weather Updater inside Weather folder
$fetchWeatherPs1 = @'
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$wUrl = 'https://api.open-meteo.com/v1/forecast?latitude=2.0442&longitude=102.5689&daily=weathercode,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=Asia%2FKuala_Lumpur&forecast_days=7'
$w = Invoke-RestMethod -Uri $wUrl -TimeoutSec 20
function Wmo([int]$c) {
    switch ($c) { 0{'Clear Sky'} 1{'Mainly Clear'} 2{'Partly Cloudy'} 3{'Overcast'} 45{'Foggy'} 48{'Foggy'} 51{'Light Drizzle'} 53{'Drizzle'} 55{'Heavy Drizzle'} 61{'Light Rain'} 63{'Rain'} 65{'Heavy Rain'} 80{'Rain Showers'} 81{'Mod Showers'} 82{'Heavy Showers'} 95{'Thunderstorm'} 96{'T-Storm'} 99{'Heavy T-Storm'} default{'Tropical Cloud'} }
}
$iniPath = Join-Path $here 'weather.ini'
$txt = Get-Content $iniPath -Raw
$newLines = @()
for ($i = 0; $i -lt $w.daily.time.Count; $i++) {
    $newLines += "$($w.daily.time[$i])=$(Wmo $w.daily.weathercode[$i])|$([int][Math]::Round($w.daily.temperature_2m_min[$i]))|$([int][Math]::Round($w.daily.temperature_2m_max[$i]))|$($w.daily.precipitation_probability_max[$i])%"
}
$block = "[Forecast]`r`n" + ($newLines -join "`r`n") + "`r`n"
$txt = [regex]::Replace($txt, '(?s)\[Forecast\].*?(?=\r?\n\[Climate\])', $block.TrimEnd())
$txt = [regex]::Replace($txt, 'Updated=.*', "Updated=$($w.daily.time[0])")
[IO.File]::WriteAllText($iniPath, $txt, [Text.Encoding]::ASCII)
Write-Output "Updated Muar 7-day forecast ($($w.daily.time[0]) .. $($w.daily.time[-1]))!"
'@
Write-AsciiFile "$weatherOut\Update_Weather.ps1" $fetchWeatherPs1
Write-AsciiFile "$weatherOut\Update_Weather.bat" @'
@echo off
echo Refreshing Muar 7-day forecast into weather.ini...
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update_Weather.ps1"
pause
'@

# MortScript Weather Viewer (offline + synced 7-day forecast + Malaysia regional guide)
Write-AsciiFile "$scriptsOut\launch_weather.mscr" @'
# Myvi Lagi Best - Offline Malaysia Weather & Monsoon Guide (MortScript 4.x)
wIni = "\SDMMC\ModMenu\Weather\weather.ini"
If(Not FileExists(wIni))
    Message("Weather database not found at " & wIni, "Myvi Weather")
    Exit
EndIf

city    = IniRead(wIni, "Meta", "City")
updated = IniRead(wIni, "Meta", "Updated")
today   = FormatTime("Y-m-d")
dispDt  = FormatTime("d/m/Y")
mm      = FormatTime("m")

fc = IniRead(wIni, "Forecast", today)
cl = IniRead(wIni, "Climate", mm)

cSeason = Part(cl, "|", 1)
cTemp   = Part(cl, "|", 2)
cRain   = Part(cl, "|", 3)
cTip    = Part(cl, "|", 4)

msg = "MYVI WEATHER  -  " & city & "^NL^"
msg = msg & "Date: " & dispDt & "   (Synced: " & updated & ")^NL^"
msg = msg & "----------------------------------------^NL^"

If(fc ne "")
    fCond = Part(fc, "|", 1)
    fMin  = Part(fc, "|", 2)
    fMax  = Part(fc, "|", 3)
    fRain = Part(fc, "|", 4)
    msg = msg & "TODAY FORECAST : " & fCond & "^NL^"
    msg = msg & "Temperature    : " & fMin & "C - " & fMax & "C   |  Rain: " & fRain & "^NL^"
    msg = msg & "----------------------------------------^NL^"
Else
    msg = msg & "(No Wi-Fi on head unit - showing monthly climate)^NL^"
    msg = msg & "Sync 7-day forecast anytime via PC Update_Weather.bat^NL^"
    msg = msg & "----------------------------------------^NL^"
EndIf

msg = msg & "Season   : " & cSeason & "^NL^"
msg = msg & "Typical  : " & cTemp & "   |  Rain Risk: " & cRain & "^NL^"
msg = msg & "Drive Tip: " & cTip & "^NL^^NL^"
msg = msg & "Tap YES to view Malaysia Regional Weather, or NO to close."

While(1)
    ans = Question(msg, "Myvi Weather (" & cSeason & ")", "YesNo")
    If(ans = YES)
        idx = Choice("Malaysia Regional Weather", "Select a region for seasonal driving weather:", "Johor / Muar", "Melaka / N.Sembilan", "KL / Selangor", "Perak / Penang / Kedah", "Pahang / East Coast", "Sabah / Sarawak")
        If(idx = 0)
            Exit
        ElseIf(idx = 1)
            rKey = "Johor"
        ElseIf(idx = 2)
            rKey = "Melaka"
        ElseIf(idx = 3)
            rKey = "KL"
        ElseIf(idx = 4)
            rKey = "North"
        ElseIf(idx = 5)
            rKey = "East"
        ElseIf(idx = 6)
            rKey = "Borneo"
        EndIf
        rInfo = IniRead(wIni, "Regions", rKey)
        Message(rInfo & "^NL^^NL^Current Month (" & cSeason & "):^NL^" & cTip, "Malaysia Regional Weather")
    Else
        Exit
    EndIf
EndWhile
'@

# ==============================================================================
# 2. VECTOR ICON RENDERER
# ==============================================================================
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
        'prayer' {
            $r = $sz * 0.38
            $g.DrawArc($pen, $cx - $r, $cy - $r, $r * 2, $r * 2, 40, 260)
            $g.DrawArc($pen, $cx - $r * 0.45, $cy - $r * 0.88, $r * 1.65, $r * 1.76, 85, 190)
            $sr = $sz * 0.09
            $g.FillEllipse($brush, $cx + $sz * 0.16 - $sr, $cy - $sz * 0.14 - $sr, $sr * 2, $sr * 2)
        }
        'weather' {
            # Sun + cloud + raindrop
            $sunPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(251, 191, 36), 3.0)
            $g.DrawEllipse($sunPen, $cx - $sz*0.36, $cy - $sz*0.38, $sz*0.34, $sz*0.34)
            $sunPen.Dispose()
            $cp = New-RoundedRectPath ($cx - $sz*0.34) ($cy - $sz*0.04) ($sz*0.72) ($sz*0.30) ($sz*0.14)
            $g.DrawPath($pen, $cp); $cp.Dispose()
            $g.DrawLine($pen, $cx - $sz*0.14, $cy + $sz*0.34, $cx - $sz*0.20, $cy + $sz*0.46)
            $g.DrawLine($pen, $cx + $sz*0.04, $cy + $sz*0.34, $cx - $sz*0.02, $cy + $sz*0.46)
            $g.DrawLine($pen, $cx + $sz*0.22, $cy + $sz*0.34, $cx + $sz*0.16, $cy + $sz*0.46)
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

# ==============================================================================
# 3. 64px TOP NAVIGATION BAR (SOLAT | DRIVE | CLOCK | CAR | TOOLS | NIGHT/DAY + Live Clock)
# ==============================================================================
function Add-TopNavBar([System.Drawing.Bitmap]$bg, [System.Drawing.Bitmap]$preview, [System.Collections.Generic.List[string]]$iniLines, [string]$activeTab, [bool]$isNight, [string]$pageTag, [string]$pageInd, [bool]$showTopClock = $true) {
    $g = [System.Drawing.Graphics]::FromImage($bg)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $barColor  = if ($isNight) { [System.Drawing.Color]::FromArgb(242, 6, 6, 8) } else { [System.Drawing.Color]::FromArgb(228, 12, 18, 30) }
    $lineColor = if ($isNight) { [System.Drawing.Color]::FromArgb(185, 245, 130, 32) } elseif ($activeTab -eq 'solat') { [System.Drawing.Color]::FromArgb(190, 16, 210, 150) } else { [System.Drawing.Color]::FromArgb(170, 0, 210, 255) }
    $dotColor  = if ($isNight) { [System.Drawing.Color]::FromArgb(245, 158, 11) } elseif ($activeTab -eq 'solat') { [System.Drawing.Color]::FromArgb(16, 220, 155) } else { [System.Drawing.Color]::FromArgb(0, 210, 255) }
    $titleCol  = if ($isNight) { [System.Drawing.Color]::FromArgb(245, 195, 130) } else { [System.Drawing.Color]::FromArgb(248, 251, 255) }
    $subCol    = if ($isNight) { [System.Drawing.Color]::FromArgb(165, 110, 70) } else { [System.Drawing.Color]::FromArgb(156, 178, 206) }

    $barBrush = New-Object System.Drawing.SolidBrush($barColor)
    $g.FillRectangle($barBrush, 0, 0, 800, 64)
    $barBrush.Dispose()

    $lPen = New-Object System.Drawing.Pen($lineColor, 2)
    $g.DrawLine($lPen, 0, 64, 800, 64)
    $lPen.Dispose()

    $bFont = New-Object System.Drawing.Font('Segoe UI', 13.5, [System.Drawing.FontStyle]::Bold)
    $sFont = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
    $dBrush = New-Object System.Drawing.SolidBrush($dotColor)
    $tBrush = New-Object System.Drawing.SolidBrush($titleCol)
    $mBrush = New-Object System.Drawing.SolidBrush($subCol)

    $g.FillEllipse($dBrush, 12, 26, 10, 10)
    $g.DrawString('MYVI', $bFont, $tBrush, 27, 10)
    $g.DrawString($pageInd, $sFont, $mBrush, 27, 36)

    $bFont.Dispose(); $sFont.Dispose(); $dBrush.Dispose(); $tBrush.Dispose(); $mBrush.Dispose()
    $g.Dispose()

    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $pg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,800,66)), (New-Object System.Drawing.Rectangle(0,0,800,66)), [System.Drawing.GraphicsUnit]::Pixel)

    $driveIni = if ($isNight) {'..\Buloo\page_drive_night_1.ini'} else {'..\Buloo\page_drive_day_1.ini'}
    $themeLbl = if ($isNight) {'DAY'} else {'NIGHT'}
    $themeIni = if ($isNight) {'..\Buloo\page_drive_day_1.ini'} else {'..\Buloo\page_drive_night_1.ini'}

    $tabs = @(
        @{ id='solat'; label='SOLAT'; x=130; w=84; ini='..\Buloo\page_prayer_1.ini' },
        @{ id='drive'; label='DRIVE'; x=220; w=84; ini=$driveIni },
        @{ id='clock'; label='CLOCK'; x=310; w=84; ini='..\Buloo\page_clock.ini' },
        @{ id='car';   label='CAR';   x=400; w=72; ini='..\Buloo\page_car_1.ini' },
        @{ id='tools'; label='TOOLS'; x=478; w=84; ini='..\Buloo\page_tools_1.ini' },
        @{ id='theme'; label=$themeLbl; x=568; w=86; ini=$themeIni }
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
                if ($tb.id -eq 'solat') {
                    $fillC = [System.Drawing.Color]::FromArgb(6, 118, 86)
                    $brdC  = [System.Drawing.Color]::FromArgb(52, 211, 153)
                } elseif ($isNight) {
                    $fillC = [System.Drawing.Color]::FromArgb(185, 92, 20)
                    $brdC  = [System.Drawing.Color]::FromArgb(251, 146, 60)
                } else {
                    $fillC = [System.Drawing.Color]::FromArgb(14, 116, 144)
                    $brdC  = [System.Drawing.Color]::FromArgb(34, 211, 238)
                }
                $txtC  = [System.Drawing.Color]::FromArgb(255, 255, 255)
            } else {
                $fillC = if ($st -eq 'p') { [System.Drawing.Color]::FromArgb(45, 58, 80) } elseif ($isNight) { [System.Drawing.Color]::FromArgb(18, 18, 22) } else { [System.Drawing.Color]::FromArgb(24, 34, 52) }
                $brdC  = if ($isNight) { [System.Drawing.Color]::FromArgb(72, 48, 30) } else { [System.Drawing.Color]::FromArgb(62, 82, 112) }
                $txtC  = if ($isNight) { [System.Drawing.Color]::FromArgb(205, 160, 115) } else { [System.Drawing.Color]::FromArgb(205, 220, 238) }
            }
            $fb = New-Object System.Drawing.SolidBrush($fillC)
            $bp = New-Object System.Drawing.Pen($brdC, 1.6)
            $tg.FillPath($fb, $path); $tg.DrawPath($bp, $path)
            $fb.Dispose(); $bp.Dispose(); $path.Dispose()

            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
            $tf = New-Object System.Drawing.Font('Segoe UI', 11.5, [System.Drawing.FontStyle]::Bold)
            $tbBrush = New-Object System.Drawing.SolidBrush($txtC)
            $tg.DrawString($tb.label, $tf, $tbBrush, [System.Drawing.RectangleF]::new(0, 0, $tw, $th), $sf)
            $sf.Dispose(); $tf.Dispose(); $tbBrush.Dispose(); $tg.Dispose()

            $fname = "tab_${pageTag}_$($tb.id)_${st}.bmp"
            Save-Bmp24 $bmp "$assetsOut\$fname"
            if ($st -eq 'n') { $pg.DrawImage($bmp, $tx, $ty) }
            $bmp.Dispose()
        }

        $iniLines.Add("BITMAPBUTTON")
        $iniLines.Add("x = $tx"); $iniLines.Add("y = $ty"); $iniLines.Add("Width = $tw"); $iniLines.Add("Height = $th")
        $iniLines.Add("NewIni = $($tb.ini)")
        $iniLines.Add("ShutDownAnimation = NoAnimation")
        $iniLines.Add("BitmapNormal = v3assets\tab_${pageTag}_$($tb.id)_n.bmp")
        $iniLines.Add("BitmapPushed = v3assets\tab_${pageTag}_$($tb.id)_p.bmp"); $iniLines.Add("")
    }

    if ($showTopClock) {
        $clkCol = if ($isNight) { 'F59E0B' } else { 'F4F8FF' }
        $iniLines.Add("TIME")
        $iniLines.Add("x = -14"); $iniLines.Add("y = 14"); $iniLines.Add("Interval = 1000"); $iniLines.Add("Format = HH:mm")
        $iniLines.Add("Color = $clkCol"); $iniLines.Add("Size = 28"); $iniLines.Add("Weight = 700"); $iniLines.Add("CreateFont"); $iniLines.Add("")

        $pf1 = New-Object System.Drawing.Font('Segoe UI', 21, [System.Drawing.FontStyle]::Bold)
        $pb1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($(if ($isNight){245}else{244}), $(if ($isNight){158}else{248}), $(if ($isNight){11}else{255})))
        $psf = New-Object System.Drawing.StringFormat; $psf.Alignment = [System.Drawing.StringAlignment]::Far
        $pg.DrawString('01:20', $pf1, $pb1, [System.Drawing.RectangleF]::new(664, 14, 122, 38), $psf)
        $pf1.Dispose(); $pb1.Dispose(); $psf.Dispose()
    } else {
        # On Prayer Landing page, top-right shows a clean JAKIM zone badge instead of duplicating the giant hero clock!
        $zg = [System.Drawing.Graphics]::FromImage($bg)
        $zg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $zg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $zp = New-RoundedRectPath 668 12 118 40 10
        $zfb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(14, 48, 40))
        $zbp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(52, 211, 153), 1.6)
        $zg.FillPath($zfb, $zp); $zg.DrawPath($zbp, $zp)
        $zsf = New-Object System.Drawing.StringFormat; $zsf.Alignment = [System.Drawing.StringAlignment]::Center; $zsf.LineAlignment = [System.Drawing.StringAlignment]::Center
        $zf  = New-Object System.Drawing.Font('Segoe UI', 10.5, [System.Drawing.FontStyle]::Bold)
        $ztb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(167, 243, 208))
        $zg.DrawString('JHR04 MUAR', $zf, $ztb, [System.Drawing.RectangleF]::new(668, 12, 118, 40), $zsf)
        $pg.DrawImage($bg, (New-Object System.Drawing.Rectangle(664, 8, 126, 48)), (New-Object System.Drawing.Rectangle(664, 8, 126, 48)), [System.Drawing.GraphicsUnit]::Pixel)
        $zp.Dispose(); $zfb.Dispose(); $zbp.Dispose(); $zsf.Dispose(); $zf.Dispose(); $ztb.Dispose(); $zg.Dispose()
    }
    $pg.Dispose()
}

# ==============================================================================
# 4. PRAYER TIMES LANDING PAGES (6 FAMOUS MASJIDS + WEATHER CARD + 5 SOLAT CARDS)
# ==============================================================================
# Load today's JHR04 prayer times from JAKIM INI
$todayKey = (Get-Date).ToString('MM-dd')
$jhrLine = (Select-String -Path "$prayerSrc\JHR04.ini" -Pattern "^$todayKey=" | Select-Object -First 1).Line
if (-not $jhrLine) { $jhrLine = (Select-String -Path "$prayerSrc\JHR04.ini" -Pattern "^12-01=" | Select-Object -First 1).Line }
$jp = ($jhrLine -split '=')[1] -split '\|'
$pHijri   = $jp[0]
$pSubuh   = $jp[2]
$pSyuruk  = $jp[3]
$pZohor   = $jp[4]
$pAsar    = $jp[5]
$pMaghrib = $jp[6]
$pIsyak   = $jp[7]

$masjids = @(
    @{ idx=1; file='masjid_1.jpg'; name='MASJID AL-HARAM, MAKKAH';        bias=0.45 },
    @{ idx=2; file='masjid_2.jpg'; name='AL-MASJID AN-NABAWI, MADINAH';   bias=0.58 },
    @{ idx=3; file='masjid_3.jpg'; name='MASJID AL-AQSA, JERUSALEM';      bias=0.42 },
    @{ idx=4; file='masjid_4.jpg'; name='MASJID PUTRA, PUTRAJAYA';        bias=0.48 },
    @{ idx=5; file='masjid_5.jpg'; name='SHEIKH ZAYED MOSQUE, ABU DHABI'; bias=0.45 },
    @{ idx=6; file='masjid_6.jpg'; name='BLUE MOSQUE, ISTANBUL';          bias=0.42 }
)

$prayerCards = @(
    @{ name='SUBUH';   time=$pSubuh;   accent=@(52, 211, 153) },
    @{ name='ZOHOR';   time=$pZohor;   accent=@(250, 204, 21) },
    @{ name='ASAR';    time=$pAsar;    accent=@(251, 146, 60) },
    @{ name='MAGHRIB'; time=$pMaghrib; accent=@(244, 114, 182) },
    @{ name='ISYAK';   time=$pIsyak;   accent=@(96, 165, 250) }
)

foreach ($m in $masjids) {
    $idx = $m.idx
    $prevIdx = if ($idx -eq 1) { 6 } else { $idx - 1 }
    $nextIdx = if ($idx -eq 6) { 1 } else { $idx + 1 }
    $pageTag = "prayer_$idx"

    $bg = New-Object System.Drawing.Bitmap(800, 480)
    $g = [System.Drawing.Graphics]::FromImage($bg)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Draw famous Masjid photograph as full 800x480 cover background
    $photoPath = "$masjidDir\$($m.file)"
    $photo = [System.Drawing.Image]::FromFile($photoPath)
    Draw-ImageCover $g $photo 800 480 $m.bias
    $photo.Dispose()

    # Smooth dark cinematic scrim so Masjid architecture shines vividly while text & cards remain ultra crisp
    $scrimV = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0, 64, 800, 416)), [System.Drawing.Color]::FromArgb(95, 6, 12, 22), [System.Drawing.Color]::FromArgb(195, 4, 8, 16), 90.0)
    $g.FillRectangle($scrimV, 0, 64, 800, 416); $scrimV.Dispose()

    $scrimL = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0, 64, 460, 252)), [System.Drawing.Color]::FromArgb(135, 4, 8, 16), [System.Drawing.Color]::FromArgb(0, 4, 8, 16), 0.0)
    $g.FillRectangle($scrimL, 0, 64, 460, 252); $scrimL.Dispose()

    # Hero Info Pill (Hijri + Syuruk) and Masjid Caption Pill on left below clock/date
    $infoFont = New-Object System.Drawing.Font('Segoe UI', 12.5, [System.Drawing.FontStyle]::Bold)
    $masjFont = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)
    $mintBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(110, 245, 195))
    $goldBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(253, 214, 120))
    $shadowBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(210, 0, 0, 0))

    $infoText = "HIJRI $pHijri   |   SYURUK $pSyuruk"
    $masjText = "$($m.name)  ($idx / 6)"
    $g.DrawString($infoText, $infoFont, $shadowBrush, 30, 244)
    $g.DrawString($infoText, $infoFont, $mintBrush,   29, 243)
    $g.DrawString($masjText, $masjFont, $shadowBrush, 30, 274)
    $g.DrawString($masjText, $masjFont, $goldBrush,   29, 273)
    $infoFont.Dispose(); $masjFont.Dispose(); $mintBrush.Dispose(); $goldBrush.Dispose(); $shadowBrush.Dispose()

    # Bottom 5 High-Contrast Semi-Transparent Prayer Cards
    $cardPadX = 16; $cardGap = 10; $cardY = 316; $cardH = 148
    $cardW = [int][Math]::Floor((800 - 2 * $cardPadX - 4 * $cardGap) / 5) # 145px
    $lblFont  = New-Object System.Drawing.Font('Segoe UI', 12.5, [System.Drawing.FontStyle]::Bold)
    $timeFont = New-Object System.Drawing.Font('Segoe UI', 30, [System.Drawing.FontStyle]::Bold)
    $sfC = New-Object System.Drawing.StringFormat; $sfC.Alignment = [System.Drawing.StringAlignment]::Center
    $wBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 255, 255))

    for ($i = 0; $i -lt 5; $i++) {
        $pc = $prayerCards[$i]
        $cx = $cardPadX + $i * ($cardW + $cardGap)
        $acc = [System.Drawing.Color]::FromArgb($pc.accent[0], $pc.accent[1], $pc.accent[2])
        $cp = New-RoundedRectPath $cx $cardY $cardW $cardH 14

        $cb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(210, 10, 16, 26))
        $g.FillPath($cb, $cp); $cb.Dispose()

        $g.SetClip($cp)
        $ab = New-Object System.Drawing.SolidBrush($acc)
        $g.FillRectangle($ab, $cx, $cardY, $cardW, 6)
        $ab.Dispose(); $g.ResetClip()

        $bp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, $acc.R, $acc.G, $acc.B), 2.0)
        $g.DrawPath($bp, $cp); $bp.Dispose(); $cp.Dispose()

        $lb = New-Object System.Drawing.SolidBrush($acc)
        $g.DrawString($pc.name, $lblFont, $lb, [System.Drawing.RectangleF]::new($cx, $cardY + 18, $cardW, 28), $sfC)
        $g.DrawString($pc.time, $timeFont, $wBrush, [System.Drawing.RectangleF]::new($cx, $cardY + 64, $cardW, 60), $sfC)
        $lb.Dispose()
    }
    $lblFont.Dispose(); $timeFont.Dispose(); $sfC.Dispose(); $wBrush.Dispose()
    $g.Dispose()

    $preview = $bg.Clone()
    $ini = [System.Collections.Generic.List[string]]::new()
    $ini.Add("GLOBALSETTINGS")
    $ini.Add("ShowMessage = 0"); $ini.Add("QuitOnDoubleClick = no")
    $ini.Add("X = 0"); $ini.Add("Y = 0"); $ini.Add("Width = 800"); $ini.Add("Height = 480")
    $ini.Add("Arrange = No")
    $ini.Add("BackgroundBitmap = v3assets\bg_$pageTag.bmp")
    $ini.Add("StartUpAnimation = NoAnimation"); $ini.Add("ShutDownAnimation = NoAnimation")
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = no"); $ini.Add("")

    Add-TopNavBar $bg $preview $ini 'solat' $false $pageTag "SOLAT $idx/6" $false
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"

    # Live Hero Clock + Live Date (dynamic WinCE clock & date!)
    $ini.Add("TIME")
    $ini.Add("x = 24"); $ini.Add("y = 76"); $ini.Add("Interval = 1000"); $ini.Add("Format = HH:mm")
    $ini.Add("Color = FFFFFF"); $ini.Add("Size = 104"); $ini.Add("Weight = 700"); $ini.Add("CreateFont"); $ini.Add("")

    $ini.Add("DATE")
    $ini.Add("x = 28"); $ini.Add("y = 200"); $ini.Add("Format = dddd, dd MMM yyyy")
    $ini.Add("Color = E2F1FF"); $ini.Add("Size = 26"); $ini.Add("Weight = 700"); $ini.Add("CreateFont"); $ini.Add("")

    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $pg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $pg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    # Draw sample clock & date on PNG preview
    $pClkF = New-Object System.Drawing.Font('Segoe UI', 80, [System.Drawing.FontStyle]::Bold)
    $pDatF = New-Object System.Drawing.Font('Segoe UI', 19, [System.Drawing.FontStyle]::Bold)
    $pWhB  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $pBlB  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(226, 241, 255))
    $pg.DrawString('01:20', $pClkF, $pWhB, 22, 74)
    $pg.DrawString('Tuesday, 01 Dec 2026', $pDatF, $pBlB, 28, 198)
    $pClkF.Dispose(); $pDatF.Dispose(); $pWhB.Dispose(); $pBlB.Dispose()

    # INTERACTIVE WEATHER CARD (x=456, y=80, w=328, h=140) -> launches launch_weather.mscr
    $wx = 456; $wy = 80; $ww = 328; $wh = 140
    foreach ($st in @('n','p')) {
        $wb = New-Object System.Drawing.Bitmap($ww, $wh)
        $wg = [System.Drawing.Graphics]::FromImage($wb)
        $wg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $wg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $wg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$ww,$wh)), (New-Object System.Drawing.Rectangle($wx,$wy,$ww,$wh)), [System.Drawing.GraphicsUnit]::Pixel)

        $wp = New-RoundedRectPath 1 1 ($ww - 3) ($wh - 3) 16
        $wFill = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(208, 12, 22, 38) } else { [System.Drawing.Color]::FromArgb(230, 22, 48, 76) }
        $wBrd  = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(210, 56, 189, 248) } else { [System.Drawing.Color]::FromArgb(255, 125, 211, 252) }
        $wfb = New-Object System.Drawing.SolidBrush($wFill); $wbp = New-Object System.Drawing.Pen($wBrd, 2.0)
        $wg.FillPath($wfb, $wp)
        $wg.SetClip($wp)
        $wTop = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(56, 189, 248))
        $wg.FillRectangle($wTop, 0, 0, $ww, 5)
        $wTop.Dispose(); $wg.ResetClip()
        $wg.DrawPath($wbp, $wp)
        $wfb.Dispose(); $wbp.Dispose(); $wp.Dispose()

        Draw-TileIcon $wg 'weather' 48 68 38 ([System.Drawing.Color]::FromArgb(56, 189, 248))

        $wf1 = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)
        $wf2 = New-Object System.Drawing.Font('Segoe UI', 21, [System.Drawing.FontStyle]::Bold)
        $wf3 = New-Object System.Drawing.Font('Segoe UI', 11.5, [System.Drawing.FontStyle]::Bold)
        $wf4 = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
        $wbSky = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(125, 211, 252))
        $wbWht = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
        $wbGld = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(253, 224, 71))
        $wbSub = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(165, 195, 222))

        $wg.DrawString('WEATHER  •  MUAR, JOHOR', $wf1, $wbSky, 92, 14)
        $wg.DrawString("$wTodayMin° - $wTodayMax°C", $wf2, $wbWht, 90, 34)
        $wg.DrawString("$wTodayCond  |  Rain $wTodayRain", $wf3, $wbGld, 92, 74)
        $wg.DrawString('NE MONSOON  •  TAP FOR GUIDE >', $wf4, $wbSub, 92, 104)

        $wf1.Dispose(); $wf2.Dispose(); $wf3.Dispose(); $wf4.Dispose()
        $wbSky.Dispose(); $wbWht.Dispose(); $wbGld.Dispose(); $wbSub.Dispose()
        $wg.Dispose()

        Save-Bmp24 $wb "$assetsOut\wcard_${pageTag}_${st}.bmp"
        if ($st -eq 'n') { $pg.DrawImage($wb, $wx, $wy) }
        $wb.Dispose()
    }
    $ini.Add("BITMAPBUTTON")
    $ini.Add("x = $wx"); $ini.Add("y = $wy"); $ini.Add("Width = $ww"); $ini.Add("Height = $wh")
    $ini.Add('Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_weather.mscr"')
    $ini.Add("BitmapNormal = v3assets\wcard_${pageTag}_n.bmp")
    $ini.Add("BitmapPushed = v3assets\wcard_${pageTag}_p.bmp"); $ini.Add("")

    # 3 ACTION PILLS BELOW WEATHER CARD: < PREV | NEXT > | ZONE / LIVE
    $pBtns = @(
        @{ id='prev'; label='< MASJID'; x=456; w=100; newIni="..\Buloo\page_prayer_$prevIdx.ini"; rgb=@(251, 191, 36) },
        @{ id='next'; label='MASJID >'; x=564; w=100; newIni="..\Buloo\page_prayer_$nextIdx.ini"; rgb=@(251, 191, 36) },
        @{ id='zone'; label='ZONE / LIVE'; x=672; w=112; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"'; rgb=@(52, 211, 153) }
    )
    foreach ($pb in $pBtns) {
        $bx = $pb.x; $by = 232; $bw = $pb.w; $bh = 62
        $acc = [System.Drawing.Color]::FromArgb($pb.rgb[0], $pb.rgb[1], $pb.rgb[2])
        foreach ($st in @('n','p')) {
            $bmp = New-Object System.Drawing.Bitmap($bw, $bh)
            $dg = [System.Drawing.Graphics]::FromImage($bmp)
            $dg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $dg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $dg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$bw,$bh)), (New-Object System.Drawing.Rectangle($bx,$by,$bw,$bh)), [System.Drawing.GraphicsUnit]::Pixel)

            $p = New-RoundedRectPath 1 1 ($bw - 3) ($bh - 3) 14
            $fc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(215, 14, 22, 34) } else { [System.Drawing.Color]::FromArgb(235, 38, 62, 86) }
            $fbr = New-Object System.Drawing.SolidBrush($fc); $bpn = New-Object System.Drawing.Pen($acc, 2.0)
            $dg.FillPath($fbr, $p); $dg.DrawPath($bpn, $p)
            $fbr.Dispose(); $bpn.Dispose(); $p.Dispose()

            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
            $tf = New-Object System.Drawing.Font('Segoe UI', 11.5, [System.Drawing.FontStyle]::Bold)
            $tbr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
            $dg.DrawString($pb.label, $tf, $tbr, [System.Drawing.RectangleF]::new(0, 0, $bw, $bh), $sf)
            $sf.Dispose(); $tf.Dispose(); $tbr.Dispose(); $dg.Dispose()

            Save-Bmp24 $bmp "$assetsOut\pact_${pageTag}_$($pb.id)_${st}.bmp"
            if ($st -eq 'n') { $pg.DrawImage($bmp, $bx, $by) }
            $bmp.Dispose()
        }
        $ini.Add("BITMAPBUTTON")
        $ini.Add("x = $bx"); $ini.Add("y = $by"); $ini.Add("Width = $bw"); $ini.Add("Height = $bh")
        if ($pb.ContainsKey('newIni')) {
            $ini.Add("NewIni = $($pb.newIni)")
            $ini.Add("ShutDownAnimation = NoAnimation")
        } else {
            $ini.Add("Command = $($pb.cmd)")
        }
        $ini.Add("BitmapNormal = v3assets\pact_${pageTag}_$($pb.id)_n.bmp")
        $ini.Add("BitmapPushed = v3assets\pact_${pageTag}_$($pb.id)_p.bmp"); $ini.Add("")
    }

    $pg.Dispose()
    if ($idx -in @(1, 2, 4)) {
        $preview.Save("$artDir\v32_prayer_masjid_$idx.png", [System.Drawing.Imaging.ImageFormat]::Png)
    }
    $preview.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($ini -join "`n")
}

# ==============================================================================
# 5. PAGE ARROWS & 2x2 GIANT TILE PAGES (Direct Music & Media Player REMOVED!)
# ==============================================================================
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

            Save-Bmp24 $bmp "$assetsOut\arr_${pageTag}_$($ar.id)_${st}.bmp"
            if ($st -eq 'n') { $pg.DrawImage($bmp, $ax, $ay) }
            $bmp.Dispose()
        }
        $iniLines.Add("BITMAPBUTTON")
        $iniLines.Add("x = $ax"); $iniLines.Add("y = $ay"); $iniLines.Add("Width = $aw"); $iniLines.Add("Height = $ah")
        $iniLines.Add("NewIni = $($ar.ini)")
        $iniLines.Add("ShutDownAnimation = NoAnimation")
        $iniLines.Add("BitmapNormal = v3assets\arr_${pageTag}_$($ar.id)_n.bmp")
        $iniLines.Add("BitmapPushed = v3assets\arr_${pageTag}_$($ar.id)_p.bmp"); $iniLines.Add("")
    }
    $pg.Dispose()
}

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
    $iniLines.Add("BackgroundBitmap = v3assets\bg_$pageTag.bmp")
    $iniLines.Add("StartUpAnimation = NoAnimation"); $iniLines.Add("ShutDownAnimation = NoAnimation")
    $iniLines.Add("Accelerated = yes"); $iniLines.Add("TopMost = no"); $iniLines.Add("")

    Add-TopNavBar $bg $preview $iniLines $activeTab $isNight $pageTag $pageInd $true
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"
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

            Draw-TileIcon $tg $t.icon 72 ($tileH / 2.0) 52 $accent

            $tFont = New-Object System.Drawing.Font('Segoe UI', 18.5, [System.Drawing.FontStyle]::Bold)
            $sFont = New-Object System.Drawing.Font('Segoe UI', 12.5, [System.Drawing.FontStyle]::Regular)
            $tBrush = New-Object System.Drawing.SolidBrush($(if ($isNight) { [System.Drawing.Color]::FromArgb(245, 200, 145) } else { [System.Drawing.Color]::FromArgb(248, 250, 255) }))
            $sBrush = New-Object System.Drawing.SolidBrush($(if ($isNight) { [System.Drawing.Color]::FromArgb(165, 115, 75) } else { [System.Drawing.Color]::FromArgb(158, 176, 200) }))

            $tg.DrawString($t.title, $tFont, $tBrush, [System.Drawing.RectangleF]::new(124, 52, 180, 40))
            $tg.DrawString($t.sub,   $sFont, $sBrush, [System.Drawing.RectangleF]::new(124, 96, 180, 32))
            $tFont.Dispose(); $sFont.Dispose(); $tBrush.Dispose(); $sBrush.Dispose(); $tg.Dispose()

            $fname = "btn_${pageTag}_$($t.id)_${state}.bmp"
            Save-Bmp24 $tbmp "$assetsOut\$fname"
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
        $iniLines.Add("BitmapNormal = v3assets\btn_${pageTag}_$($t.id)_n.bmp")
        $iniLines.Add("BitmapPushed = v3assets\btn_${pageTag}_$($t.id)_p.bmp"); $iniLines.Add("")
    }

    $pg.Dispose()
    if ($previewName) { $preview.Save("$artDir\$previewName", [System.Drawing.Imaging.ImageFormat]::Png) }
    $preview.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($iniLines -join "`n")
}

# DRIVE PAGES (Music -> Nitrogen Player direct; Media Player removed; Prayer Times -> Masjid landing!)
$driveP1 = @(
    @{ id='prayer'; title='Prayer Times';  sub='Masjid & JAKIM';  icon='prayer';  color=@(52, 211, 153);  newIni='..\Buloo\page_prayer_1.ini' },
    @{ id='music';  title='Music';         sub='Nitrogen Player'; icon='music';   color=@(16, 204, 154);  cmd='\SDMMC\ModMenu\Tools\Nitrogen\Nitrogen.exe' },
    @{ id='speedo'; title='Speedometer';   sub='Live GPS HUD';    icon='speedo';  color=@(34, 211, 238);  cmd='\SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe' },
    @{ id='car';    title='Car Guide';     sub='Tires & Fuses';   icon='car';     color=@(251, 191, 36);  newIni='..\Buloo\page_car_1.ini' }
)
$driveP2 = @(
    @{ id='clock';  title='Night Clock';   sub='Giant HUD Clock'; icon='clock';   color=@(167, 139, 250); newIni='..\Buloo\page_clock.ini' },
    @{ id='weather';title='Weather';       sub='Muar & Monsoon';  icon='weather'; color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_weather.mscr"' },
    @{ id='altnav'; title='Alt GPS Slot';  sub='iGO / Papago';    icon='map';     color=@(34, 211, 238);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_altnav.mscr"' },
    @{ id='exit';   title='Exit Radio';    sub='Factory Audio';   icon='exit';    color=@(248, 113, 113); quit=$true }
)

Build-2x2Page 'drive_day_1'   'drive' $false 'DRIVE 1/2' $driveP1 '..\Buloo\page_drive_day_2.ini'   '..\Buloo\page_drive_day_2.ini'   'v32_drive_day_1.png'
Build-2x2Page 'drive_day_2'   'drive' $false 'DRIVE 2/2' $driveP2 '..\Buloo\page_drive_day_1.ini'   '..\Buloo\page_drive_day_1.ini'   ''
Build-2x2Page 'drive_night_1' 'drive' $true  'NIGHT 1/2' $driveP1 '..\Buloo\page_drive_night_2.ini' '..\Buloo\page_drive_night_2.ini' ''
Build-2x2Page 'drive_night_2' 'drive' $true  'NIGHT 2/2' $driveP2 '..\Buloo\page_drive_night_1.ini' '..\Buloo\page_drive_night_1.ini' ''

# TOOLS PAGES (Media Player REMOVED -> replaced with Weather!)
$toolsP1 = @(
    @{ id='files';   title='File Manager'; sub='Total Cmdr CE';  icon='files';   color=@(251, 191, 36);  cmd='\SDMMC\ModMenu\Tools\TotalCommander\cecmd.exe' },
    @{ id='desktop'; title='WinCE Desk';   sub='Explorer & Cfg'; icon='desktop'; color=@(167, 139, 250); cmd='\Windows\explorer.exe' },
    @{ id='sysinfo'; title='System Info';  sub='RAM & Storage';  icon='sysinfo'; color=@(34, 211, 238);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_sysinfo.mscr"' },
    @{ id='log';     title='Service Log';  sub='Oil & Roadtax';  icon='log';     color=@(16, 204, 154);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' }
)
$toolsP2 = @(
    @{ id='calc';    title='Fuel Calc';    sub='RON95 Trip RM';  icon='calc';    color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"' },
    @{ id='game';    title='Mini Game';    sub='Waiting Game';   icon='game';    color=@(244, 114, 182); cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_game.mscr"' },
    @{ id='weather'; title='Weather';      sub='Muar & Monsoon'; icon='weather'; color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_weather.mscr"' },
    @{ id='exit';    title='Exit Radio';   sub='Factory Audio';  icon='exit';    color=@(248, 113, 113); quit=$true }
)
Build-2x2Page 'tools_1' 'tools' $false 'TOOLS 1/2' $toolsP1 '..\Buloo\page_tools_2.ini' '..\Buloo\page_tools_2.ini' ''
Build-2x2Page 'tools_2' 'tools' $false 'TOOLS 2/2' $toolsP2 '..\Buloo\page_tools_1.ini' '..\Buloo\page_tools_1.ini' ''

# ==============================================================================
# 6. CAR GUIDE PAGES (1/3, 2/3, 3/3)
# ==============================================================================
function Build-SingleCarCard([string]$pageTag, [string]$pageInd, [string]$cardTitle, [array]$accentRgb, [array]$rows, [string]$prevIni, [string]$nextIni, [hashtable]$actionBtn) {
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
    $ini.Add("BackgroundBitmap = v3assets\bg_$pageTag.bmp")
    $ini.Add("StartUpAnimation = NoAnimation"); $ini.Add("ShutDownAnimation = NoAnimation")
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = no"); $ini.Add("")

    Add-TopNavBar $bg $prev $ini 'car' $false $pageTag $pageInd $true
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"
    Add-PageArrows $bg $prev $ini $false $pageTag $prevIni $nextIni

    if ($actionBtn) {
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
            Save-Bmp24 $bmp "$assetsOut\caract_${pageTag}_${st}.bmp"
            $bmp.Dispose()
        }
        $ini.Add("BITMAPBUTTON")
        $ini.Add("x = $bx"); $ini.Add("y = $by"); $ini.Add("Width = $bw"); $ini.Add("Height = $bh")
        $ini.Add("Command = $($actionBtn.cmd)")
        $ini.Add("BitmapNormal = v3assets\caract_${pageTag}_n.bmp")
        $ini.Add("BitmapPushed = v3assets\caract_${pageTag}_p.bmp"); $ini.Add("")
    }

    $prev.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($ini -join "`n")
}

Build-SingleCarCard 'car_1' 'CAR 1/3' 'TIRES, BATTERY & WIPERS' @(34,211,238) @(
    @('Tyre Size',    '175/65 R14 82S  (Up: 185/55 R15)'),
    @('Rim / PCD',    '14" x 5J  |  4x100  |  CB 54.1mm'),
    @('Tyre Pressure','220 kPa (32 PSI)  Front / Rear / Spare'),
    @('Battery',      'NS40ZL / 38B20L (Small Pole)'),
    @('Wiper Blades', '20" Driver  /  16" Pass  /  12" Rear'),
    @('Headlights',   'H4 (Standard)  /  H11 (SE)')
) '..\Buloo\page_car_3.ini' '..\Buloo\page_car_2.ini' $null

Build-SingleCarCard 'car_2' 'CAR 2/3' 'FLUIDS & SERVICE INTERVALS' @(16,204,154) @(
    @('Next Service', '193,344 km  (Engine Oil)'),
    @('Engine Oil',   '0W-20 / 5W-30  (3.1L - 3.5L)'),
    @('ATF Fluid',    'Perodua D3-SP  (Every 40,000 km)'),
    @('Spark Plugs',  'Every 20,000 - 40,000 km'),
    @('Coolant / Tank','LLC (40,000 km)  |  40L RON95')
) '..\Buloo\page_car_1.ini' '..\Buloo\page_car_3.ini' @{ label='OPEN MY SERVICE LOG'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' }

Build-SingleCarCard 'car_3' 'CAR 3/3' 'KEY FUSES & MALAYSIA SOS' @(251,191,36) @(
    @('Audio / 12V',     '15A ACC   |   Headlights: 15A'),
    @('Horn / Wipers',   '10A Horn  |   20A Front Wipers'),
    @('A/C / Fuel Pump', '30A Blower  |  15A EFI Fuel'),
    @('MERS Emergency',  '999   (Police / Ambulance / Bomba)'),
    @('PLUS / Perodua',  '1800-88-0000  |  1800-88-5555')
) '..\Buloo\page_car_2.ini' '..\Buloo\page_car_1.ini' @{ label='OPEN RON95 FUEL CALCULATOR'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"' }

# ==============================================================================
# 7. GIANT NIGHT CLOCK PAGE (Direct Music removed -> Weather added; Prayer redirects to Masjid Prayer!)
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
$cIni.Add("BackgroundBitmap = v3assets\bg_clock.bmp")
$cIni.Add("StartUpAnimation = NoAnimation"); $cIni.Add("ShutDownAnimation = NoAnimation")
$cIni.Add("Accelerated = yes"); $cIni.Add("TopMost = no"); $cIni.Add("")

Add-TopNavBar $cBg $cPrev $cIni 'clock' $true 'clock' 'NIGHT HUD' $true
Save-Bmp24 $cBg "$assetsOut\bg_clock.bmp"

$cIni.Add("TIME")
$cIni.Add("x = 200"); $cIni.Add("y = 98"); $cIni.Add("Interval = 1000"); $cIni.Add("Format = HH:mm")
$cIni.Add("Color = F5B971"); $cIni.Add("Size = 152"); $cIni.Add("Weight = 700"); $cIni.Add("CreateFont"); $cIni.Add("")
$cIni.Add("DATE")
$cIni.Add("x = 220"); $cIni.Add("y = 285"); $cIni.Add("Format = dddd, dd MMMM yyyy")
$cIni.Add("Color = B47A40"); $cIni.Add("Size = 28"); $cIni.Add("Weight = 400"); $cIni.Add("CreateFont"); $cIni.Add("")

$dockBtns = @(
    @{ id='prayer'; label='PRAYER TIMES'; x=26;  w=178; newIni='..\Buloo\page_prayer_1.ini' },
    @{ id='music';  label='MUSIC';        x=216; w=178; cmd='\SDMMC\ModMenu\Tools\Nitrogen\Nitrogen.exe' },
    @{ id='speedo'; label='SPEEDOMETER';  x=406; w=178; cmd='\SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe' },
    @{ id='back';   label='DRIVE MENU';   x=596; w=178; newIni='..\Buloo\page_drive_day_1.ini' }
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
        Save-Bmp24 $bmp "$assetsOut\dock_$($db.id)_${st}.bmp"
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
    $cIni.Add("BitmapNormal = v3assets\dock_$($db.id)_n.bmp")
    $cIni.Add("BitmapPushed = v3assets\dock_$($db.id)_p.bmp"); $cIni.Add("")
}
$cPrev.Dispose(); $cBg.Dispose()
Write-UnicodeFile "$bulooOut\page_clock.ini" ($cIni -join "`n")

# ==============================================================================
# 8. BOOT ENTRY SysInfoSettings.ini -> LANDS DIRECTLY ON PRAYER TIMES (MASJID 1)!
# ==============================================================================
[System.IO.File]::WriteAllText("$bulooOut\SysInfoSettings.ini", "page_prayer_1.ini", [System.Text.Encoding]::Unicode)

Write-Output "Myvi Car OS v3.2 (Masjid Prayer Landing + Weather + Clean Drive) build complete!"
$inis = Get-ChildItem "$bulooOut\page_*.ini"
$bmps = Get-ChildItem "$assetsOut\*.bmp"
Write-Output ("Generated {0} INI pages + {1} 24-bit BMP assets." -f $inis.Count, $bmps.Count)
