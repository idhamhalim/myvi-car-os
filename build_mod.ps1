$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$base = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$mioMenu = "$base\extracted\MioMenuQ\MioMenuQ-master\Menu"
$tcmdDir = "$base\extracted\tcmd"
$tcpmpSrc = "$base\extracted\tcpmp"
$noniSrc = "$base\extracted\nonigps\NoniGPSPlot"
$noniDlls = "$base\extracted\nonidlls"
$prayerSrc = "$base\prayer_data"
$stage = "$base\stage"

# Clean and create staging directories
if (Test-Path $stage) { Remove-Item $stage -Recurse -Force }
$modMenu = "$stage\ModMenu"
$res480Dir = "$modMenu\res480"
$assetsDir = "$modMenu\assets"
$tcOut = "$modMenu\Tools\TotalCommander"
$tcpmpOut = "$modMenu\Tools\TCPMP"
$speedoOut = "$modMenu\Tools\Speedometer"
$prayerOut = "$modMenu\Prayer"
$scriptsOut = "$modMenu\Tools\Scripts"
$bulooOverlay = "$stage\Buloo_overlay"
$altNavDir = "$stage\AltNav"

foreach ($d in @($modMenu, $res480Dir, $assetsDir, $tcOut, $tcpmpOut, $speedoOut, $prayerOut, $scriptsOut, $bulooOverlay, $altNavDir)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

function Write-AsciiFile([string]$path, [string]$text) {
    [System.IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n").Replace("`n", "`r`n"), [System.Text.Encoding]::ASCII)
}

function Write-UnicodeFile([string]$path, [string]$text) {
    [System.IO.File]::WriteAllText($path, $text.Replace("`r`n", "`n").Replace("`n", "`r`n"), [System.Text.Encoding]::Unicode)
}

# 1. Core WinCE ARM binaries
Copy-Item "$mioMenu\menu.exe" "$modMenu\menu.exe"
Copy-Item "$mioMenu\menu.exe" "$res480Dir\menu.exe"
Copy-Item "$mioMenu\MortScript.exe" "$scriptsOut\MortScript.exe"
Copy-Item "$mioMenu\MortScript.exe" "$bulooOverlay\MortScript.exe"
Copy-Item "$mioMenu\startmenu.exe" "$bulooOverlay\buloo.exe"

# Total Commander CE ARM
Copy-Item "$tcmdDir\000cecmd.002" "$tcOut\cecmd.exe"
Copy-Item "$tcmdDir\registry.004" "$tcOut\registry.tfx"
Copy-Item "$tcmdDir\00000ftp.003" "$tcOut\ftp.tfx"
Copy-Item "$tcmdDir\00000LAN.005" "$tcOut\lan.tfx"
Copy-Item "$tcmdDir\CECMD_~2.001" "$tcOut\cecmd.htm"

# TCPMP Media Player (WinCE ARM) — PNA-safe subset (no GAPI/ATI/Intel hardware plugins)
$tcpmpMap = @{
    'splitter.001'='splitter.plg'; '00common.003'='common.dll';
    'INTERF~1.004'='interface.plg'; '00000mpc.005'='mpc.plg'; '000mpeg4.006'='mpeg4.plg';
    '00000mp3.007'='mp3.plg'; '000mpeg1.008'='mpeg1.plg'; '00000amr.009'='amr.plg';
    'matroska.011'='matroska.plg'; 'vorbishq.012'='vorbishq.plg';
    '0copying.014'='copying.txt'; '000tcpmp.015'='tcpmp.htm';
    'PLAYER~2.016'='player.exe'
}
foreach ($kv in $tcpmpMap.GetEnumerator()) {
    if (Test-Path "$tcpmpSrc\$($kv.Key)") {
        Copy-Item "$tcpmpSrc\$($kv.Key)" "$tcpmpOut\$($kv.Value)"
    }
}

# NoniGPSPlot GPS Speedometer (WinCE ARM) + WinCE PNA compatibility DLLs
Copy-Item "$noniSrc\*" $speedoOut -Recurse -Force
Copy-Item "$noniDlls\*" $speedoOut -Force

# JAKIM e-Solat Prayer Times database (14 Malaysian zones, default JHR04 Muar)
Copy-Item "$prayerSrc\*.ini" $prayerOut -Force
Write-AsciiFile "$prayerOut\config.ini" "[Settings]`nZone=JHR04"

# Include 1-click PC updater for future years / custom JAKIM zones
Copy-Item "$base\fetch_jakim.ps1" "$prayerOut\Update_JAKIM_Zones.ps1" -Force
Write-AsciiFile "$prayerOut\Update_JAKIM_Zones.bat" @'
@echo off
echo Updating JAKIM e-Solat prayer times into this Prayer folder...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$s = Get-Content '%~dp0Update_JAKIM_Zones.ps1' -Raw; $s = $s -replace 'C:\\Users\\iddy9\\.gemini\\antigravity\\scratch\\myvi-nav-mod\\prayer_data', '%~dp0'; Invoke-Expression $s"
pause
'@

# MortScript runner stubs for every dashboard action
$scriptNames = @('launch_music', 'launch_speedo', 'launch_media', 'launch_prayer', 'launch_altnav', 'launch_explorer', 'launch_sysinfo', 'launch_exit')
foreach ($sn in $scriptNames) {
    Copy-Item "$mioMenu\startmenu.exe" "$scriptsOut\$sn.exe"
}

# 2. MortScript Bootloader & Action Scripts (Zero SD-card writes on boot!)
Write-AsciiFile "$bulooOverlay\buloo.mscr" @'
# Myvi Lagi Best Modern Dashboard Bootloader v2.2 (Read-Only Safe + English Locale)
ErrorLevel("off")
RegWriteString("HKCU", "ControlPanel\International", "Locale", "00000409")
RegWriteDWord("HKLM", "nls", "DefaultLCID", 1033)
RegWriteDWord("HKLM", "nls", "SystemLCID", 1033)
ErrorLevel("warn")

menu800 = "\SDMMC\ModMenu\menu.exe"
menu480 = "\SDMMC\ModMenu\res480\menu.exe"
origExe = "\SDMMC\Buloo\buloo_orig.exe"

If(Not FileExists(menu800))
    If(FileExists(origExe))
        Run(origExe)
    EndIf
    Exit
EndIf

If(ProcExists("menu.exe"))
    Kill("menu.exe")
    Sleep(200)
EndIf

w = ScreenWidth()
If(w >= 700)
    RunWait(menu800)
Else
    If(FileExists(menu480))
        RunWait(menu480)
    Else
        RunWait(menu800)
    EndIf
EndIf
'@

Write-AsciiFile "$scriptsOut\launch_music.mscr" @'
# Direct Music Player - launches TCPMP directly with SD music playlist
exe = "\SDMMC\ModMenu\Tools\TCPMP\player.exe"
pl  = "\SDMMC\ModMenu\music.m3u"
If(FileExists(exe))
    If(FileExists(pl))
        Run(exe, """" & pl & """")
    Else
        Run(exe)
    EndIf
Else
    Message("TCPMP Media Player (player.exe) not found!", "Direct Music")
EndIf
'@

Write-AsciiFile "$scriptsOut\launch_speedo.mscr" @'
# Launch NoniGPSPlot Digital GPS Speedometer & HUD
exe = "\SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe"
If(FileExists(exe))
    Run(exe)
Else
    Message("GPS Speedometer (NoniGPSPlot.exe) not found!", "GPS Speedometer")
EndIf
'@

Write-AsciiFile "$scriptsOut\launch_media.mscr" @'
# Launch TCPMP Offline Audio & Video Player
exe = "\SDMMC\ModMenu\Tools\TCPMP\player.exe"
If(FileExists(exe))
    Run(exe)
Else
    Message("TCPMP Media Player (player.exe) not found!", "Media Player")
EndIf
'@

Write-AsciiFile "$scriptsOut\launch_prayer.mscr" @'
# JAKIM e-Solat Offline Prayer Times Viewer (MortScript 4.x Compatible)
pDir = "\SDMMC\ModMenu\Prayer"
cfgFile = pDir \ "config.ini"

zone = IniRead(cfgFile, "Settings", "Zone")
If(zone eq "")
    zone = "JHR04"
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

    todayKey = FormatTime("m-d")
    todayDisp = FormatTime("d/m/Y")
    nowHM = FormatTime("H:i")

    rec = IniRead(iniFile, "PrayerTimes", todayKey)
    If(rec eq "")
        Message("No prayer data found for " & todayKey & " in " & zone & ".ini", "JAKIM Prayer Times")
        Exit
    EndIf

    # Parse pipe-separated fields using Part() (supported in all MortScript 4.x)
    hijri   = Part(rec, "|", 1)
    imsak   = Part(rec, "|", 2)
    fajr    = Part(rec, "|", 3)
    syuruk  = Part(rec, "|", 4)
    dhuhr   = Part(rec, "|", 5)
    asr     = Part(rec, "|", 6)
    maghrib = Part(rec, "|", 7)
    isha    = Part(rec, "|", 8)

    # Determine next upcoming prayer
    nextP = "Subuh (" & fajr & " tomorrow)"
    If(nowHM lt fajr)
        nextP = "Subuh at " & fajr
    ElseIf(nowHM lt syuruk)
        nextP = "Syuruk at " & syuruk
    ElseIf(nowHM lt dhuhr)
        nextP = "Zohor at " & dhuhr
    ElseIf(nowHM lt asr)
        nextP = "Asar at " & asr
    ElseIf(nowHM lt maghrib)
        nextP = "Maghrib at " & maghrib
    ElseIf(nowHM lt isha)
        nextP = "Isyak at " & isha
    EndIf

    msg = "JAKIM e-Solat: " & zoneLabel & "^NL^"
    msg = msg & "Date: " & todayDisp & "  |  Hijri: " & hijri & "  |  Now: " & nowHM & "^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "Imsak   : " & imsak & "      Subuh   : " & fajr & "^NL^"
    msg = msg & "Syuruk  : " & syuruk & "      Zohor   : " & dhuhr & "^NL^"
    msg = msg & "Asar    : " & asr & "      Maghrib : " & maghrib & "^NL^"
    msg = msg & "Isyak   : " & isha & "^NL^"
    msg = msg & "----------------------------------------^NL^"
    msg = msg & "NEXT: " & nextP & "^NL^^NL^"
    msg = msg & "Tap YES to change JAKIM zone, or NO to close."

    ans = Question(msg, "Waktu Solat JAKIM (" & zone & ")", "YesNo")
    If(ans = YES)
        idx = Choice("Select JAKIM Zone", "Choose your prayer time zone:", "JHR04 - Muar / Batu Pahat / Segamat", "JHR02 - Johor Bahru / Kulai", "MLK01 - Melaka", "NGS02 - Seremban / Port Dickson", "WLY01 - Kuala Lumpur / Putrajaya", "SGR01 - Selangor (Shah Alam / PJ)", "PRK02 - Ipoh / Kuala Kangsar", "PNG01 - Pulau Pinang", "PHG02 - Kuantan / Pekan", "KTN01 - Kota Bharu", "TRG01 - Kuala Terengganu", "KDH01 - Alor Setar", "SBH07 - Kota Kinabalu", "SWK08 - Kuching")
        If(idx = 0)
            Exit
        ElseIf(idx = 1)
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
    Else
        Exit
    EndIf
EndWhile
'@

Write-AsciiFile "$scriptsOut\launch_altnav.mscr" @'
altDir = "\SDMMC\AltNav"
found = ""
If(FileExists(altDir \ "iGO.exe"))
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
    If(ProcExists("menu.exe"))
        Kill("menu.exe")
        Sleep(200)
    EndIf
    Run(found)
Else
    Message("No alternative GPS installed yet.^NL^^NL^Copy a WinCE ARM GPS app (iGO Primo, Papago, or Navitel) into the AltNav folder on this SD card.", "Alt GPS Slot")
EndIf
'@

Write-AsciiFile "$scriptsOut\launch_explorer.mscr" @'
If(FileExists("\Windows\explorer.exe"))
    Run("\Windows\explorer.exe")
Else
    Message("Windows CE Explorer not found in \Windows\", "WinCE Desktop")
EndIf
'@

Write-AsciiFile "$scriptsOut\launch_sysinfo.mscr" @'
w = ScreenWidth()
h = ScreenHeight()
freeMem = FreeMemory() / 1024
totMem = TotalMemory() / 1024
sdFree = FreeDiskSpace("\SDMMC", MB)
sdTot = TotalDiskSpace("\SDMMC", MB)
zone = IniRead("\SDMMC\ModMenu\Prayer\config.ini", "Settings", "Zone")
If(zone eq "")
    zone = "JHR04"
EndIf

msg = "MYVI LAGI BEST - SYSTEM INFO^NL^"
msg = msg & "----------------------------^NL^"
msg = msg & "Screen: " & w & " x " & h & "^NL^"
msg = msg & "RAM Free: " & freeMem & " KB / " & totMem & " KB^NL^"
msg = msg & "SDMMC Free: " & sdFree & " MB / " & sdTot & " MB^NL^"
msg = msg & "JAKIM Zone: " & zone & "^NL^"
msg = msg & "Launcher: ModMenu v2.0 (WinCE ARM)"
Message(msg, "System Info")
'@

Write-AsciiFile "$scriptsOut\launch_exit.mscr" @'
If(ProcExists("menu.exe"))
    Kill("menu.exe")
EndIf
'@

Write-AsciiFile "$altNavDir\README.txt" @'
ALT GPS SLOT - MYVI LAGI BEST MOD
=================================
To run a newer offline GPS app (such as iGO Primo or Papago for WinCE ARM):
1. Copy the WinCE ARM navigation app folder contents into this AltNav folder.
2. Make sure the main executable is named one of:
   - iGO.exe / Primo.exe / MobileNavigator.exe / Papago.exe / Navitel.exe
3. Tap "Alt GPS Slot" on your Myvi dashboard!
'@

# 3. Modern Dark-Mode 4x2 Car Dashboard UI Renderer (800x480 + 480x272)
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
    $pen = New-Object System.Drawing.Pen($accent, [Math]::Max(2.2, $sz * 0.08))
    $pen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.EndCap = [System.Drawing.Drawing2D.LineCap]::Round
    $pen.LineJoin = [System.Drawing.Drawing2D.LineJoin]::Round
    $brush = New-Object System.Drawing.SolidBrush($accent)
    $softBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(38, $accent.R, $accent.G, $accent.B))

    $badgeR = $sz * 0.72
    $g.FillEllipse($softBrush, $cx - $badgeR, $cy - $badgeR, $badgeR * 2, $badgeR * 2)

    switch ($iconType) {
        'music' {
            # Sleek double-beamed music note icon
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
            # Play triangle inside circle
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
            # Crescent moon + star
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
        'exit' {
            $pr = $sz * 0.34
            $g.DrawArc($pen, $cx - $pr, $cy - $pr + $sz * 0.04, $pr * 2, $pr * 2, -55, 290)
            $g.DrawLine($pen, $cx, $cy - $sz * 0.42, $cx, $cy - $sz * 0.02)
        }
    }
    $pen.Dispose(); $brush.Dispose(); $softBrush.Dispose()
}

function Build-Dashboard([int]$W, [int]$H, [string]$tag) {
    $scale = $W / 800.0
    $topH = [int][Math]::Round(58 * $scale)
    $padX = [int][Math]::Round(22 * $scale)
    $gapX = [int][Math]::Round(14 * $scale)
    $gapY = [int][Math]::Round(16 * $scale)
    $padTop = $topH + [int][Math]::Round(22 * $scale)
    $padBot = [int][Math]::Round(22 * $scale)

    $tileW = [int][Math]::Floor(($W - 2 * $padX - 3 * $gapX) / 4)
    $tileH = [int][Math]::Floor(($H - $padTop - $padBot - $gapY) / 2)

    $bg = New-Object System.Drawing.Bitmap($W, $H)
    $g = [System.Drawing.Graphics]::FromImage($bg)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $bgRect = New-Object System.Drawing.Rectangle(0, 0, $W, $H)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        $bgRect,
        [System.Drawing.Color]::FromArgb(11, 15, 24),
        [System.Drawing.Color]::FromArgb(20, 29, 46),
        45.0
    )
    $g.FillRectangle($bgBrush, $bgRect)
    $bgBrush.Dispose()

    $barBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(220, 14, 20, 32))
    $g.FillRectangle($barBrush, 0, 0, $W, $topH)
    $barBrush.Dispose()

    $accentPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 0, 210, 255), [Math]::Max(1, [int][Math]::Round(2 * $scale)))
    $g.DrawLine($accentPen, 0, $topH, $W, $topH)
    $accentPen.Dispose()

    $brandFont = New-Object System.Drawing.Font('Segoe UI', [float](14 * $scale), [System.Drawing.FontStyle]::Bold)
    $subFont = New-Object System.Drawing.Font('Segoe UI', [float](9.5 * $scale), [System.Drawing.FontStyle]::Regular)
    $whiteBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(240, 246, 252))
    $cyanBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(0, 210, 255))
    $mutedBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(145, 160, 185))

    $dotSz = [int][Math]::Round(10 * $scale)
    $g.FillEllipse($cyanBrush, $padX, [int](($topH - $dotSz) / 2), $dotSz, $dotSz)
    $g.DrawString('MYVI LAGI BEST', $brandFont, $whiteBrush, $padX + [int](18 * $scale), [int](10 * $scale))
    $g.DrawString('MODERN NAV OS  •  TAP HERE FOR SYS INFO', $subFont, $mutedBrush, $padX + [int](18 * $scale), [int](33 * $scale))

    $brandFont.Dispose(); $subFont.Dispose(); $whiteBrush.Dispose(); $cyanBrush.Dispose(); $mutedBrush.Dispose()
    $g.Dispose()

    $bgFile = "assets\bg_$tag.bmp"
    Save-Bmp24 $bg "$modMenu\$bgFile"

    # Header System Info invisible-blend button (tapping top-left MYVI header opens System Info)
    $hdrW = [int][Math]::Round(360 * $scale)
    $hdrH = $topH - 2
    $hdrBmp = New-Object System.Drawing.Bitmap($hdrW, $hdrH)
    $hg = [System.Drawing.Graphics]::FromImage($hdrBmp)
    $hg.DrawImage($bg, (New-Object System.Drawing.Rectangle(0,0,$hdrW,$hdrH)), (New-Object System.Drawing.Rectangle(0,0,$hdrW,$hdrH)), [System.Drawing.GraphicsUnit]::Pixel)
    $hg.Dispose()
    Save-Bmp24 $hdrBmp "$modMenu\assets\hdr_sysinfo_$tag.bmp"
    $hdrBmp.Dispose()

    $preview = $bg.Clone()
    $pg = [System.Drawing.Graphics]::FromImage($preview)
    $pg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias

    # 8 Modern Tiles (4x2 Grid)
    $tiles = @(
        @{ id='music';   title='Direct Music'; sub='Play SD Music';     icon='music';   color=@(16, 204, 154);  cmd='\SDMMC\ModMenu\Tools\Scripts\launch_music.exe' },
        @{ id='speedo';  title='Speedometer';  sub='Live GPS & HUD';    icon='speedo';  color=@(34, 211, 238);  cmd='\SDMMC\ModMenu\Tools\Scripts\launch_speedo.exe' },
        @{ id='media';   title='Media Player'; sub='MP3 & Video';       icon='media';   color=@(251, 146, 60);  cmd='\SDMMC\ModMenu\Tools\Scripts\launch_media.exe' },
        @{ id='prayer';  title='Prayer Times'; sub='JAKIM e-Solat';     icon='prayer';  color=@(52, 211, 153);  cmd='\SDMMC\ModMenu\Tools\Scripts\launch_prayer.exe' },
        @{ id='altnav';  title='Alt GPS Slot'; sub='iGO / Papago';      icon='map';     color=@(56, 189, 248);  cmd='\SDMMC\ModMenu\Tools\Scripts\launch_altnav.exe' },
        @{ id='files';   title='File Manager'; sub='Total Commander';   icon='files';   color=@(251, 191, 36);  cmd='\SDMMC\ModMenu\Tools\TotalCommander\cecmd.exe' },
        @{ id='desktop'; title='WinCE Desk';   sub='Explorer & Tools';  icon='desktop'; color=@(167, 139, 250); cmd='\SDMMC\ModMenu\Tools\Scripts\launch_explorer.exe' },
        @{ id='exit';    title='Exit to Radio';sub='Factory Audio';     icon='exit';    color=@(248, 113, 113); cmd='\SDMMC\ModMenu\Tools\Scripts\launch_exit.exe' }
    )

    $iniLines = [System.Collections.Generic.List[string]]::new()
    $iniLines.Add("GLOBALSETTINGS")
    $iniLines.Add("ShowMessage = 0")
    $iniLines.Add("QuitOnDoubleClick = no")
    $iniLines.Add("X = 0")
    $iniLines.Add("Y = 0")
    $iniLines.Add("Width = $W")
    $iniLines.Add("Height = $H")
    $iniLines.Add("Arrange = No")
    $iniLines.Add("BackgroundBitmap = $bgFile")
    $iniLines.Add("StartUpAnimation = NoAnimation")
    $iniLines.Add("ShutDownAnimation = NoAnimation")
    $iniLines.Add("Accelerated = yes")
    $iniLines.Add("TopMost = no")
    $iniLines.Add("")

    # Header tap -> System Info
    $iniLines.Add("BITMAPBUTTON")
    $iniLines.Add("x = 0")
    $iniLines.Add("y = 0")
    $iniLines.Add("Width = $hdrW")
    $iniLines.Add("Height = $hdrH")
    $iniLines.Add("Command = \SDMMC\ModMenu\Tools\Scripts\launch_sysinfo.exe")
    $iniLines.Add("QuitOnExecute = no")
    $iniLines.Add("BitmapNormal = assets\hdr_sysinfo_$tag.bmp")
    $iniLines.Add("BitmapPushed = assets\hdr_sysinfo_$tag.bmp")
    $iniLines.Add("")

    # Live Digital Clock & Date
    $timeSize = [int][Math]::Max(12, [Math]::Round(22 * $scale))
    $dateSize = [int][Math]::Max(9, [Math]::Round(11 * $scale))
    $iniLines.Add("TIME")
    $iniLines.Add("x = -" + [int][Math]::Round(22 * $scale))
    $iniLines.Add("y = " + [int][Math]::Round(8 * $scale))
    $iniLines.Add("Interval = 1000")
    $iniLines.Add("Format = HH:mm")
    $iniLines.Add("Color = F4F8FF")
    $iniLines.Add("Size = $timeSize")
    $iniLines.Add("Weight = 700")
    $iniLines.Add("CreateFont")
    $iniLines.Add("")
    $iniLines.Add("DATE")
    $iniLines.Add("x = -" + [int][Math]::Round(22 * $scale))
    $iniLines.Add("y = " + [int][Math]::Round(36 * $scale))
    $iniLines.Add("Format = dd MMM yyyy")
    $iniLines.Add("Color = 94A3B8")
    $iniLines.Add("Size = $dateSize")
    $iniLines.Add("Weight = 400")
    $iniLines.Add("CreateFont")
    $iniLines.Add("")

    for ($i = 0; $i -lt $tiles.Count; $i++) {
        $t = $tiles[$i]
        $col = $i % 4
        $row = [int][Math]::Floor($i / 4)
        $tx = $padX + $col * ($tileW + $gapX)
        $ty = $padTop + $row * ($tileH + $gapY)
        $accent = [System.Drawing.Color]::FromArgb($t.color[0], $t.color[1], $t.color[2])

        foreach ($state in @('normal', 'pushed')) {
            $tbmp = New-Object System.Drawing.Bitmap($tileW, $tileH)
            $tg = [System.Drawing.Graphics]::FromImage($tbmp)
            $tg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
            $tg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

            $srcRect = New-Object System.Drawing.Rectangle($tx, $ty, $tileW, $tileH)
            $dstRect = New-Object System.Drawing.Rectangle(0, 0, $tileW, $tileH)
            $tg.DrawImage($bg, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)

            $rad = [Math]::Max(8, [int][Math]::Round(15 * $scale))
            $cardPath = New-RoundedRectPath 1 1 ($tileW - 3) ($tileH - 3) $rad
            if ($state -eq 'normal') {
                $cTop = [System.Drawing.Color]::FromArgb(30, 41, 59)
                $cBot = [System.Drawing.Color]::FromArgb(20, 28, 44)
                $borderCol = [System.Drawing.Color]::FromArgb(55, 72, 100)
            } else {
                $cTop = [System.Drawing.Color]::FromArgb(45, 62, 88)
                $cBot = [System.Drawing.Color]::FromArgb(30, 44, 66)
                $borderCol = $accent
            }
            $cBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
                (New-Object System.Drawing.Rectangle(0, 0, $tileW, $tileH)),
                $cTop, $cBot, 90.0
            )
            $tg.FillPath($cBrush, $cardPath)
            $cBrush.Dispose()

            $tg.SetClip($cardPath)
            $topBarBrush = New-Object System.Drawing.SolidBrush($accent)
            $tg.FillRectangle($topBarBrush, 0, 0, $tileW, [Math]::Max(3, [int][Math]::Round(4 * $scale)))
            $topBarBrush.Dispose()
            $tg.ResetClip()

            $bPen = New-Object System.Drawing.Pen($borderCol, [Math]::Max(1, [int][Math]::Round(1.5 * $scale)))
            $tg.DrawPath($bPen, $cardPath)
            $bPen.Dispose()
            $cardPath.Dispose()

            $iconSz = 40 * $scale
            Draw-TileIcon $tg $t.icon ($tileW / 2.0) ($tileH * 0.36) $iconSz $accent

            $sf = New-Object System.Drawing.StringFormat
            $sf.Alignment = [System.Drawing.StringAlignment]::Center
            $tFont = New-Object System.Drawing.Font('Segoe UI', [float][Math]::Max(8.0, 12.5 * $scale), [System.Drawing.FontStyle]::Bold)
            $sFont = New-Object System.Drawing.Font('Segoe UI', [float][Math]::Max(6.5, 9.0 * $scale), [System.Drawing.FontStyle]::Regular)
            $tBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(245, 248, 255))
            $sBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(148, 163, 184))

            $tg.DrawString($t.title, $tFont, $tBrush, [System.Drawing.RectangleF]::new(4, $tileH * 0.65, $tileW - 8, 26 * $scale), $sf)
            $tg.DrawString($t.sub, $sFont, $sBrush, [System.Drawing.RectangleF]::new(4, $tileH * 0.80, $tileW - 8, 20 * $scale), $sf)

            $sf.Dispose(); $tFont.Dispose(); $sFont.Dispose(); $tBrush.Dispose(); $sBrush.Dispose()
            $tg.Dispose()

            $outBmp = "assets\btn_$($t.id)_${tag}_${state}.bmp"
            Save-Bmp24 $tbmp "$modMenu\$outBmp"

            if ($state -eq 'normal') { $pg.DrawImage($tbmp, $tx, $ty) }
            $tbmp.Dispose()
        }

        $iniLines.Add("BITMAPBUTTON")
        $iniLines.Add("x = $tx")
        $iniLines.Add("y = $ty")
        $iniLines.Add("Width = $tileW")
        $iniLines.Add("Height = $tileH")
        $iniLines.Add("Command = $($t.cmd)")
        $iniLines.Add("QuitOnExecute = no")
        $iniLines.Add("BitmapNormal = assets\btn_$($t.id)_${tag}_normal.bmp")
        $iniLines.Add("BitmapPushed = assets\btn_$($t.id)_${tag}_pushed.bmp")
        $iniLines.Add("")
    }

    if ($tag -eq '800x480') {
        $pf1 = New-Object System.Drawing.Font('Segoe UI', 19, [System.Drawing.FontStyle]::Bold)
        $pf2 = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Regular)
        $pb1 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(244, 248, 255))
        $pb2 = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(148, 163, 184))
        $psf = New-Object System.Drawing.StringFormat; $psf.Alignment = [System.Drawing.StringAlignment]::Far
        $pg.DrawString('09:38', $pf1, $pb1, [System.Drawing.RectangleF]::new(620, 6, 158, 32), $psf)
        $pg.DrawString('29 Nov 2026', $pf2, $pb2, [System.Drawing.RectangleF]::new(620, 34, 158, 20), $psf)
        $pf1.Dispose(); $pf2.Dispose(); $pb1.Dispose(); $pb2.Dispose(); $psf.Dispose()
        $preview.Save("$base\dashboard_v2_preview_800x480.png", [System.Drawing.Imaging.ImageFormat]::Png)
    }

    $pg.Dispose(); $preview.Dispose(); $bg.Dispose()
    Write-UnicodeFile "$modMenu\dashboard_$tag.ini" ($iniLines -join "`n")
}

Build-Dashboard 800 480 '800x480'
Build-Dashboard 480 272 '480x272'
Write-UnicodeFile "$modMenu\SysInfoSettings.ini" "dashboard_800x480.ini"

# Create res480 INI with relative ..\assets\ paths so 480x272 needs zero writes
$ini480 = [System.IO.File]::ReadAllText("$modMenu\dashboard_480x272.ini", [System.Text.Encoding]::Unicode)
$ini480 = $ini480.Replace("= assets\", "= ..\assets\")
Write-UnicodeFile "$res480Dir\dashboard_480x272.ini" $ini480
Write-UnicodeFile "$res480Dir\SysInfoSettings.ini" "dashboard_480x272.ini"

Write-Output "ModMenu v2.0 build complete!"
Get-ChildItem $stage -Recurse | Measure-Object -Property Length -Sum | Format-Table Count, Sum -AutoSize
