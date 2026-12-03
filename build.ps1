$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$base       = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$artDir     = 'C:\Users\iddy9\.gemini\antigravity\brain\45ceb8ca-b812-4b0c-961c-1aba76083677'
$masjidDir  = "$base\masjid_photos"
$prayerSrc  = "$base\prayer_data"
$weatherSrc = "$base\weather_data"
$stageDir   = "$base\stage_v33"
$bulooOut   = "$stageDir\Buloo"
$assetsOut  = "$bulooOut\v3assets"
$weatherOut = "$stageDir\ModMenu\Weather"
$prayerOut  = "$stageDir\ModMenu\Prayer"
$scriptsOut = "$stageDir\ModMenu\Tools\Scripts"
$quranOut   = "$stageDir\Music\Quran"
$tcpmpOut   = "$stageDir\ModMenu\Tools\TCPMP_Audio"
$speedcamOut = "$stageDir\AltNav\speedcam"

if (Test-Path $stageDir) { Remove-Item $stageDir -Recurse -Force }
foreach ($d in @($bulooOut, $assetsOut, $weatherOut, $prayerOut, $scriptsOut, $quranOut, $tcpmpOut, $speedcamOut, $artDir)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

# Official JPJ AWAS (AES) & Common Speedtrap Database for 7Ways GPS (Navitel/iGO SpeedCam format)
# Format: IDX,X(Lon),Y(Lat),TYPE(1=Fixed AWAS,4=Mobile Hotspot),SPEED(km/h),DIRTYPE(0=All),DIRECTION
$awasTxt = @'
IDX,X,Y,TYPE,SPEED,DIRTYPE,DIRECTION
1,102.7312,2.1415,1,110,0,0
2,102.7114,2.1618,1,110,0,0
3,102.4320,2.3150,1,110,0,0
4,102.4265,2.3210,1,110,0,0
5,102.2053,2.4330,1,110,0,0
6,101.7412,2.9781,1,90,0,0
7,103.7580,1.5050,1,110,0,0
8,101.8680,2.8780,1,110,0,0
9,101.6110,2.8590,1,110,0,0
10,101.6520,2.9530,1,80,0,0
11,101.5190,3.1650,1,110,0,0
12,102.5650,2.2750,4,110,0,0
13,102.3100,2.3120,4,110,0,0
14,102.0250,2.6480,4,110,0,0
15,103.0650,2.0120,4,110,0,0
16,103.2850,1.8650,4,110,0,0
'@
[System.IO.File]::WriteAllText("$speedcamOut\malaysia_awas_jpj.txt", $awasTxt.Replace("`r`n","`n").Replace("`n","`r`n"), [System.Text.Encoding]::ASCII)
# Stage clean 7-file audio-only TCPMP (no incompatible PocketPC GPU plugins; includes language.tgz!)
foreach ($tf in @('player.exe','common.dll','interface.plg','mp3.plg','splitter.plg','vorbishq.plg')) {
    Copy-Item "$base\stage\ModMenu\Tools\TCPMP\$tf" "$tcpmpOut\$tf" -Force
}
Copy-Item "$base\extracted\tcpmp\language.013" "$tcpmpOut\language.tgz" -Force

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
# 0A. PERSISTENT NAV-TAB KEEPER (buloo.exe = MortRunner -> MortScript.exe buloo.mscr -> menu.exe)
#     Prevents Betamek P8-BMK from exiting Navigation when menu.exe switches tabs!
# ==============================================================================
Copy-Item "$base\stage\ModMenu\Tools\Scripts\launch_altnav.exe" "$bulooOut\buloo.exe" -Force
Copy-Item "$base\extracted\MortScript_unpacked.exe" "$bulooOut\MortScript.exe" -Force
Copy-Item "$base\extracted\MioMenuQ\MioMenuQ-master\Menu\menu.exe" "$bulooOut\menu.exe" -Force

Write-AsciiFile "$bulooOut\buloo.mscr" @'
# Persistent Navigation Tab Keeper for Betamek P8-BMK (MortScript 4.2 Safe)
flag       = "\SDMMC\Buloo\exit.flag"
launchFlag = "\SDMMC\Buloo\launching.flag"

ErrorLevel("off")
If(FileExists(flag))
    Delete(flag)
EndIf
If(FileExists(launchFlag))
    Delete(launchFlag)
EndIf

If(Not ProcExists("menu.exe"))
    Run("\SDMMC\Buloo\menu.exe")
EndIf
Sleep(600)

While(Not FileExists(flag))
    curMenu = ProcExists("menu.exe")
    If(curMenu = 0)
        appBusy = 0
        If(FileExists(launchFlag))
            appBusy = 1
        EndIf
        If(ProcExists("7ways.exe"))
            appBusy = 1
        EndIf
        If(ProcExists("iGO.exe"))
            appBusy = 1
        EndIf
        If(ProcExists("Primo.exe"))
            appBusy = 1
        EndIf
        If(ProcExists("NoniGPSPlot.exe"))
            appBusy = 1
        EndIf
        If(ProcExists("cecmd.exe"))
            appBusy = 1
        EndIf
        If(appBusy = 0)
            Run("\SDMMC\Buloo\menu.exe")
            Sleep(800)
        EndIf
    EndIf
    Sleep(600)
EndWhile

If(ProcExists("menu.exe"))
    Kill("menu.exe")
EndIf
If(FileExists(flag))
    Delete(flag)
EndIf
If(FileExists(launchFlag))
    Delete(launchFlag)
EndIf
ErrorLevel("warn")
'@

Write-AsciiFile "$scriptsOut\launch_exit.mscr" @'
# Cleanly exit Myvi Car OS back to Betamek Factory Radio
ErrorLevel("off")
WriteFile("\SDMMC\Buloo\exit.flag", "EXIT", FALSE)
If(ProcExists("menu.exe"))
    Kill("menu.exe")
EndIf
ErrorLevel("warn")
'@

# ==============================================================================
# 0. GENERATE PLEASING OFFLINE SOLAT CHIME WAV (22050 Hz 16-bit Mono PCM)
# ==============================================================================
function New-SolatChimeWav([string]$outPath) {
    $sr = 22050
    $notes = @(
        @{ freq = 523.25; dur = 0.28 }, # C5
        @{ freq = 659.25; dur = 0.28 }, # E5
        @{ freq = 783.99; dur = 0.52 }  # G5
    )
    $samples = [System.Collections.Generic.List[int16]]::new()
    foreach ($n in $notes) {
        $count = [int]($sr * $n.dur)
        for ($i = 0; $i -lt $count; $i++) {
            $t = $i / [double]$sr
            $env = [Math]::Exp(-4.5 * $t) * [Math]::Min(1.0, $t / 0.015)
            $val = 0.72 * [Math]::Sin(2 * [Math]::PI * $n.freq * $t) + 0.22 * [Math]::Sin(2 * [Math]::PI * ($n.freq * 2.0) * $t)
            $s = [int16]([Math]::Round($val * $env * 19000))
            $samples.Add($s)
        }
    }
    $dataLen = $samples.Count * 2
    $ms = New-Object System.IO.MemoryStream
    $bw = New-Object System.IO.BinaryWriter($ms)
    $bw.Write([Text.Encoding]::ASCII.GetBytes('RIFF'))
    $bw.Write([int32](36 + $dataLen))
    $bw.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
    $bw.Write([int32]16)
    $bw.Write([int16]1)      # PCM
    $bw.Write([int16]1)      # Mono
    $bw.Write([int32]$sr)
    $bw.Write([int32]($sr * 2))
    $bw.Write([int16]2)
    $bw.Write([int16]16)
    $bw.Write([Text.Encoding]::ASCII.GetBytes('data'))
    $bw.Write([int32]$dataLen)
    foreach ($s in $samples) { $bw.Write($s) }
    $bw.Flush()
    [IO.File]::WriteAllBytes($outPath, $ms.ToArray())
    $bw.Dispose(); $ms.Dispose()
}
New-SolatChimeWav "$prayerOut\solat_chime.wav"

# ==============================================================================
# 1. BUILD WEATHER DATA + HOLIDAYS DB + MAINTENANCE INI + QURAN README
# ==============================================================================
$wJsonPath = "$weatherSrc\muar_forecast.json"
$wTodayCond = 'Thunderstorm'
$wTodayMin  = '24'
$wTodayMax  = '30'
$wTodayRain = '100%'
$wTodayDate = (Get-Date).ToString('yyyy-MM-dd')
$forecastLines = [System.Collections.Generic.List[string]]::new()
$hourlyRows    = [System.Collections.Generic.List[object]]::new()
$dailyRows     = [System.Collections.Generic.List[object]]::new()

if (Test-Path $wJsonPath) {
    $wj = Get-Content $wJsonPath -Raw | ConvertFrom-Json
    for ($i = 0; $i -lt $wj.daily.time.Count; $i++) {
        $dt = $wj.daily.time[$i]
        $cond = Get-WmoSummary ([int]$wj.daily.weathercode[$i])
        $tmin = [int][Math]::Round([double]$wj.daily.temperature_2m_min[$i])
        $tmax = [int][Math]::Round([double]$wj.daily.temperature_2m_max[$i])
        $rpct = [int]$wj.daily.precipitation_probability_max[$i]
        $forecastLines.Add("$dt=$cond|$tmin|$tmax|$rpct%")
        $dObj = [DateTime]::ParseExact($dt, 'yyyy-MM-dd', $null)
        $dLbl = if ($i -eq 0) { "Today " + $dObj.ToString('dd MMM') } else { $dObj.ToString('ddd dd MMM') }
        $dailyRows.Add(@($dLbl, ("{0}°-{1}°C   |   {2}   |   Rain {3}%" -f $tmin, $tmax, $cond, $rpct)))
        if ($i -eq 0) {
            $wTodayDate = $dt
            $wTodayCond = $cond
            $wTodayMin  = "$tmin"
            $wTodayMax  = "$tmax"
            $wTodayRain = "$rpct%"
        }
    }
    if ($wj.hourly -and $wj.hourly.time) {
        $slotHours = @('06:00','09:00','12:00','15:00','18:00','21:00')
        foreach ($sh in $slotHours) {
            $targetKey = "${wTodayDate}T${sh}"
            $hIdx = [Array]::IndexOf($wj.hourly.time, $targetKey)
            if ($hIdx -ge 0) {
                $ht = [int][Math]::Round([double]$wj.hourly.temperature_2m[$hIdx])
                $hr = [int]$wj.hourly.precipitation_probability[$hIdx]
                $hc = Get-WmoSummary ([int]$wj.hourly.weathercode[$hIdx])
                $hourlyRows.Add(@($sh, ("{0}°C   |   {1}   |   Rain {2}%" -f $ht, $hc, $hr)))
            }
        }
    }
}
if ($hourlyRows.Count -eq 0) {
    $hourlyRows.Add(@('06:00', '24°C   |   Cloudy   |   Rain 30%'))
    $hourlyRows.Add(@('12:00', '30°C   |   Partly Cloudy   |   Rain 40%'))
    $hourlyRows.Add(@('18:00', '27°C   |   Rain Showers   |   Rain 70%'))
}
if ($dailyRows.Count -eq 0) {
    $dailyRows.Add(@('Today', "$wTodayMin°-$wTodayMax°C   |   $wTodayCond   |   Rain $wTodayRain"))
}

# Load Muar & Tangkak IPU / Air Quality data (Open-Meteo Air Quality -> Malaysia DOE IPU scale)
$ipuJsonPath = "$weatherSrc\muar_ipu.json"
$ipuMuarVal = 41; $ipuMuarPm25 = '13.6'; $ipuMuarPm10 = '19.0'
$ipuTgkVal  = 35; $ipuTgkPm25  = '6.7';  $ipuTgkPm10  = '8.9'
$ipuUpdated = (Get-Date).ToString('dd MMM HH:mm')
if (Test-Path $ipuJsonPath) {
    $ij = Get-Content $ipuJsonPath -Raw | ConvertFrom-Json
    if ($ij.muar) {
        $ipuMuarVal  = [int]$ij.muar.us_aqi
        $ipuMuarPm25 = [string]$ij.muar.pm2_5
        $ipuMuarPm10 = [string]$ij.muar.pm10
    }
    if ($ij.tangkak) {
        $ipuTgkVal  = [int]$ij.tangkak.us_aqi
        $ipuTgkPm25 = [string]$ij.tangkak.pm2_5
        $ipuTgkPm10 = [string]$ij.tangkak.pm10
    }
    if ($ij.updated) { $ipuUpdated = [string]$ij.updated }
}
function Get-IpuBand([int]$v) {
    if ($v -le 50) { return 'GOOD (BAIK)' }
    elseif ($v -le 100) { return 'MODERATE' }
    elseif ($v -le 200) { return 'UNHEALTHY' }
    elseif ($v -le 300) { return 'VERY UNHEALTHY' }
    else { return 'HAZARDOUS' }
}
$ipuMuarBand = Get-IpuBand $ipuMuarVal
$ipuTgkBand  = Get-IpuBand $ipuTgkVal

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

# Offline Malaysia & Johor Public Holiday Calendar + Hijri Dates (2026-2027)
$holidaysIni = @'
[MY2026_H1]
Title=Malaysia & Johor Public Holidays 2026 (Jan - Jun)
L1=01 Jan (Thu)  - New Year's Day (Non-Johor States)
L2=01 Feb (Sun)  - Thaipusam [Johor] (+02 Feb Replacement)
L3=17-18 Feb     - Chinese New Year (Tue-Wed) [National]
L4=19 Feb (Thu)  - Awal Ramadan 1447H [Johor]
L5=21-22 Mar     - Hari Raya Aidilfitri (Sat-Sun) [National]
L6=23 Mar (Mon)  - Sultan Johor Birthday [Johor]
L7=01 May (Fri)  - Labour Day (Hari Pekerja) [National]
L8=27 May (Wed)  - Hari Raya Aidiladha [National]
L9=31 May (Sun)  - Wesak Day [National]
L10=01 Jun (Mon) - YDP Agong Birthday [National]
L11=17 Jun (Wed) - Awal Muharram 1448H [National]

[MY2026_H2]
Title=Malaysia & Johor Public Holidays 2026 (Jul - Dec)
L1=21 Jul (Tue)  - Hari Hol Almarhum Sultan Iskandar [Johor]
L2=25 Aug (Tue)  - Maulidur Rasul 1448H [National]
L3=31 Aug (Mon)  - Hari Kebangsaan (Merdeka) [National]
L4=16 Sep (Wed)  - Hari Malaysia (Malaysia Day) [National]
L5=08 Nov (Sun)  - Deepavali [National exc. Sarawak]
L6=25 Dec (Fri)  - Christmas Day (Hari Krismas) [National]

[MY2027_H1]
Title=Malaysia & Johor Public Holidays 2027 (Jan - Jun)
L1=01 Jan (Fri)  - New Year's Day (Non-Johor States)
L2=22 Jan (Fri)  - Thaipusam [Johor]
L3=06-07 Feb     - Chinese New Year (Sat-Sun) [National]
L4=08 Feb (Mon)  - Awal Ramadan 1448H [Johor]
L5=09 Feb (Tue)  - CNY Replacement Holiday [Johor]
L6=10-11 Mar     - Hari Raya Aidilfitri (Wed-Thu) [National]
L7=23 Mar (Tue)  - Sultan Johor Birthday [Johor]
L8=01 May (Sat)  - Labour Day (Hari Pekerja) [National]
L9=17 May (Mon)  - Hari Raya Aidiladha [National]
L10=20 May (Thu) - Hari Hol Sultan Iskandar (Est.) [Johor]
L11=03 Jun (Thu) - Awal Muharram 1449H [National]
L12=07 Jun (Mon) - YDP Agong Birthday [National]
L13=20 Jun (Sun) - Wesak Day [National]

[MY2027_H2]
Title=Malaysia & Johor Public Holidays 2027 (Jul - Dec)
L1=26 Aug (Thu)  - Maulidur Rasul 1449H [National]
L2=31 Aug (Tue)  - Hari Kebangsaan (Merdeka) [National]
L3=16 Sep (Thu)  - Hari Malaysia (Malaysia Day) [National]
L4=28 Oct (Thu)  - Deepavali [National exc. Sarawak]
L5=25 Dec (Sat)  - Christmas Day (Hari Krismas) [National]

[Islamic]
Title=Key Islamic / Hijri Dates (2026 - 2027)
L1=2026: 19 Feb Awal Ramadan | 07 Mar Nuzul Quran
L2=2026: 21-22 Mar Aidilfitri | 27 May Aidiladha
L3=2026: 17 Jun Awal Muharram | 25 Aug Maulidur Rasul
L4=2027: 06 Jan Israk Mikraj | 08 Feb Awal Ramadan
L5=2027: 24 Feb Nuzul Quran | 10-11 Mar Aidilfitri
L6=2027: 17 May Aidiladha | 03 Jun Awal Muharram
L7=2027: 26 Aug Maulidur Rasul (Subject to sighting)
'@
Write-AsciiFile "$prayerOut\holidays.ini" $holidaysIni

# Default Maintenance & Roadtax Tracker INI (only copied if not already on SD!)
$maintIni = @'
[Service]
Odometer=183344
NextOilKm=193344
LastOilDate=2026-06-01
NextAtfKm=200000
BatteryModel=NS40ZL (38B20L)
BatteryDate=2025-08-01
TyreRotateKm=193000
RoadtaxExp=2027-03-31
InsuranceExp=2027-03-31
Notes=Perodua Myvi Lagi Best (175/65 R14, 32 PSI)
'@
Write-AsciiFile "$stageDir\ModMenu\Myvi_Maintenance.ini" $maintIni

Write-AsciiFile "$quranOut\README_DROP_QURAN_MP3_HERE.txt" @'
Drop your Quran / Surah / Zikir MP3 files into this folder (\SDMMC\Music\Quran\):
  - Surah Al-Kahfi (for Fridays)
  - Surah Yasin
  - Surah Al-Mulk
  - Zikir Munajat / Ruqyah

Then tap the "QURAN" button on the Prayer Times landing page to launch Nitrogen Player directly into this folder!
'@

# ==============================================================================
# 2. MORTSCRIPTS (Weather, Prayer+Countdown+Chime, Quran, Holidays, Maint, AltNav)
# ==============================================================================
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

# Upgraded JAKIM Prayer Times + Exact Next-Solat Countdown + Offline Chime WAV
Write-AsciiFile "$scriptsOut\launch_prayer.mscr" @'
# JAKIM e-Solat Offline Prayer Times + Next-Solat Countdown & Chime (MortScript 4.x)
pDir    = "\SDMMC\ModMenu\Prayer"
cfgFile = pDir \ "config.ini"
chimeWav = pDir \ "solat_chime.wav"

zone = IniRead(cfgFile, "Settings", "Zone")
If(zone eq "")
    zone = "JHR04"
EndIf
chimeOn = IniRead(cfgFile, "Settings", "Chime")
If(chimeOn eq "")
    chimeOn = "1"
EndIf

If(chimeOn eq "1")
    If(FileExists(chimeWav))
        PlaySound(chimeWav)
    EndIf
EndIf

While(1)
    iniFile = pDir \ zone & ".ini"
    If(Not FileExists(iniFile))
        zone = "JHR04"
        iniFile = pDir \ "JHR04.ini"
    EndIf

    zoneLabel = zone
    If(zone eq "JHR04")
        zoneLabel = "JHR04 - Muar / Batu Pahat / Segamat"
    ElseIf(zone eq "JHR02")
        zoneLabel = "JHR02 - Johor Bahru / Kulai / Kota Tinggi"
    ElseIf(zone eq "MLK01")
        zoneLabel = "MLK01 - Melaka"
    ElseIf(zone eq "NGS02")
        zoneLabel = "NGS02 - Seremban / Port Dickson"
    ElseIf(zone eq "WLY01")
        zoneLabel = "WLY01 - Kuala Lumpur / Putrajaya"
    ElseIf(zone eq "SGR01")
        zoneLabel = "SGR01 - Selangor (Shah Alam / PJ / Gombak)"
    ElseIf(zone eq "PRK02")
        zoneLabel = "PRK02 - Ipoh / Kuala Kangsar / Kampar"
    ElseIf(zone eq "PNG01")
        zoneLabel = "PNG01 - Pulau Pinang"
    ElseIf(zone eq "PHG02")
        zoneLabel = "PHG02 - Kuantan / Pekan / Rompin"
    ElseIf(zone eq "KTN01")
        zoneLabel = "KTN01 - Kota Bharu / Pasir Mas"
    ElseIf(zone eq "TRG01")
        zoneLabel = "TRG01 - Kuala Terengganu / Marang"
    ElseIf(zone eq "KDH01")
        zoneLabel = "KDH01 - Alor Setar / Kubang Pasu"
    ElseIf(zone eq "SBH07")
        zoneLabel = "SBH07 - Kota Kinabalu / Ranau / Papar"
    ElseIf(zone eq "SWK08")
        zoneLabel = "SWK08 - Kuching / Bau / Samarahan"
    EndIf

    todayKey  = FormatTime("m-d")
    todayDisp = FormatTime("d/m/Y")
    nowHM     = FormatTime("H:i")
    nowH      = FormatTime("H")
    nowM      = FormatTime("i")
    nowMin    = nowH * 60 + nowM

    rec = IniRead(iniFile, "PrayerTimes", todayKey)
    If(rec eq "")
        Message("No prayer data found for " & todayKey & " in " & zone & ".ini", "JAKIM Prayer Times")
        Exit
    EndIf

    hijri   = Part(rec, "|", 1)
    imsak   = Part(rec, "|", 2)
    fajr    = Part(rec, "|", 3)
    syuruk  = Part(rec, "|", 4)
    dhuhr   = Part(rec, "|", 5)
    asr     = Part(rec, "|", 6)
    maghrib = Part(rec, "|", 7)
    isha    = Part(rec, "|", 8)

    # Exact Next-Solat & Countdown calculation
    nextName = "Subuh (Tomorrow)"
    nextTime = fajr
    If(nowHM lt fajr)
        nextName = "Subuh"
        nextTime = fajr
    ElseIf(nowHM lt syuruk)
        nextName = "Syuruk"
        nextTime = syuruk
    ElseIf(nowHM lt dhuhr)
        nextName = "Zohor"
        nextTime = dhuhr
    ElseIf(nowHM lt asr)
        nextName = "Asar"
        nextTime = asr
    ElseIf(nowHM lt maghrib)
        nextName = "Maghrib"
        nextTime = maghrib
    ElseIf(nowHM lt isha)
        nextName = "Isyak"
        nextTime = isha
    EndIf

    tH = SubStr(nextTime, 1, 2)
    tM = SubStr(nextTime, 4, 2)
    diff = (tH * 60 + tM) - nowMin
    If(diff lt 0)
        diff = diff + 1440
    EndIf
    remH = diff div 60
    remM = diff mod 60
    cdTxt = remH & "h " & remM & "m"

    chimeLbl = "ON"
    If(chimeOn eq "0")
        chimeLbl = "OFF"
    EndIf

    msg = "JAKIM e-Solat: " & zoneLabel & "^NL^"
    msg = msg & "Date: " & todayDisp & "  |  Hijri: " & hijri & "  |  Now: " & nowHM & "^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "Imsak   : " & imsak & "      Subuh   : " & fajr & "^NL^"
    msg = msg & "Syuruk  : " & syuruk & "      Zohor   : " & dhuhr & "^NL^"
    msg = msg & "Asar    : " & asr & "      Maghrib : " & maghrib & "^NL^"
    msg = msg & "Isyak   : " & isha & "^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "NEXT SOLAT: " & nextName & " at " & nextTime & "  (in " & cdTxt & ")^NL^"
    msg = msg & "Chime: " & chimeLbl & "^NL^^NL^"
    msg = msg & "Tap YES for Zone / Chime options, or NO to close."

    ans = Question(msg, "Waktu Solat (" & zone & " - in " & cdTxt & ")", "YesNo")
    If(ans = YES)
        act = Choice("Prayer Options", "Select an action:", "Change JAKIM Zone (14 Zones)", "Toggle Chime (Currently " & chimeLbl & ")", "Test Solat Chime Sound", "Close")
        If(act = 1)
            idx = Choice("Select JAKIM Zone", "Choose your prayer time zone:", "JHR04 - Muar / Batu Pahat / Segamat", "JHR02 - Johor Bahru / Kulai", "MLK01 - Melaka", "NGS02 - Seremban / Port Dickson", "WLY01 - Kuala Lumpur / Putrajaya", "SGR01 - Selangor (Shah Alam / PJ)", "PRK02 - Ipoh / Kuala Kangsar", "PNG01 - Pulau Pinang", "PHG02 - Kuantan / Pekan", "KTN01 - Kota Bharu", "TRG01 - Kuala Terengganu", "KDH01 - Alor Setar", "SBH07 - Kota Kinabalu", "SWK08 - Kuching")
            If(idx = 1)
                zone = "JHR04"
            ElseIf(idx = 2)
                zone = "JHR02"
            ElseIf(idx = 3)
                zone = "MLK01"
            ElseIf(idx = 4)
                zone = "NGS02"
            ElseIf(idx = 5)
                zone = "WLY01"
            ElseIf(idx = 6)
                zone = "SGR01"
            ElseIf(idx = 7)
                zone = "PRK02"
            ElseIf(idx = 8)
                zone = "PNG01"
            ElseIf(idx = 9)
                zone = "PHG02"
            ElseIf(idx = 10)
                zone = "KTN01"
            ElseIf(idx = 11)
                zone = "TRG01"
            ElseIf(idx = 12)
                zone = "KDH01"
            ElseIf(idx = 13)
                zone = "SBH07"
            ElseIf(idx = 14)
                zone = "SWK08"
            EndIf
            ErrorLevel("off")
            IniWrite(cfgFile, "Settings", "Zone", zone)
            ErrorLevel("warn")
        ElseIf(act = 2)
            If(chimeOn eq "1")
                chimeOn = "0"
            Else
                chimeOn = "1"
            EndIf
            ErrorLevel("off")
            IniWrite(cfgFile, "Settings", "Chime", chimeOn)
            ErrorLevel("warn")
        ElseIf(act = 3)
            If(FileExists(chimeWav))
                PlaySound(chimeWav)
            EndIf
        Else
            Exit
        EndIf
    Else
        Exit
    EndIf
EndWhile
'@

# 1-Tap Quran / Al-Kahfi / Al-Mulk / Al-Mathurat Audio Picker (Clean TCPMP_Audio)
Write-AsciiFile "$scriptsOut\launch_quran.mscr" @'
# 1-Tap Quran / Al-Kahfi / Al-Mulk / Al-Mathurat Audio Launcher (TCPMP_Audio)
qDir = "\SDMMC\Music\Quran"
pExe = "\SDMMC\ModMenu\Tools\TCPMP_Audio\player.exe"

If(Not FileExists(pExe))
    Message("TCPMP Audio not found at " & pExe, "Quran Audio")
    Exit
EndIf

idx = Choice("Quran & Mathurat Audio", "Tap a track to play immediately:", "Play Surah Al-Kahfi (Friday Sunnah)", "Play Surah Al-Mulk (Night Protection)", "Play Al-Mathurat (If installed)", "Play ALL Quran Tracks (Auto-Playlist)", "Stop Audio / Close Player", "Close")
If(idx = 0)
    Exit
ElseIf(idx = 6)
    Exit
ElseIf(idx = 5)
    If(ProcExists("player.exe"))
        Kill("player.exe")
    EndIf
    Exit
ElseIf(idx = 1)
    trk = qDir \ "01_Surah_Al_Kahfi.mp3"
ElseIf(idx = 2)
    trk = qDir \ "02_Surah_Al_Mulk.mp3"
ElseIf(idx = 3)
    trk = qDir \ "03_Al_Mathurat.mp3"
ElseIf(idx = 4)
    pl = qDir \ "quran_all.m3u"
    ErrorLevel("off")
    If(FileExists(pl))
        Delete(pl)
    EndIf
    cnt = 0
    ForEach f in files (qDir \ "*.mp3")
        WriteFile(pl, f & "^NL^", TRUE)
        cnt = cnt + 1
    EndForEach
    ErrorLevel("warn")
    If(cnt > 0)
        trk = pl
    Else
        Message("No MP3 files found in " & qDir, "Quran Audio")
        Exit
    EndIf
EndIf

If(FileExists(trk))
    If(ProcExists("player.exe"))
        Kill("player.exe")
        Sleep(250)
    EndIf
    Run(pExe, """" & trk & """")
    Sleep(450)
    If(ProcExists("player.exe"))
        If(ProcExists("menu.exe"))
            Kill("menu.exe")
        EndIf
    EndIf
Else
    Message("Track not found: " & trk & "^NL^^NL^Copy MP3s into F:\Music\Quran\ on PC.", "Quran Audio")
EndIf
'@

# Big-Button Touch-Friendly MP3 Music Picker (Auto-scans \SDMMC\Music\ -> TCPMP_Audio)
Write-AsciiFile "$scriptsOut\launch_music.mscr" @'
# Big-Button Myvi Music Picker (No tiny WinCE File->Open dialogs!)
mDir = "\SDMMC\Music"
qDir = "\SDMMC\Music\Quran"
pExe = "\SDMMC\ModMenu\Tools\TCPMP_Audio\player.exe"

If(Not FileExists(pExe))
    Message("TCPMP Audio not found at " & pExe, "Myvi Music")
    Exit
EndIf

idx = Choice("Myvi Music Player", "Choose how to play (big touch menu):", "Play ALL Music in \Music\ (Auto-Playlist)", "Pick a Song from \Music\", "Quran Audio (Al-Kahfi / Al-Mulk)", "Stop Music / Close Player", "Open TCPMP Window", "Close")
If(idx = 0)
    Exit
ElseIf(idx = 6)
    Exit
ElseIf(idx = 4)
    If(ProcExists("player.exe"))
        Kill("player.exe")
    EndIf
    Exit
ElseIf(idx = 3)
    CallScript("\SDMMC\ModMenu\Tools\Scripts\launch_quran.mscr")
    Exit
ElseIf(idx = 5)
    Run(pExe)
    Sleep(450)
    If(ProcExists("player.exe"))
        If(ProcExists("menu.exe"))
            Kill("menu.exe")
        EndIf
    EndIf
    Exit
ElseIf(idx = 1)
    pl = mDir \ "all_music.m3u"
    ErrorLevel("off")
    If(FileExists(pl))
        Delete(pl)
    EndIf
    cnt = 0
    ForEach f in files (mDir \ "*.mp3")
        WriteFile(pl, f & "^NL^", TRUE)
        cnt = cnt + 1
    EndForEach
    ForEach f in files (qDir \ "*.mp3")
        WriteFile(pl, f & "^NL^", TRUE)
        cnt = cnt + 1
    EndForEach
    ErrorLevel("warn")
    If(cnt = 0)
        Message("No MP3s found in \SDMMC\Music\ yet.^NL^^NL^Copy your MP3 songs into F:\Music\ on your PC!", "Myvi Music")
        Exit
    EndIf
    If(ProcExists("player.exe"))
        Kill("player.exe")
        Sleep(250)
    EndIf
    Run(pExe, """" & pl & """")
    Sleep(450)
    If(ProcExists("player.exe"))
        If(ProcExists("menu.exe"))
            Kill("menu.exe")
        EndIf
    EndIf
ElseIf(idx = 2)
    i = 0
    ForEach f in files (mDir \ "*.mp3")
        i = i + 1
        paths[i] = f
        names[i] = FileBase(f)
    EndForEach
    ForEach f in files (qDir \ "*.mp3")
        i = i + 1
        paths[i] = f
        names[i] = "[Quran] " & FileBase(f)
    EndForEach
    If(i = 0)
        Message("No MP3s found in \SDMMC\Music\ yet.^NL^^NL^Copy your MP3 songs into F:\Music\ on your PC!", "Myvi Music")
        Exit
    EndIf
    pick = Choice("Pick a Song", "Tap a track to play immediately:", names)
    If(pick > 0)
        If(ProcExists("player.exe"))
            Kill("player.exe")
            Sleep(250)
        EndIf
        Run(pExe, """" & paths[pick] & """")
        Sleep(450)
        If(ProcExists("player.exe"))
            If(ProcExists("menu.exe"))
                Kill("menu.exe")
            EndIf
        EndIf
    EndIf
EndIf
'@

# Interactive PLUS Highway Class 1 Toll Fare & Myvi Trip Budget Checker
Write-AsciiFile "$scriptsOut\launch_toll.mscr" @'
# PLUS Highway Class 1 Toll Fare & Myvi RON95 Trip Budget Checker (From Pagoh / Muar)
While(1)
    idx = Choice("PLUS Toll Fare (From Pagoh)", "Select destination (Class 1 Myvi):", "Tangkak (Exit 235)  ~20 km", "Ayer Keroh / Melaka  ~60 km", "Simpang Ampat (Alor Gajah) ~85 km", "Seremban (Exit 218)  ~125 km", "Nilai (Exit 215)  ~150 km", "Sungai Besi / KL  ~175 km", "Yong Peng (Exit 242)  ~45 km", "Ayer Hitam (Exit 244)  ~70 km", "Kulai (Exit 252)  ~115 km", "Skudai / JB (Exit 254) ~135 km", "Close")
    If(idx = 0)
        Exit
    ElseIf(idx = 11)
        Exit
    ElseIf(idx = 1)
        dst = "Tangkak (Exit 235)"
        toll1 = "RM 2.45"
        toll2 = "RM 4.90"
        dist  = "20 km (~15 min)"
        fuel  = "RM 2.75"
    ElseIf(idx = 2)
        dst = "Ayer Keroh / Melaka (Exit 231)"
        toll1 = "RM 6.07"
        toll2 = "RM 12.14"
        dist  = "60 km (~40 min)"
        fuel  = "RM 8.20"
    ElseIf(idx = 3)
        dst = "Simpang Ampat / Alor Gajah (Exit 227)"
        toll1 = "RM 9.10"
        toll2 = "RM 18.20"
        dist  = "85 km (~55 min)"
        fuel  = "RM 11.60"
    ElseIf(idx = 4)
        dst = "Seremban (Exit 218)"
        toll1 = "RM 13.68"
        toll2 = "RM 27.36"
        dist  = "125 km (~1h 20m)"
        fuel  = "RM 17.10"
    ElseIf(idx = 5)
        dst = "Nilai (Exit 215)"
        toll1 = "RM 16.40"
        toll2 = "RM 32.80"
        dist  = "150 km (~1h 35m)"
        fuel  = "RM 20.50"
    ElseIf(idx = 6)
        dst = "Sungai Besi / KL (Exit 209)"
        toll1 = "RM 18.94"
        toll2 = "RM 37.88"
        dist  = "175 km (~1h 50m)"
        fuel  = "RM 23.90"
    ElseIf(idx = 7)
        dst = "Yong Peng (Exit 242)"
        toll1 = "RM 5.43"
        toll2 = "RM 10.86"
        dist  = "45 km (~30 min)"
        fuel  = "RM 6.15"
    ElseIf(idx = 8)
        dst = "Ayer Hitam (Exit 244)"
        toll1 = "RM 7.80"
        toll2 = "RM 15.60"
        dist  = "70 km (~45 min)"
        fuel  = "RM 9.55"
    ElseIf(idx = 9)
        dst = "Kulai (Exit 252)"
        toll1 = "RM 12.40"
        toll2 = "RM 24.80"
        dist  = "115 km (~1h 15m)"
        fuel  = "RM 15.70"
    ElseIf(idx = 10)
        dst = "Skudai / Johor Bahru (Exit 254)"
        toll1 = "RM 14.27"
        toll2 = "RM 28.54"
        dist  = "135 km (~1h 25m)"
        fuel  = "RM 18.45"
    EndIf

    msg = "PLUS HIGHWAY TOLL CHECKER (CLASS 1)^NL^"
    msg = msg & "From : Pagoh (Exit 238 - Muar)^NL^"
    msg = msg & "To   : " & dst & "^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "Toll (One-Way) : " & toll1 & "^NL^"
    msg = msg & "Toll (Return)  : " & toll2 & "^NL^"
    msg = msg & "Distance/Time  : " & dist & "^NL^"
    msg = msg & "Est. RON95 Fuel: " & fuel & " one-way (~15 km/L)^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "Tip: Keep TnG / RFID balance >= " & toll2 & " for return trip."
    Message(msg, "PLUS Toll Fare - " & dst)
EndWhile
'@

# Offline Malaysia & Johor Public Holiday Calendar + Hijri Dates Viewer
Write-AsciiFile "$scriptsOut\launch_holidays.mscr" @'
# Offline Malaysia & Johor Public Holiday Calendar (2026-2027)
hIni = "\SDMMC\ModMenu\Prayer\holidays.ini"
If(Not FileExists(hIni))
    Message("Holidays database not found at " & hIni, "Malaysia Holidays")
    Exit
EndIf

While(1)
    idx = Choice("Malaysia Public Holidays", "Select a calendar view (Federal + Johor):", "2026 Public Holidays (Jan - Jun)", "2026 Public Holidays (Jul - Dec)", "2027 Public Holidays (Jan - Jun)", "2027 Public Holidays (Jul - Dec)", "Islamic / Hijri Dates (2026 - 2027)", "Close")
    If(idx = 0)
        Exit
    ElseIf(idx = 6)
        Exit
    ElseIf(idx = 1)
        sec = "MY2026_H1"
    ElseIf(idx = 2)
        sec = "MY2026_H2"
    ElseIf(idx = 3)
        sec = "MY2027_H1"
    ElseIf(idx = 4)
        sec = "MY2027_H2"
    ElseIf(idx = 5)
        sec = "Islamic"
    EndIf

    ttl = IniRead(hIni, sec, "Title")
    out = ttl & "^NL^----------------------------------------^NL^"
    i = 1
    While(i <= 15)
        ln = IniRead(hIni, sec, "L" & i)
        If(ln ne "")
            out = out & ln & "^NL^"
        EndIf
        i = i + 1
    EndWhile
    Message(out, ttl)
EndWhile
'@

# Upgraded Maintenance, Roadtax, Insurance, Battery & Tyre Rotation Tracker
Write-AsciiFile "$scriptsOut\launch_servicelog.mscr" @'
# Perodua Myvi Lagi Best - Maintenance, Roadtax & Insurance Tracker
mIni = "\SDMMC\ModMenu\Myvi_Maintenance.ini"
logF = "\SDMMC\ModMenu\Myvi_Service_Log.txt"

If(Not FileExists(mIni))
    ErrorLevel("off")
    IniWrite(mIni, "Service", "Odometer", "183344")
    IniWrite(mIni, "Service", "NextOilKm", "193344")
    IniWrite(mIni, "Service", "LastOilDate", "2026-06-01")
    IniWrite(mIni, "Service", "NextAtfKm", "200000")
    IniWrite(mIni, "Service", "BatteryModel", "NS40ZL (38B20L)")
    IniWrite(mIni, "Service", "BatteryDate", "2025-08-01")
    IniWrite(mIni, "Service", "TyreRotateKm", "193000")
    IniWrite(mIni, "Service", "RoadtaxExp", "2027-03-31")
    IniWrite(mIni, "Service", "InsuranceExp", "2027-03-31")
    ErrorLevel("warn")
EndIf

While(1)
    odo   = IniRead(mIni, "Service", "Odometer")
    nOil  = IniRead(mIni, "Service", "NextOilKm")
    lOil  = IniRead(mIni, "Service", "LastOilDate")
    nAtf  = IniRead(mIni, "Service", "NextAtfKm")
    batM  = IniRead(mIni, "Service", "BatteryModel")
    batD  = IniRead(mIni, "Service", "BatteryDate")
    tyrK  = IniRead(mIni, "Service", "TyreRotateKm")
    rtExp = IniRead(mIni, "Service", "RoadtaxExp")
    inExp = IniRead(mIni, "Service", "InsuranceExp")

    msg = "MYVI LAGI BEST - MAINTENANCE TRACKER^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "Last Odometer : " & odo & " km  (" & lOil & ")^NL^"
    msg = msg & "Next Eng Oil  : " & nOil & " km  (0W-20 / 5W-30)^NL^"
    msg = msg & "Next ATF D3-SP: " & nAtf & " km^NL^"
    msg = msg & "Tyre Rotation : " & tyrK & " km  (32 PSI)^NL^"
    msg = msg & "Battery       : " & batM & "  [Since " & batD & "]^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "Roadtax Exp   : " & rtExp & "^NL^"
    msg = msg & "Insurance Exp : " & inExp & "^NL^^NL^"
    msg = msg & "Tap YES to update records / view log, or NO to close."

    ans = Question(msg, "Myvi Maintenance & Roadtax", "YesNo")
    If(ans = YES)
        act = Choice("Update Myvi Tracker", "Choose what to update or view:", "Log Engine Oil Service (+10,000 km)", "Update Roadtax & Insurance Expiry", "Update Battery Date / ATF / Tyre", "View Full Service Log History", "Close")
        today = FormatTime("Y-m-d")
        If(act = 1)
            newOdo = Input("Enter current Odometer (km):", "Engine Oil Service", FALSE, FALSE, odo)
            If(newOdo ne "")
                nextKm = newOdo + 10000
                ErrorLevel("off")
                IniWrite(mIni, "Service", "Odometer", newOdo)
                IniWrite(mIni, "Service", "NextOilKm", nextKm)
                IniWrite(mIni, "Service", "LastOilDate", today)
                WriteFile(logF, today & " | Engine Oil Service @ " & newOdo & " km -> Next: " & nextKm & " km^NL^", TRUE)
                ErrorLevel("warn")
                Message("Saved! Next Engine Oil due at " & nextKm & " km.", "Service Updated")
            EndIf
        ElseIf(act = 2)
            newRt = Input("Roadtax Expiry (YYYY-MM-DD):", "Roadtax Expiry", FALSE, FALSE, rtExp)
            If(newRt ne "")
                ErrorLevel("off")
                IniWrite(mIni, "Service", "RoadtaxExp", newRt)
                ErrorLevel("warn")
            EndIf
            newIn = Input("Insurance Expiry (YYYY-MM-DD):", "Insurance Expiry", FALSE, FALSE, inExp)
            If(newIn ne "")
                ErrorLevel("off")
                IniWrite(mIni, "Service", "InsuranceExp", newIn)
                WriteFile(logF, today & " | Updated Roadtax=" & newRt & " Insurance=" & newIn & "^NL^", TRUE)
                ErrorLevel("warn")
            EndIf
        ElseIf(act = 3)
            newBat = Input("Battery Install Date (YYYY-MM-DD):", "NS40ZL Battery", FALSE, FALSE, batD)
            If(newBat ne "")
                ErrorLevel("off")
                IniWrite(mIni, "Service", "BatteryDate", newBat)
                ErrorLevel("warn")
            EndIf
            newAtf = Input("Next ATF D3-SP Due (km):", "ATF Interval", FALSE, FALSE, nAtf)
            If(newAtf ne "")
                ErrorLevel("off")
                IniWrite(mIni, "Service", "NextAtfKm", newAtf)
                ErrorLevel("warn")
            EndIf
            newTyr = Input("Next Tyre Rotation Due (km):", "Tyre Rotation", FALSE, FALSE, tyrK)
            If(newTyr ne "")
                ErrorLevel("off")
                IniWrite(mIni, "Service", "TyreRotateKm", newTyr)
                WriteFile(logF, today & " | Updated Bat=" & newBat & " ATF=" & newAtf & " Tyre=" & newTyr & "^NL^", TRUE)
                ErrorLevel("warn")
            EndIf
        ElseIf(act = 4)
            If(FileExists(logF))
                txt = ReadFile(logF)
                Message(txt, "Myvi Service History")
            Else
                Message("No log entries yet.", "Myvi Service History")
            EndIf
        Else
            Exit
        EndIf
    Else
        Exit
    EndIf
EndWhile
'@

# Upgraded AltNav Launcher: frees RAM (closes menu.exe first with launching.flag) so 7Ways stays rock-solid!
Write-AsciiFile "$scriptsOut\launch_altnav.mscr" @'
# Persistent Offline GPS Launcher (7Ways Malaysia OSM + iGO/Papago fallback)
altDir = "\SDMMC\AltNav"
lFlag  = "\SDMMC\Buloo\launching.flag"
found  = ""
If(FileExists(altDir \ "7ways.exe"))
    found = altDir \ "7ways.exe"
ElseIf(FileExists(altDir \ "iGO.exe"))
    found = altDir \ "iGO.exe"
ElseIf(FileExists(altDir \ "Primo.exe"))
    found = altDir \ "Primo.exe"
ElseIf(FileExists(altDir \ "MobileNavigator.exe"))
    found = altDir \ "MobileNavigator.exe"
ElseIf(FileExists(altDir \ "Papago.exe"))
    found = altDir \ "Papago.exe"
ElseIf(FileExists(altDir \ "Navitel.exe"))
    found = altDir \ "Navitel.exe"
EndIf

If(found ne "")
    ErrorLevel("off")
    WriteFile(lFlag, "GPS", FALSE)
    If(ProcExists("menu.exe"))
        Kill("menu.exe")
        Sleep(300)
    EndIf
    Run(found)
    Sleep(3500)
    If(FileExists(lFlag))
        Delete(lFlag)
    EndIf
    ErrorLevel("warn")
Else
    Message("Offline GPS not deployed to \SDMMC\AltNav\ yet.^NL^^NL^Run deploy.ps1 on PC to install 7Ways GPS + Malaysia OSM maps.", "Offline GPS")
EndIf
'@

# Persistent Speedometer Launcher (clears TopMost menu.exe cleanly while NoniGPSPlot runs)
Write-AsciiFile "$scriptsOut\launch_speedo.mscr" @'
sExe  = "\SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe"
lFlag = "\SDMMC\Buloo\launching.flag"
If(Not FileExists(sExe))
    Message("Speedometer not found at " & sExe, "Speedometer")
    Exit
EndIf
ErrorLevel("off")
WriteFile(lFlag, "SPEEDO", FALSE)
If(ProcExists("menu.exe"))
    Kill("menu.exe")
    Sleep(250)
EndIf
Run(sExe)
Sleep(2000)
If(FileExists(lFlag))
    Delete(lFlag)
EndIf
ErrorLevel("warn")
'@

# Persistent File Manager Launcher (clears TopMost menu.exe cleanly while Total Commander runs)
Write-AsciiFile "$scriptsOut\launch_files.mscr" @'
fExe  = "\SDMMC\ModMenu\Tools\TotalCommander\cecmd.exe"
lFlag = "\SDMMC\Buloo\launching.flag"
If(Not FileExists(fExe))
    Message("Total Commander not found at " & fExe, "File Manager")
    Exit
EndIf
ErrorLevel("off")
WriteFile(lFlag, "FILES", FALSE)
If(ProcExists("menu.exe"))
    Kill("menu.exe")
    Sleep(250)
EndIf
Run(fExe)
Sleep(1500)
If(FileExists(lFlag))
    Delete(lFlag)
EndIf
ErrorLevel("warn")
'@

# ==============================================================================
# 3. VECTOR ICON RENDERER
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
# 4. 64px TOP NAVIGATION BAR (SOLAT | DRIVE | CLOCK | CAR | TOOLS | NIGHT/DAY)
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
    $sFont = New-Object System.Drawing.Font('Segoe UI', 9.0, [System.Drawing.FontStyle]::Bold)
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
        $iniLines.Add("x = 690"); $iniLines.Add("y = 14"); $iniLines.Add("Interval = 1000"); $iniLines.Add("Format = HH:mm")
        $iniLines.Add("Color = $clkCol"); $iniLines.Add("Size = 28"); $iniLines.Add("Weight = 700"); $iniLines.Add("CreateFont"); $iniLines.Add("")

        $pf1 = New-Object System.Drawing.Font('Segoe UI', 21, [System.Drawing.FontStyle]::Bold)
        $pb1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb($(if ($isNight){245}else{244}), $(if ($isNight){158}else{248}), $(if ($isNight){11}else{255})))
        $psf = New-Object System.Drawing.StringFormat; $psf.Alignment = [System.Drawing.StringAlignment]::Far
        $pg.DrawString('20:55', $pf1, $pb1, [System.Drawing.RectangleF]::new(664, 14, 122, 38), $psf)
        $pf1.Dispose(); $pb1.Dispose(); $psf.Dispose()
    } else {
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
# 5. PRAYER TIMES LANDING PAGES (6 MASJIDS + WEATHER + 2x3 MUSAFIR/QURAN/MASJID PAD)
# ==============================================================================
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

    $photo = [System.Drawing.Image]::FromFile("$masjidDir\$($m.file)")
    Draw-ImageCover $g $photo 800 480 $m.bias
    $photo.Dispose()

    $scrimV = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0, 64, 800, 416)), [System.Drawing.Color]::FromArgb(95, 6, 12, 22), [System.Drawing.Color]::FromArgb(195, 4, 8, 16), 90.0)
    $g.FillRectangle($scrimV, 0, 64, 800, 416); $scrimV.Dispose()
    $scrimL = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0, 64, 460, 252)), [System.Drawing.Color]::FromArgb(135, 4, 8, 16), [System.Drawing.Color]::FromArgb(0, 4, 8, 16), 0.0)
    $g.FillRectangle($scrimL, 0, 64, 460, 252); $scrimL.Dispose()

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
    $cardW = [int][Math]::Floor((800 - 2 * $cardPadX - 4 * $cardGap) / 5)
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
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = yes"); $ini.Add("")

    Add-TopNavBar $bg $preview $ini 'solat' $false $pageTag "SOLAT $idx/6" $false
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"

    $ini.Add("TIME")
    $ini.Add("x = 24"); $ini.Add("y = 76"); $ini.Add("Interval = 1000"); $ini.Add("Format = HH:mm")
    $ini.Add("Color = FFFFFF"); $ini.Add("Size = 104"); $ini.Add("Weight = 700"); $ini.Add("CreateFont"); $ini.Add("")
    $ini.Add("DATE")
    $ini.Add("x = 28"); $ini.Add("y = 200"); $ini.Add("Format = dddd, dd MMM yyyy")
    $ini.Add("Color = E2F1FF"); $ini.Add("Size = 26"); $ini.Add("Weight = 700"); $ini.Add("CreateFont"); $ini.Add("")

    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $pg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $pg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $pClkF = New-Object System.Drawing.Font('Segoe UI', 80, [System.Drawing.FontStyle]::Bold)
    $pDatF = New-Object System.Drawing.Font('Segoe UI', 19, [System.Drawing.FontStyle]::Bold)
    $pWhB  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $pBlB  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(226, 241, 255))
    $pg.DrawString('20:55', $pClkF, $pWhB, 22, 74)
    $pg.DrawString('Tuesday, 01 Dec 2026', $pDatF, $pBlB, 28, 198)
    $pClkF.Dispose(); $pDatF.Dispose(); $pWhB.Dispose(); $pBlB.Dispose()

    # WEATHER CARD (x=456, y=76, w=328, h=126) -> launches launch_weather.mscr
    $wx = 456; $wy = 76; $ww = 328; $wh = 126
    foreach ($st in @('n','p')) {
        $wb = New-Object System.Drawing.Bitmap($ww, $wh)
        $wg = [System.Drawing.Graphics]::FromImage($wb)
        $wg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $wg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
        $wg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$ww,$wh)), (New-Object System.Drawing.Rectangle($wx,$wy,$ww,$wh)), [System.Drawing.GraphicsUnit]::Pixel)

        $wp = New-RoundedRectPath 1 1 ($ww - 3) ($wh - 3) 14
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

        Draw-TileIcon $wg 'weather' 46 62 35 ([System.Drawing.Color]::FromArgb(56, 189, 248))

        $wf1 = New-Object System.Drawing.Font('Segoe UI', 10.5, [System.Drawing.FontStyle]::Bold)
        $wf2 = New-Object System.Drawing.Font('Segoe UI', 20, [System.Drawing.FontStyle]::Bold)
        $wf3 = New-Object System.Drawing.Font('Segoe UI', 11, [System.Drawing.FontStyle]::Bold)
        $wf4 = New-Object System.Drawing.Font('Segoe UI', 9, [System.Drawing.FontStyle]::Bold)
        $wbSky = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(125, 211, 252))
        $wbWht = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
        $wbGld = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(253, 224, 71))
        $wbSub = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(165, 195, 222))

        $wg.DrawString('WEATHER  -  MUAR, JOHOR', $wf1, $wbSky, 88, 10)
        $wg.DrawString("$wTodayMin° - $wTodayMax°C", $wf2, $wbWht, 86, 28)
        $wg.DrawString("$wTodayCond  |  Rain $wTodayRain", $wf3, $wbGld, 88, 66)
        $wg.DrawString("HOURLY, 7-DAY & IPU $ipuMuarVal  -  TAP >", $wf4, $wbSub, 88, 94)

        $wf1.Dispose(); $wf2.Dispose(); $wf3.Dispose(); $wf4.Dispose()
        $wbSky.Dispose(); $wbWht.Dispose(); $wbGld.Dispose(); $wbSub.Dispose()
        $wg.Dispose()

        Save-Bmp24 $wb "$assetsOut\wcard_${pageTag}_${st}.bmp"
        if ($st -eq 'n') { $pg.DrawImage($wb, $wx, $wy) }
        $wb.Dispose()
    }
    $ini.Add("BITMAPBUTTON")
    $ini.Add("x = $wx"); $ini.Add("y = $wy"); $ini.Add("Width = $ww"); $ini.Add("Height = $wh")
    $ini.Add("NewIni = ..\Buloo\page_weather_1.ini")
    $ini.Add("ShutDownAnimation = NoAnimation")
    $ini.Add("BitmapNormal = v3assets\wcard_${pageTag}_n.bmp")
    $ini.Add("BitmapPushed = v3assets\wcard_${pageTag}_p.bmp"); $ini.Add("")

    # 2x3 ISLAMIC & MUSAFIR ACTION PAD (y=210 & y=260, h=44 each — crisp resistive-touch pills!)
    $pBtns = @(
        @{ id='prev';    label='< BG';          x=456; y=210; w=74;  h=44; newIni="..\Buloo\page_prayer_$prevIdx.ini"; rgb=@(251, 191, 36) },
        @{ id='next';    label='BG >';          x=536; y=210; w=74;  h=44; newIni="..\Buloo\page_prayer_$nextIdx.ini"; rgb=@(251, 191, 36) },
        @{ id='doa';     label='DOA & MUSAFIR'; x=616; y=210; w=168; h=44; newIni='..\Buloo\page_doa_1.ini';            rgb=@(52, 211, 153) },
        @{ id='zone';    label='ZONE / NEXT';   x=456; y=260; w=116; h=44; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"'; rgb=@(34, 211, 238) },
        @{ id='holiday'; label='HOLIDAYS';      x=578; y=260; w=86;  h=44; newIni='..\Buloo\page_holiday_1.ini';        rgb=@(167, 139, 250) },
        @{ id='masjid';  label='MASJID MY';     x=670; y=260; w=114; h=44; newIni='..\Buloo\page_masjid_1.ini';         rgb=@(251, 146, 60) }
    )
    foreach ($pb in $pBtns) {
        $bx = $pb.x; $by = $pb.y; $bw = $pb.w; $bh = $pb.h
        $acc = [System.Drawing.Color]::FromArgb($pb.rgb[0], $pb.rgb[1], $pb.rgb[2])
        foreach ($st in @('n','p')) {
            $bmp = New-Object System.Drawing.Bitmap($bw, $bh)
            $dg = [System.Drawing.Graphics]::FromImage($bmp)
            $dg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $dg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $dg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$bw,$bh)), (New-Object System.Drawing.Rectangle($bx,$by,$bw,$bh)), [System.Drawing.GraphicsUnit]::Pixel)

            $p = New-RoundedRectPath 1 1 ($bw - 3) ($bh - 3) 11
            $fc = if ($st -eq 'n') { [System.Drawing.Color]::FromArgb(218, 12, 20, 32) } else { [System.Drawing.Color]::FromArgb(238, 36, 60, 84) }
            $fbr = New-Object System.Drawing.SolidBrush($fc); $bpn = New-Object System.Drawing.Pen($acc, 1.8)
            $dg.FillPath($fbr, $p); $dg.DrawPath($bpn, $p)
            $fbr.Dispose(); $bpn.Dispose(); $p.Dispose()

            $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = [System.Drawing.StringAlignment]::Center; $sf.LineAlignment = [System.Drawing.StringAlignment]::Center
            $tf = New-Object System.Drawing.Font('Segoe UI', 10.5, [System.Drawing.FontStyle]::Bold)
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
    if ($idx -eq 1) { $preview.Save("$artDir\v33_prayer_landing.png", [System.Drawing.Imaging.ImageFormat]::Png) }
    $preview.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($ini -join "`n")
}

# ==============================================================================
# 6. PAGE ARROWS & 2x2 GIANT TILE PAGES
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
    $iniLines.Add("Accelerated = yes"); $iniLines.Add("TopMost = yes"); $iniLines.Add("")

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

# DRIVE PAGE (Single clean 2x2 page - ZERO redundant or broken music tiles!)
$driveP1 = @(
    @{ id='altnav'; title='7Ways GPS';     sub='Malaysia OSM';    icon='map';     color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_altnav.mscr"' },
    @{ id='speedo'; title='Speedometer';   sub='Live GPS HUD';    icon='speedo';  color=@(34, 211, 238);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_speedo.mscr"' },
    @{ id='toll';   title='Toll Checker';  sub='PLUS Class 1';    icon='car';     color=@(251, 191, 36);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_toll.mscr"' },
    @{ id='exit';   title='Exit Radio';    sub='Factory Audio';   icon='exit';    color=@(248, 113, 113); cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_exit.mscr"' }
)

Build-2x2Page 'drive_day_1'   'drive' $false 'DRIVE' $driveP1 '' '' 'v33_drive_clean.png'
Build-2x2Page 'drive_night_1' 'drive' $true  'NIGHT' $driveP1 '' '' ''

# TOOLS PAGES (ZERO duplicates - native MY Holidays page & Muar SOS quick jump!)
$toolsP1 = @(
    @{ id='files';   title='File Manager'; sub='Total Cmdr CE';  icon='files';   color=@(251, 191, 36);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_files.mscr"' },
    @{ id='desktop'; title='WinCE Desk';   sub='Explorer & Cfg'; icon='desktop'; color=@(167, 139, 250); cmd='\Windows\explorer.exe' },
    @{ id='sysinfo'; title='System Info';  sub='RAM & Storage';  icon='sysinfo'; color=@(34, 211, 238);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_sysinfo.mscr"' },
    @{ id='log';     title='Maint Log';    sub='Oil & Roadtax';  icon='log';     color=@(16, 204, 154);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' }
)
$toolsP2 = @(
    @{ id='calc';    title='Fuel Calc';    sub='RON95 Trip RM';  icon='calc';    color=@(56, 189, 248);  cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"' },
    @{ id='holiday'; title='MY Holidays';  sub='2026-2027 Cal';  icon='prayer';  color=@(52, 211, 153);  newIni='..\Buloo\page_holiday_1.ini' },
    @{ id='sos';     title='Muar SOS';     sub='Police & Bomba'; icon='car';     color=@(248, 113, 113); newIni='..\Buloo\page_car_9.ini' },
    @{ id='game';    title='Mini Game';    sub='Waiting Game';   icon='game';    color=@(244, 114, 182); cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_game.mscr"' }
)
Build-2x2Page 'tools_1' 'tools' $false 'TOOLS 1/2' $toolsP1 '..\Buloo\page_tools_2.ini' '..\Buloo\page_tools_2.ini' ''
Build-2x2Page 'tools_2' 'tools' $false 'TOOLS 2/2' $toolsP2 '..\Buloo\page_tools_1.ini' '..\Buloo\page_tools_1.ini' ''

# ==============================================================================
# 7. GENERIC LARGE-PRINT INFO CARD BUILDER (USED FOR CAR & MUSAFIR/MASJID PAGES)
# ==============================================================================
function Add-BottomActionButton([System.Drawing.Bitmap]$bg, [System.Drawing.Bitmap]$preview, [System.Collections.Generic.List[string]]$ini, [string]$pageTag, [System.Drawing.Color]$acc, [hashtable]$actionBtn) {
    $bx = 82; $by = 396; $bw = 636; $bh = 64
    $pg = [System.Drawing.Graphics]::FromImage($preview)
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
        $tf = New-Object System.Drawing.Font('Segoe UI', 14.5, [System.Drawing.FontStyle]::Bold)
        $tbr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 249, 255))
        $dg.DrawString($actionBtn.label, $tf, $tbr, [System.Drawing.RectangleF]::new(0,0,$bw,$bh), $sf)
        $sf.Dispose(); $tf.Dispose(); $tbr.Dispose(); $dg.Dispose()
        Save-Bmp24 $bmp "$assetsOut\act_${pageTag}_${st}.bmp"
        if ($st -eq 'n') { $pg.DrawImage($bmp, $bx, $by) }
        $bmp.Dispose()
    }
    $pg.Dispose()
    $ini.Add("BITMAPBUTTON")
    $ini.Add("x = $bx"); $ini.Add("y = $by"); $ini.Add("Width = $bw"); $ini.Add("Height = $bh")
    if ($actionBtn.ContainsKey('newIni')) {
        $ini.Add("NewIni = $($actionBtn.newIni)")
        $ini.Add("ShutDownAnimation = NoAnimation")
    } else {
        $ini.Add("Command = $($actionBtn.cmd)")
    }
    $ini.Add("BitmapNormal = v3assets\act_${pageTag}_n.bmp")
    $ini.Add("BitmapPushed = v3assets\act_${pageTag}_p.bmp"); $ini.Add("")
}

function Build-SingleInfoCard([string]$pageTag, [string]$activeTab, [string]$pageInd, [string]$cardTitle, [array]$accentRgb, [array]$rows, [string]$prevIni, [string]$nextIni, [hashtable]$actionBtn, [int]$valOffset = 250, [float]$rowFontSz = 15.0, [string]$previewName = '') {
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

    $hFont = New-Object System.Drawing.Font('Segoe UI', 19, [System.Drawing.FontStyle]::Bold)
    $kFont = New-Object System.Drawing.Font('Segoe UI', $rowFontSz, [System.Drawing.FontStyle]::Bold)
    $vFont = New-Object System.Drawing.Font('Segoe UI', $rowFontSz, [System.Drawing.FontStyle]::Regular)
    $kBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(158, 178, 206))
    $vBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 249, 255))
    $divPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(42, 56, 80), 1)

    $kg.DrawString($cardTitle, $hFont, $ab, ($cx + 22), ($cy + 16))
    $ry = $cy + 64
    $rowStep = [int][Math]::Floor(($ch - 74) / $rows.Count)
    foreach ($r in $rows) {
        $kg.DrawLine($divPen, ($cx + 22), ($ry - 5), ($cx + $cw - 22), ($ry - 5))
        $kg.DrawString($r[0], $kFont, $kBrush, ($cx + 22), $ry)
        $kg.DrawString($r[1], $vFont, $vBrush, [System.Drawing.RectangleF]::new(($cx + $valOffset), $ry, ($cw - $valOffset - 18), ($rowStep + 4)))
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
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = yes"); $ini.Add("")

    Add-TopNavBar $bg $prev $ini $activeTab $false $pageTag $pageInd $true
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"
    Add-PageArrows $bg $prev $ini $false $pageTag $prevIni $nextIni
    if ($actionBtn) { Add-BottomActionButton $bg $prev $ini $pageTag $acc $actionBtn }

    if ($previewName) { $prev.Save("$artDir\$previewName", [System.Drawing.Imaging.ImageFormat]::Png) }
    $prev.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($ini -join "`n")
}

# ==============================================================================
# 8. ISLAMIC & MUSAFIR COMPANION PAGES (4 PAGES: DOA 1/4, JAMAK 2/4, MASJID 3/4, 4/4)
# ==============================================================================
# Page 1/4: DOA NAIK KENDERAAN & DOA KELUAR RUMAH (Baked Crisp Arabic + Rumi + BM!)
function Build-DoaKenderaanPage {
    $pageTag = 'doa_1'
    $bg = New-Object System.Drawing.Bitmap(800, 480)
    $kg = [System.Drawing.Graphics]::FromImage($bg)
    $kg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $kg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0,0,800,480)), [System.Drawing.Color]::FromArgb(8,18,22), [System.Drawing.Color]::FromArgb(14,32,38), 45.0)
    $kg.FillRectangle($bgBrush, 0, 0, 800, 480); $bgBrush.Dispose()

    $acc = [System.Drawing.Color]::FromArgb(52, 211, 153)
    $cx = 82; $cy = 82; $cw = 636; $ch = 300
    $cp = New-RoundedRectPath $cx $cy $cw $ch 18
    $fb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(16, 30, 38))
    $bp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(40, 120, 96), 2.0)
    $kg.FillPath($fb, $cp); $kg.SetClip($cp)
    $ab = New-Object System.Drawing.SolidBrush($acc)
    $kg.FillRectangle($ab, $cx, $cy, $cw, 6)
    $kg.ResetClip(); $kg.DrawPath($bp, $cp)

    $hFont   = New-Object System.Drawing.Font('Segoe UI', 16.5, [System.Drawing.FontStyle]::Bold)
    $arFont  = New-Object System.Drawing.Font('Tahoma', 18, [System.Drawing.FontStyle]::Bold)
    $rmFont  = New-Object System.Drawing.Font('Segoe UI', 12.5, [System.Drawing.FontStyle]::Bold)
    $bmFont  = New-Object System.Drawing.Font('Segoe UI', 11.5, [System.Drawing.FontStyle]::Regular)
    $goldBr  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(253, 224, 71))
    $whtBr   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $subBr   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(182, 212, 206))
    $divPen  = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(38, 74, 68), 1.2)
    $sfRtl   = New-Object System.Drawing.StringFormat([System.Drawing.StringFormatFlags]::DirectionRightToLeft)
    $sfRtl.Alignment = [System.Drawing.StringAlignment]::Center

    # Section 1: Doa Naik Kenderaan
    $kg.DrawString('DOA NAIK KENDERAAN (AZ-ZUKHRUF: 13-14)', $hFont, $ab, ($cx + 22), ($cy + 14))
    $ar1 = [char]0x0633 + [char]0x064F + [char]0x0628 + [char]0x0652 + [char]0x062D + [char]0x064E + [char]0x0627 + [char]0x0646 + [char]0x064E + ' ' +
           [char]0x0627 + [char]0x0644 + [char]0x0651 + [char]0x064E + [char]0x0630 + [char]0x0650 + [char]0x064A + ' ' +
           [char]0x0633 + [char]0x064E + [char]0x062E + [char]0x0651 + [char]0x064E + [char]0x0631 + [char]0x064E + ' ' +
           [char]0x0644 + [char]0x064E + [char]0x0646 + [char]0x064E + [char]0x0627 + ' ' +
           [char]0x0647 + [char]0x064E + [char]0x0630 + [char]0x064E + [char]0x0627 + ' ' +
           [char]0x0648 + [char]0x064E + [char]0x0645 + [char]0x064E + [char]0x0627 + ' ' +
           [char]0x0643 + [char]0x064F + [char]0x0646 + [char]0x0651 + [char]0x064E + [char]0x0627 + ' ' +
           [char]0x0644 + [char]0x064E + [char]0x0647 + [char]0x064F + ' ' +
           [char]0x0645 + [char]0x064F + [char]0x0642 + [char]0x0652 + [char]0x0631 + [char]0x0650 + [char]0x0646 + [char]0x0650 + [char]0x064A + [char]0x0646 + [char]0x064E + ' ' +
           [char]0x0648 + [char]0x064E + [char]0x0625 + [char]0x0650 + [char]0x0646 + [char]0x0651 + [char]0x064E + [char]0x0627 + ' ' +
           [char]0x0625 + [char]0x0650 + [char]0x0644 + [char]0x064E + [char]0x0649 + ' ' +
           [char]0x0631 + [char]0x064E + [char]0x0628 + [char]0x0651 + [char]0x0650 + [char]0x0646 + [char]0x064E + [char]0x0627 + ' ' +
           [char]0x0644 + [char]0x064E + [char]0x0645 + [char]0x064F + [char]0x0646 + [char]0x0652 + [char]0x0642 + [char]0x064E + [char]0x0644 + [char]0x0650 + [char]0x0628 + [char]0x064F + [char]0x0648 + [char]0x0646 + [char]0x064E
    $kg.DrawString($ar1, $arFont, $goldBr, [System.Drawing.RectangleF]::new(($cx + 16), ($cy + 48), ($cw - 32), 62), $sfRtl)
    $kg.DrawString('Subhanallazi sakh-khara lana haza wa ma kunna lahu muqrinin, wa inna ila Rabbina lamunqalibun.', $rmFont, $whtBr, [System.Drawing.RectangleF]::new(($cx + 22), ($cy + 110), ($cw - 44), 44))
    $kg.DrawString('"Maha Suci Tuhan yang memudahkan kenderaan ini bagi kami, sedang kami tidak terdaya menguasainya, dan kepada Tuhan kami akan kembali."', $bmFont, $subBr, [System.Drawing.RectangleF]::new(($cx + 22), ($cy + 154), ($cw - 44), 40))

    $kg.DrawLine($divPen, ($cx + 22), ($cy + 194), ($cx + $cw - 22), ($cy + 194))

    # Section 2: Doa Keluar Rumah
    $kg.DrawString('DOA KELUAR RUMAH', $hFont, $ab, ($cx + 22), ($cy + 200))
    $kg.DrawString('Bismillahi tawakkaltu alallah, la haula wa la quwwata illa billah.', $rmFont, $whtBr, ($cx + 22), ($cy + 228))
    $kg.DrawString('"Dengan nama Allah aku bertawakal kepada-Nya; tiada daya & kekuatan melainkan dengan izin Allah."', $bmFont, $subBr, [System.Drawing.RectangleF]::new(($cx + 22), ($cy + 250), ($cw - 44), 38))

    $fb.Dispose(); $bp.Dispose(); $ab.Dispose(); $cp.Dispose()
    $hFont.Dispose(); $arFont.Dispose(); $rmFont.Dispose(); $bmFont.Dispose()
    $goldBr.Dispose(); $whtBr.Dispose(); $subBr.Dispose(); $divPen.Dispose(); $sfRtl.Dispose()
    $kg.Dispose()

    $prev = $bg.Clone()
    $ini = [System.Collections.Generic.List[string]]::new()
    $ini.Add("GLOBALSETTINGS")
    $ini.Add("ShowMessage = 0"); $ini.Add("QuitOnDoubleClick = no")
    $ini.Add("X = 0"); $ini.Add("Y = 0"); $ini.Add("Width = 800"); $ini.Add("Height = 480")
    $ini.Add("Arrange = No")
    $ini.Add("BackgroundBitmap = v3assets\bg_$pageTag.bmp")
    $ini.Add("StartUpAnimation = NoAnimation"); $ini.Add("ShutDownAnimation = NoAnimation")
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = yes"); $ini.Add("")

    Add-TopNavBar $bg $prev $ini 'solat' $false $pageTag 'MUSAFIR 1/6' $true
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"
    Add-PageArrows $bg $prev $ini $false $pageTag '..\Buloo\page_masjid_2.ini' '..\Buloo\page_doa_2.ini'
    Add-BottomActionButton $bg $prev $ini $pageTag $acc @{ label='OPEN WAKTU SOLAT COUNTDOWN & ZONE'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"' }

    $prev.Save("$artDir\v33_doa_kenderaan.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $prev.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($ini -join "`n")
}
Build-DoaKenderaanPage

# Page 2/6: PANDUAN SOLAT JAMAK & QASAR (MUSAFIR > 81 KM)
Build-SingleInfoCard 'doa_2' 'solat' 'MUSAFIR 2/6' 'SOLAT JAMAK & QASAR (MUSAFIR > 81 KM)' @(52, 211, 153) @(
    @('Syarat Musafir', 'Perjalanan > 2 marhalah (~81 km) & tujuan baik'),
    @('Qasar (Pendek)', 'Zohor, Asar & Isyak dipendekkan jadi 2 rakaat'),
    @('Jamak Taqdim',   'Zohor+Asar (dlm Zohor) / Maghrib+Isyak (dlm Maghrib)'),
    @('Jamak Ta''khir', 'Zohor+Asar (dlm Asar) / Maghrib+Isyak (dlm Isyak)'),
    @('Niat Ringkas',   '"Sahaja aku solat Zohor 2 rakaat qasar & jamak Asar"')
) '..\Buloo\page_doa_1.ini' '..\Buloo\page_doa_3.ini' @{ label='MALAYSIA PUBLIC HOLIDAYS (2026 - 2027)'; newIni='..\Buloo\page_holiday_1.ini' } 180 12.5 'v33_jamak_qasar.png'

# Page 3/6: AL-MA'THURAT RINGKAS (PAGI & PETANG)
Build-SingleInfoCard 'doa_3' 'solat' 'MUSAFIR 3/6' 'AL-MA''THURAT RINGKAS (PAGI & PETANG)' @(167, 139, 250) @(
    @('Pembukaan',     'Al-Fatihah, Al-Baqarah 1-5, Ayat Kursi, 284-286'),
    @('3 Qul (3x)',    'Al-Ikhlas (3x), Al-Falaq (3x), An-Nas (3x)'),
    @('Perlindungan',  'Bismillahillazi la yadurru ma''asmihi syai''un (3x)'),
    @('Redha (3x)',    'Raditu billahi rabba, wabil Islami dina, Muhammad...'),
    @('Hasbiyallah',   'Hasbiyallahu la ilaha illa Huwa alaihi tawakkaltu (7x)')
) '..\Buloo\page_doa_2.ini' '..\Buloo\page_doa_4.ini' @{ label='OPEN WAKTU SOLAT COUNTDOWN & ZONE'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"' } 175 12.0 'v33_mathurat.png'

# Page 4/6: DAILY DOA (DOA HARIAN)
Build-SingleInfoCard 'doa_4' 'solat' 'MUSAFIR 4/6' 'DAILY DOA (DOA HARIAN & KESELAMATAN)' @(52, 211, 153) @(
    @('Masuk Masjid',  'Allahummaf-tah li abwaba rahmatik (Buka pintu rahmat)'),
    @('Keluar Masjid', 'Allahumma inni as-aluka min fadlik (Mohon kurnia-Mu)'),
    @('Sebelum Makan', 'Allahumma barik lana fima razaqtana wa qina azabannar'),
    @('Kebaikan',      'Rabbana atina fid-dunya hasanah wa fil akhirati hasanah'),
    @('Sayyidul Ist.', 'Allahumma Anta Rabbi la ilaha illa Anta khalaqtani...')
) '..\Buloo\page_doa_3.ini' '..\Buloo\page_masjid_1.ini' @{ label='MALAYSIA PUBLIC HOLIDAYS (2026 - 2027)'; newIni='..\Buloo\page_holiday_1.ini' } 175 12.0 'v33_daily_doa.png'

# Page 5/6: MASJID JUMAAT MUAR - BANDAR, SG. ABONG & BAKRI
Build-SingleInfoCard 'masjid_1' 'solat' 'MUSAFIR 5/6' 'MASJID JUMAAT MUAR - BANDAR & BAKRI' @(251, 191, 36) @(
    @('Sultan Ibrahim',  'Jln Petri, Tmn Sri Tanjung (Bandar Muar / Tg Emas)'),
    @('Sg. Abong',       'Jln Sungai Abong, Taman Indah (Parkir luas)'),
    @('Al-Munir',        'Bakri Batu 3, Jalan Mesra (Laluan Muar-Bakri)'),
    @('Nurul Iman',      'Parit Bakar, Jalan Temenggong Ahmad'),
    @('Al-Manar',        'Parit Sakai Darat, Muar (Kariah Jalan Joned)')
) '..\Buloo\page_doa_4.ini' '..\Buloo\page_masjid_2.ini' @{ label='MALAYSIA PUBLIC HOLIDAYS (2026 - 2027)'; newIni='..\Buloo\page_holiday_1.ini' } 180 12.5 'v33_masjid_muar.png'

# Page 6/6: MASJID JUMAAT MUAR - PAGOH, PARIT SAKAI & PLUS R&R
Build-SingleInfoCard 'masjid_2' 'solat' 'MUSAFIR 6/6' 'MASJID JUMAAT - PAGOH & HIGHWAY CORRIDOR' @(251, 146, 60) @(
    @('Hj Mohd Yassin',  'Bandar Universiti Pagoh (Moden, parkir luas)'),
    @('Pekan Pagoh',     'Pekan Pagoh, 84600 Muar (Dekat Exit 238 PLUS)'),
    @('Kg Paya Redan',   'Pagoh, Muar (Laluan ke Bukit Pasir / Lenga)'),
    @('Borhanuddin',     'Parit Sakai Laut, Jalan Temenggong Ahmad'),
    @('Surau R&R PLUS',  'R&R Pagoh (S/B & N/B) & R&R Tangkak (24 Jam)')
) '..\Buloo\page_masjid_1.ini' '..\Buloo\page_doa_1.ini' @{ label='OPEN WAKTU SOLAT COUNTDOWN & ZONE'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"' } 180 12.5 ''

# ==============================================================================
# 8B. NATIVE VISUAL MALAYSIA PUBLIC HOLIDAY CALENDAR PAGES (2026 & 2027 - ZERO SCRIPT!)
# ==============================================================================
Build-SingleInfoCard 'holiday_1' 'tools' 'HOLIDAY 1/2' 'MALAYSIA & JOHOR PUBLIC HOLIDAYS 2026' @(52, 211, 153) @(
    @('Feb 2026',  '01-02 Feb Thaipusam | 17-18 Feb CNY | 19 Feb Awal Ramadan'),
    @('Mar 2026',  '21-22 Mar Hari Raya Aidilfitri | 23 Mar Sultan Johor Bday'),
    @('May 2026',  '01 May Labour Day | 27 May Aidiladha | 31 May Wesak Day'),
    @('Jun - Jul', '01 Jun Agong Bday | 17 Jun Awal Muharram | 21 Jul Hari Hol'),
    @('Aug - Sep', '25 Aug Maulidur Rasul | 31 Aug Merdeka | 16 Sep MY Day'),
    @('Nov - Dec', '08 Nov Deepavali | 25 Dec Christmas Day')
) '..\Buloo\page_holiday_2.ini' '..\Buloo\page_holiday_2.ini' $null 130 11.5 'v33_holidays_2026.png'

Build-SingleInfoCard 'holiday_2' 'tools' 'HOLIDAY 2/2' 'MALAYSIA & JOHOR PUBLIC HOLIDAYS 2027' @(167, 139, 250) @(
    @('Jan - Feb', '22 Jan Thaipusam | 06-07 Feb CNY | 08 Feb Awal Ramadan'),
    @('Mar 2027',  '10-11 Mar Hari Raya Aidilfitri | 23 Mar Sultan Johor Bday'),
    @('May 2027',  '01 May Labour Day | 17 May Aidiladha | 20 May Hari Hol'),
    @('Jun 2027',  '03 Jun Awal Muharram | 07 Jun Agong Bday | 20 Jun Wesak'),
    @('Aug - Sep', '26 Aug Maulidur Rasul | 31 Aug Merdeka | 16 Sep MY Day'),
    @('Oct - Dec', '28 Oct Deepavali | 25 Dec Christmas Day')
) '..\Buloo\page_holiday_1.ini' '..\Buloo\page_holiday_1.ini' $null 130 11.5 'v33_holidays_2027.png'

# ==============================================================================
# 8C. NATIVE VISUAL WEATHER & IPU PAGES (1/3 HOURLY, 2/3 7-DAY DAILY, 3/3 IPU)
# ==============================================================================
Build-SingleInfoCard 'weather_1' 'solat' 'WEATHER 1/3' "TODAY HOURLY WEATHER - MUAR ($wTodayDate)" @(56, 189, 248) $hourlyRows.ToArray() '..\Buloo\page_weather_3.ini' '..\Buloo\page_weather_2.ini' @{ label='VIEW 7-DAY DAILY FORECAST (1 WEEK) >'; newIni='..\Buloo\page_weather_2.ini' } 120 13.0 'v33_weather_hourly.png'

Build-SingleInfoCard 'weather_2' 'solat' 'WEATHER 2/3' '7-DAY DAILY FORECAST - MUAR, JOHOR' @(56, 189, 248) $dailyRows.ToArray() '..\Buloo\page_weather_1.ini' '..\Buloo\page_weather_3.ini' @{ label='VIEW MUAR & TANGKAK IPU (AIR QUALITY) >'; newIni='..\Buloo\page_weather_3.ini' } 155 12.0 'v33_weather_daily.png'

Build-SingleInfoCard 'weather_3' 'solat' 'WEATHER 3/3' "MALAYSIA IPU / AIR QUALITY ($ipuUpdated)" @(52, 211, 153) @(
    @('Muar (JHR)',   "IPU ~$ipuMuarVal  -  $ipuMuarBand  |  PM2.5: $ipuMuarPm25  PM10: $ipuMuarPm10"),
    @('Tangkak',      "IPU ~$ipuTgkVal  -  $ipuTgkBand  |  PM2.5: $ipuTgkPm25  PM10: $ipuTgkPm10"),
    @('0 - 50 Baik',  'Good air quality - normal outdoor & driving activity'),
    @('51 - 100 Mod', 'Moderate - acceptable; sensitive groups take note'),
    @('101 - 200',    'Unhealthy - Myvi A/C on RECIRCULATE, close windows'),
    @('201+ Haze',    'Very Unhealthy / Hazardous - headlights ON, limit travel')
) '..\Buloo\page_weather_2.ini' '..\Buloo\page_weather_1.ini' @{ label='OPEN MALAYSIA REGIONAL & MONSOON GUIDE'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_weather.mscr"' } 150 11.8 'v33_weather_ipu.png'

# ==============================================================================
# 9. MYVI OWNER'S MANUAL, TOLL CHECKER, SOS & JPJ AWAS (10 PAGES: CAR 1/10 .. 10/10)
# ==============================================================================
Build-SingleInfoCard 'car_1' 'car' 'CAR 1/10' 'TIRES, BATTERY & WIPERS' @(34,211,238) @(
    @('Tyre Size',    '175/65 R14 82S  (Up: 185/55 R15)'),
    @('Rim / PCD',    '14" x 5J  |  4x100  |  CB 54.1mm'),
    @('Tyre Pressure','220 kPa (32 PSI)  Front / Rear / Spare'),
    @('Battery',      'NS40ZL / 38B20L (Small Pole)'),
    @('Wiper Blades', '20" Driver  /  16" Pass  /  12" Rear'),
    @('Headlights',   'H4 (Standard)  /  H11 (SE)')
) '..\Buloo\page_car_10.ini' '..\Buloo\page_car_2.ini' $null 210 14.5 ''

Build-SingleInfoCard 'car_2' 'car' 'CAR 2/10' 'BULB & FLUID CAPACITY CHART' @(16,204,154) @(
    @('Engine Oil',    '1.3L: 3.1L  |  1.5L: 3.3L  (0W-20 / 5W-30)'),
    @('Coolant / ATF', 'Super LLC ~4.4L  |  ATF Perodua D3-SP (~2.5L)'),
    @('Brake / Fuel',  'Brake Fluid DOT 3 / DOT 4  |  Tank: 40L RON95'),
    @('Front Bulbs',   'H4 (Std) / H11 (SE)  |  T10 W5W Park & Plate'),
    @('Signal / Tail', '1156 Signal  |  1157 Brake  |  31mm Cabin Dome')
) '..\Buloo\page_car_1.ini' '..\Buloo\page_car_3.ini' @{ label='OPEN MAINTENANCE & ROADTAX TRACKER'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' } 185 12.5 'v33_car_bulbs_fluids.png'

Build-SingleInfoCard 'car_3' 'car' 'CAR 3/10' '10K - 100K KM MAINTENANCE SCHEDULE' @(52,211,153) @(
    @('Every 10,000',  'Engine Oil + Oil Filter  (Next: 193,344 km)'),
    @('Every 20,000',  'Air Filter, Cabin Filter, Tyre Rotation & Balance'),
    @('Every 40,000',  'ATF D3-SP, Coolant LLC, Brake Fluid, Spark Plugs'),
    @('60k - 80k km',  'Inspect Drive / Serpentine Belt & Brake Pads'),
    @('Timing System', 'Timing CHAIN (No timing belt change required!)')
) '..\Buloo\page_car_2.ini' '..\Buloo\page_car_4.ini' @{ label='OPEN RON95 FUEL CALCULATOR'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"' } 185 12.5 ''

# CAR 4/5: DASHBOARD WARNING LIGHTS GUIDE (Real ISO Dashboard Logos + Action Guide!)
function Draw-DashSymbol([System.Drawing.Graphics]$g, [string]$sym, [float]$cx, [float]$cy, [System.Drawing.Color]$col) {
    $pen  = New-Object System.Drawing.Pen($col, 2.4)
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $thin = New-Object System.Drawing.Pen($col, 1.8)
    $thin.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $thin.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $br   = New-Object System.Drawing.SolidBrush($col)

    switch ($sym) {
        'temp' {
            # Thermometer stem + bulb + tick marks + wavy coolant lines
            $g.DrawLine($pen, $cx, ($cy - 14), $cx, ($cy + 5))
            $g.FillEllipse($br, ($cx - 4.2), ($cy + 3.5), 8.4, 8.4)
            $g.DrawLine($thin, ($cx + 3), ($cy - 11), ($cx + 8), ($cy - 11))
            $g.DrawLine($thin, ($cx + 3), ($cy - 6),  ($cx + 8), ($cy - 6))
            $g.DrawLine($thin, ($cx + 3), ($cy - 1),  ($cx + 8), ($cy - 1))
            # Wavy water line left & right
            $g.DrawArc($thin, ($cx - 17), ($cy + 8), 8, 5, 180, 180)
            $g.DrawArc($thin, ($cx - 9),  ($cy + 8), 8, 5, 0, 180)
            $g.DrawArc($thin, ($cx + 1),  ($cy + 8), 8, 5, 180, 180)
            $g.DrawArc($thin, ($cx + 9),  ($cy + 8), 8, 5, 0, 180)
        }
        'oil' {
            # Classic oil pressure can + handle + spout + oil drop
            $pts = @(
                [System.Drawing.PointF]::new(($cx - 11), ($cy - 3)),
                [System.Drawing.PointF]::new(($cx + 3),  ($cy - 3)),
                [System.Drawing.PointF]::new(($cx + 13), ($cy - 7)),
                [System.Drawing.PointF]::new(($cx + 15), ($cy - 4)),
                [System.Drawing.PointF]::new(($cx + 6),  ($cy + 7)),
                [System.Drawing.PointF]::new(($cx - 11), ($cy + 7))
            )
            $g.DrawPolygon($pen, $pts)
            # Handle on left
            $g.DrawLine($pen, ($cx - 11), ($cy - 1), ($cx - 17), ($cy - 4))
            $g.DrawLine($pen, ($cx - 17), ($cy - 4), ($cx - 17), ($cy + 3))
            $g.DrawLine($pen, ($cx - 17), ($cy + 3), ($cx - 11), ($cy + 3))
            # Cap on top
            $g.DrawLine($pen, ($cx - 7), ($cy - 7), ($cx - 1), ($cy - 7))
            $g.DrawLine($pen, ($cx - 4), ($cy - 7), ($cx - 4), ($cy - 3))
            # Oil drop at spout tip
            $g.FillEllipse($br, ($cx + 14.5), ($cy + 3.5), 4.5, 6.0)
        }
        'battery' {
            # Battery rectangle + 2 top posts + minus & plus signs
            $g.DrawRectangle($pen, ($cx - 16), ($cy - 8), 32, 20)
            $g.FillRectangle($br, ($cx - 12), ($cy - 12), 6, 4)
            $g.FillRectangle($br, ($cx + 6),  ($cy - 12), 6, 4)
            # Minus on left
            $g.DrawLine($pen, ($cx - 12), ($cy + 2), ($cx - 5), ($cy + 2))
            # Plus on right
            $g.DrawLine($pen, ($cx + 5),  ($cy + 2), ($cx + 12), ($cy + 2))
            $g.DrawLine($pen, ($cx + 8.5), ($cy - 1.5), ($cx + 8.5), ($cy + 5.5))
        }
        'engine' {
            # Classic Check Engine block silhouette
            $pts = @(
                [System.Drawing.PointF]::new(($cx - 12), ($cy - 6)),
                [System.Drawing.PointF]::new(($cx - 7),  ($cy - 6)),
                [System.Drawing.PointF]::new(($cx - 5),  ($cy - 9)),
                [System.Drawing.PointF]::new(($cx + 6),  ($cy - 9)),
                [System.Drawing.PointF]::new(($cx + 8),  ($cy - 5)),
                [System.Drawing.PointF]::new(($cx + 14), ($cy - 5)),
                [System.Drawing.PointF]::new(($cx + 14), ($cy + 6)),
                [System.Drawing.PointF]::new(($cx + 8),  ($cy + 6)),
                [System.Drawing.PointF]::new(($cx + 5),  ($cy + 10)),
                [System.Drawing.PointF]::new(($cx - 8),  ($cy + 10)),
                [System.Drawing.PointF]::new(($cx - 12), ($cy + 5))
            )
            $g.DrawPolygon($pen, $pts)
            # Top valve cover cap
            $g.DrawLine($pen, ($cx - 5), ($cy - 13), ($cx + 5), ($cy - 13))
            $g.DrawLine($pen, $cx, ($cy - 13), $cx, ($cy - 9))
            # Left fan/pulley stub
            $g.DrawLine($pen, ($cx - 16), ($cy - 4), ($cx - 16), ($cy + 5))
            $g.DrawLine($pen, ($cx - 16), ($cy + 0.5), ($cx - 12), ($cy + 0.5))
        }
        'eps' {
            # Steering wheel + ! mark beside it
            $wx = $cx - 4
            $g.DrawEllipse($pen, ($wx - 11), ($cy - 11), 22, 22)
            $g.DrawLine($pen, ($wx - 10), ($cy - 1), ($wx + 10), ($cy - 1))
            $g.DrawLine($pen, $wx, ($cy - 1), $wx, ($cy + 11))
            $g.FillEllipse($br, ($wx - 2.5), ($cy - 3.5), 5, 5)
            # Exclamation mark on right
            $g.DrawLine($pen, ($cx + 14), ($cy - 10), ($cx + 14), ($cy + 2))
            $g.FillEllipse($br, ($cx + 12.2), ($cy + 6.5), 3.6, 3.6)
        }
        'brake' {
            # (!) Brake / ABS warning symbol with outer brake shoes
            $g.DrawEllipse($pen, ($cx - 10), ($cy - 10), 20, 20)
            $g.DrawArc($pen, ($cx - 16), ($cy - 13), 32, 26, 140, 80)
            $g.DrawArc($pen, ($cx - 16), ($cy - 13), 32, 26, -40, 80)
            $g.DrawLine($pen, $cx, ($cy - 6), $cx, ($cy + 1.5))
            $g.FillEllipse($br, ($cx - 1.8), ($cy + 4.5), 3.6, 3.6)
        }
    }

    $pen.Dispose(); $thin.Dispose(); $br.Dispose()
}

function Build-WarningLightsPage {
    $pageTag = 'car_4'
    $bg = New-Object System.Drawing.Bitmap(800, 480)
    $kg = [System.Drawing.Graphics]::FromImage($bg)
    $kg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $kg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.Rectangle(0,0,800,480)), [System.Drawing.Color]::FromArgb(11,15,24), [System.Drawing.Color]::FromArgb(20,29,46), 45.0)
    $kg.FillRectangle($bgBrush, 0, 0, 800, 480); $bgBrush.Dispose()

    $acc = [System.Drawing.Color]::FromArgb(248, 113, 113)
    $cx = 82; $cy = 82; $cw = 636; $ch = 378
    $cp = New-RoundedRectPath $cx $cy $cw $ch 18
    $fb = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, 34, 52))
    $bp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(62, 82, 114), 2.0)
    $kg.FillPath($fb, $cp); $kg.SetClip($cp)
    $ab = New-Object System.Drawing.SolidBrush($acc)
    $kg.FillRectangle($ab, $cx, $cy, $cw, 6)
    $kg.ResetClip(); $kg.DrawPath($bp, $cp)

    $hFont = New-Object System.Drawing.Font('Segoe UI', 18.5, [System.Drawing.FontStyle]::Bold)
    $kFont = New-Object System.Drawing.Font('Segoe UI', 13.0, [System.Drawing.FontStyle]::Bold)
    $vFont = New-Object System.Drawing.Font('Segoe UI', 12.0, [System.Drawing.FontStyle]::Regular)
    $wBr   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $vBr   = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(218, 228, 244))
    $divP  = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(42, 56, 80), 1)

    $kg.DrawString('MYVI DASHBOARD WARNING LIGHTS GUIDE', $hFont, $ab, ($cx + 22), ($cy + 14))

    $lights = @(
        @{ sym='temp';    col=@(248, 68, 68);   name='TEMP / OVERHEAT (STOP)';  desc='Stop safely NOW! Off A/C, let engine cool, check coolant.' },
        @{ sym='oil';     col=@(248, 68, 68);   name='OIL PRESSURE (STOP)';     desc='Stop NOW! Low engine oil pressure - do not drive.' },
        @{ sym='battery'; col=@(248, 68, 68);   name='BATTERY / ALTERNATOR';    desc='Not charging. Off A/C & radio, drive to workshop.' },
        @{ sym='engine';  col=@(251, 191, 36);  name='CHECK ENGINE (EFI)';      desc='Sensor/EFI fault. Drive gently to scan unless flashing.' },
        @{ sym='eps';     col=@(251, 146, 60);  name='EPS POWER STEERING';      desc='Steering assist fault (heavy wheel). Restart & inspect.' },
        @{ sym='brake';   col=@(248, 68, 68);   name='BRAKE / ABS WARNING';     desc='Release handbrake; if red stays on, stop & check fluid.' }
    )

    $ry = $cy + 58
    $step = 52
    foreach ($lt in $lights) {
        $kg.DrawLine($divP, ($cx + 20), ($ry - 4), ($cx + $cw - 20), ($ry - 4))
        $sc = [System.Drawing.Color]::FromArgb($lt.col[0], $lt.col[1], $lt.col[2])
        # Dark glowing meter badge box (56x40) with ISO dashboard symbol inside
        $bx = $cx + 20; $by = $ry + 2; $bw = 58; $bh = 40
        $pill = New-RoundedRectPath $bx $by $bw $bh 10
        $pbr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(12, 16, 24))
        $glow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(26, $sc.R, $sc.G, $sc.B))
        $pPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(190, $sc.R, $sc.G, $sc.B), 1.6)
        $kg.FillPath($pbr, $pill); $kg.FillPath($glow, $pill); $kg.DrawPath($pPen, $pill)
        $pbr.Dispose(); $glow.Dispose(); $pPen.Dispose(); $pill.Dispose()

        Draw-DashSymbol $kg $lt.sym ($bx + $bw / 2.0) ($by + $bh / 2.0) $sc

        $nmBr = New-Object System.Drawing.SolidBrush($sc)
        $kg.DrawString($lt.name, $kFont, $nmBr, ($cx + 92), ($ry + 1))
        $nmBr.Dispose()
        $kg.DrawString($lt.desc, $vFont, $vBr, ($cx + 92), ($ry + 22))
        $ry += $step
    }

    $fb.Dispose(); $bp.Dispose(); $ab.Dispose(); $cp.Dispose()
    $hFont.Dispose(); $kFont.Dispose(); $vFont.Dispose(); $wBr.Dispose(); $vBr.Dispose(); $divP.Dispose()
    $kg.Dispose()

    $prev = $bg.Clone()
    $ini = [System.Collections.Generic.List[string]]::new()
    $ini.Add("GLOBALSETTINGS")
    $ini.Add("ShowMessage = 0"); $ini.Add("QuitOnDoubleClick = no")
    $ini.Add("X = 0"); $ini.Add("Y = 0"); $ini.Add("Width = 800"); $ini.Add("Height = 480")
    $ini.Add("Arrange = No")
    $ini.Add("BackgroundBitmap = v3assets\bg_$pageTag.bmp")
    $ini.Add("StartUpAnimation = NoAnimation"); $ini.Add("ShutDownAnimation = NoAnimation")
    $ini.Add("Accelerated = yes"); $ini.Add("TopMost = yes"); $ini.Add("")

    Add-TopNavBar $bg $prev $ini 'car' $false $pageTag 'CAR 4/10' $true
    Save-Bmp24 $bg "$assetsOut\bg_$pageTag.bmp"
    Add-PageArrows $bg $prev $ini $false $pageTag '..\Buloo\page_car_3.ini' '..\Buloo\page_car_5.ini'

    $prev.Save("$artDir\v33_car_warning_lights.png", [System.Drawing.Imaging.ImageFormat]::Png)
    $prev.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$bulooOut\page_$pageTag.ini" ($ini -join "`n")
}
Build-WarningLightsPage

# CAR 5/10: JUMP-START & 4AT TOWING SAFETY
Build-SingleInfoCard 'car_5' 'car' 'CAR 5/10' 'JUMP-START & 4AT TOWING SAFETY' @(248, 113, 113) @(
    @('1. Red (+) Dead',  'Clamp RED (+) to Dead Myvi battery (+) post'),
    @('2. Red (+) Donor', 'Clamp RED (+) to Donor car battery (+) post'),
    @('3. Black Donor',   'Clamp BLACK (-) to Donor car battery (-) post'),
    @('4. Ground Metal',  'Clamp BLACK (-) to unpainted engine metal (NOT - post!)'),
    @('4AT Towing Rule',  'FLATBED or FRONT WHEELS LIFTED ONLY (Protects 4AT!)'),
    @('Remove Order',     'Disconnect in reverse: 4 -> 3 -> 2 -> 1 after start')
) '..\Buloo\page_car_4.ini' '..\Buloo\page_car_6.ini' $null 190 12.0 'v33_car_jumpstart.png'

# CAR 6/10: GEAR SHIFT LOCK & O/D OFF HILL GUIDE
Build-SingleInfoCard 'car_6' 'car' 'CAR 6/10' 'GEAR SHIFT LOCK & O/D OFF HILL GUIDE' @(251, 146, 60) @(
    @('SHIFT LOCK',    'Dead battery? Press SHIFT LOCK button to move P -> N'),
    @('Normal Drive',  'Use D (O/D ON) for city & PLUS highway fuel saving'),
    @('O/D OFF (3rd)', 'Press O/D button for overtaking or Genting/Cameron climbs'),
    @('Gear 2 / L',    'Use 2 or L going DOWN steep hills (engine braking!)'),
    @('Brake Safety',  'Never ride brakes downhill - use O/D OFF / 2 to avoid fade'),
    @('Parking Hill',  'Pull handbrake firmly first, then shift into P')
) '..\Buloo\page_car_5.ini' '..\Buloo\page_car_7.ini' $null 185 12.0 ''

# CAR 7/10: SPARE TYRE, JACK POINTS & KEY FUSES
Build-SingleInfoCard 'car_7' 'car' 'CAR 7/10' 'SPARE TYRE, JACK POINTS & KEY FUSES' @(251, 191, 36) @(
    @('Jack Points',   'Place scissor jack ONLY on side-sill frame notches'),
    @('Lug Nut Order', 'Loosen slightly before lifting; tighten STAR pattern (103 Nm)'),
    @('Spare Tyre',    'Check spare pressure: 220 kPa (32 PSI) before trips'),
    @('Key Fuses',     '15A ACC/12V | 15A Radio/Light | 10A Horn | 20A Wiper'),
    @('Power Fuses',   '30A A/C Blower  |  15A EFI Fuel Pump  |  30A Radiator Fan')
) '..\Buloo\page_car_6.ini' '..\Buloo\page_car_8.ini' @{ label='OPEN MAINTENANCE & ROADTAX TRACKER'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"' } 175 12.0 ''

# CAR 8/10: PLUS HIGHWAY TOLL FARE CHECKER (CLASS 1 MYVI - FROM PAGOH / MUAR)
Build-SingleInfoCard 'car_8' 'car' 'CAR 8/10' 'PLUS TOLL FARE CHECKER (CLASS 1 - PAGOH)' @(56, 189, 248) @(
    @('Ayer Keroh',  'RM 6.07  (Return: RM 12.14)  |  ~60 km'),
    @('Seremban',    'RM 13.68 (Return: RM 27.36)  |  ~125 km'),
    @('Sg Besi KL',  'RM 18.94 (Return: RM 37.88)  |  ~175 km'),
    @('Yong Peng',   'RM 5.43  (Return: RM 10.86)  |  ~45 km'),
    @('Skudai / JB', 'RM 14.27 (Return: RM 28.54)  |  ~135 km')
) '..\Buloo\page_car_7.ini' '..\Buloo\page_car_9.ini' @{ label='OPEN INTERACTIVE TOLL & TRIP CHECKER'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_toll.mscr"' } 180 12.5 'v33_toll_checker.png'

# CAR 9/10: EMERGENCY CONTACTS - MUAR & TANGKAK (POLICE, BOMBA, HOSPITAL, PLUS)
Build-SingleInfoCard 'car_9' 'car' 'CAR 9/10' 'EMERGENCY CONTACTS (MUAR & TANGKAK)' @(248, 68, 68) @(
    @('MERS 999',    '999  (Police / Ambulance / Bomba - Nationwide)'),
    @('Polis IPD',   'Muar: 06-952 6222   |   Tangkak: 06-978 1222'),
    @('Bomba BBP',   'Muar: 06-955 5994   |   Tangkak: 06-978 3444'),
    @('Hospital',    'HPSF Muar: 06-956 4000  |  Tangkak: 06-978 2792'),
    @('Road Assist', 'PLUS: 1800-88-0000  |  Perodua: 1800-88-5555')
) '..\Buloo\page_car_8.ini' '..\Buloo\page_car_10.ini' @{ label='MALAYSIA PUBLIC HOLIDAYS (2026 - 2027)'; newIni='..\Buloo\page_holiday_1.ini' } 170 12.5 'v33_emergency_muar.png'

# CAR 10/10: JPJ AWAS (AES) CAMERAS & COMMON SPEEDTRAP HOTSPOTS (PLUS E2)
Build-SingleInfoCard 'car_10' 'car' 'CAR 10/10' 'JPJ AWAS (AES) & SPEEDTRAP ZONES (E2)' @(251, 146, 60) @(
    @('Pagoh (JHR)',   'KM 146.8 SB & KM 151.4 NB  [AWAS Fixed - 110 km/h]'),
    @('Jasin (MLK)',   'KM 184.2 NB & KM 185.0 SB  [AWAS Fixed - 110 km/h]'),
    @('Alor Gajah',    'KM 214.4 NB & SB  [AWAS Fixed - 110 km/h]'),
    @('Kajang / KL',   'KM 301.6 NB [90 km/h!] | SKVE KM 6.6 [80] | LEKAS 21'),
    @('JB / Mobile',   'JB KM 1.0 | Mobile traps: Tangkak, Ayer Keroh, Yong Peng')
) '..\Buloo\page_car_9.ini' '..\Buloo\page_car_1.ini' @{ label='LAUNCH 7WAYS GPS (WITH AWAS CAMERA ALERTS)'; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_altnav.mscr"' } 165 11.8 'v33_awas_speedtrap.png'

# ==============================================================================
# 10. GIANT NIGHT CLOCK PAGE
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
$cIni.Add("Accelerated = yes"); $cIni.Add("TopMost = yes"); $cIni.Add("")

Add-TopNavBar $cBg $cPrev $cIni 'clock' $true 'clock' 'NIGHT HUD' $true
Save-Bmp24 $cBg "$assetsOut\bg_clock.bmp"

$cIni.Add("TIME")
$cIni.Add("x = 200"); $cIni.Add("y = 98"); $cIni.Add("Interval = 1000"); $cIni.Add("Format = HH:mm")
$cIni.Add("Color = F5B971"); $cIni.Add("Size = 152"); $cIni.Add("Weight = 700"); $cIni.Add("CreateFont"); $cIni.Add("")
$cIni.Add("DATE")
$cIni.Add("x = 220"); $cIni.Add("y = 285"); $cIni.Add("Format = dddd, dd MMMM yyyy")
$cIni.Add("Color = B47A40"); $cIni.Add("Size = 28"); $cIni.Add("Weight = 400"); $cIni.Add("CreateFont"); $cIni.Add("")

$dockBtns = @(
    @{ id='gps';     label='7WAYS GPS';   x=26;  w=178; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_altnav.mscr"' },
    @{ id='speedo';  label='SPEEDOMETER'; x=216; w=178; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_speedo.mscr"' },
    @{ id='holiday'; label='MY HOLIDAYS'; x=406; w=178; newIni='..\Buloo\page_holiday_1.ini' },
    @{ id='exit';    label='EXIT RADIO';  x=596; w=178; cmd='"\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_exit.mscr"' }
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
# 11. BOOT ENTRY SysInfoSettings.ini -> LANDS DIRECTLY ON PRAYER TIMES (MASJID 1)
# ==============================================================================
[System.IO.File]::WriteAllText("$bulooOut\SysInfoSettings.ini", "page_prayer_1.ini", [System.Text.Encoding]::Unicode)

Write-Output "Myvi Car OS v3.3 build complete!"
$inis = Get-ChildItem "$bulooOut\page_*.ini"
$bmps = Get-ChildItem "$assetsOut\*.bmp"
$scrs = Get-ChildItem "$scriptsOut\*.mscr"
Write-Output ("Generated {0} INI pages, {1} 24-bit BMPs, {2} MortScripts, solat_chime.wav ({3} B)." -f $inis.Count, $bmps.Count, $scrs.Count, (Get-Item "$prayerOut\solat_chime.wav").Length)
