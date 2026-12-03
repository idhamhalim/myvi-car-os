param(
    [string]$SdRoot = 'F:\',
    [switch]$VerifyOnly,
    [switch]$SkipMaps
)

$ErrorActionPreference = 'Stop'
$base       = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$stage      = "$base\stage_v33"
$sevenSrc   = "$base\extracted\7ways\7ways"
$mapZip     = "$base\downloads\malaysia_7w.zip"

$bulooDst   = Join-Path $SdRoot 'Buloo'
$assetsDst  = Join-Path $bulooDst 'v3assets'
$weatherDst = Join-Path $SdRoot 'ModMenu\Weather'
$prayerDst  = Join-Path $SdRoot 'ModMenu\Prayer'
$scriptsDst = Join-Path $SdRoot 'ModMenu\Tools\Scripts'
$quranDst   = Join-Path $SdRoot 'Music\Quran'
$altNavDst  = Join-Path $SdRoot 'AltNav'

if (-not (Test-Path $bulooDst)) {
    Write-Error "SD card Buloo directory not found at $bulooDst. Insert your 32GB SDMMC card as $SdRoot and retry."
    exit 1
}

if (-not $VerifyOnly) {
    # 1. Fast MD5-diff sync of v3assets BMPs
    New-Item -ItemType Directory -Force -Path $assetsDst | Out-Null
    $srcBmps = Get-ChildItem "$stage\Buloo\v3assets\*.bmp"
    $srcMap = @{}
    foreach ($sb in $srcBmps) { $srcMap[$sb.Name] = $sb }
    Get-ChildItem "$assetsDst\*.bmp" -ErrorAction SilentlyContinue | ForEach-Object {
        if (-not $srcMap.ContainsKey($_.Name)) { Remove-Item $_.FullName -Force }
    }
    $copied = 0
    foreach ($sb in $srcBmps) {
        $dstFile = Join-Path $assetsDst $sb.Name
        $needCopy = $true
        if (Test-Path $dstFile) {
            if ((Get-Item $dstFile).Length -eq $sb.Length) {
                $h1 = (Get-FileHash $sb.FullName -Algorithm MD5).Hash
                $h2 = (Get-FileHash $dstFile -Algorithm MD5).Hash
                if ($h1 -eq $h2) { $needCopy = $false }
            }
        }
        if ($needCopy) { Copy-Item $sb.FullName $dstFile -Force; $copied++ }
    }
    Write-Output "Synced v3assets ($copied new/changed BMPs out of $($srcBmps.Count))."

    Remove-Item "$bulooDst\page_*.ini" -Force -ErrorAction SilentlyContinue
    Copy-Item "$stage\Buloo\page_*.ini" $bulooDst -Force
    Copy-Item "$stage\Buloo\SysInfoSettings.ini" $bulooDst -Force
    # Deploy persistent Nav-Tab keeper (buloo.exe [MortRunner] + MortScript.exe + buloo.mscr) + SystemInformation (menu.exe)
    Copy-Item "$stage\Buloo\buloo.exe" $bulooDst -Force
    Copy-Item "$stage\Buloo\MortScript.exe" $bulooDst -Force
    Copy-Item "$stage\Buloo\buloo.mscr" $bulooDst -Force
    Copy-Item "$stage\Buloo\menu.exe" $bulooDst -Force

    # 2. Deploy Weather, Prayer chime/holidays, MortScripts, Quran audio, Maintenance INI
    New-Item -ItemType Directory -Force -Path $weatherDst, $prayerDst, $scriptsDst, $quranDst | Out-Null
    Copy-Item "$stage\ModMenu\Weather\*" $weatherDst -Force
    Copy-Item "$stage\ModMenu\Prayer\solat_chime.wav" $prayerDst -Force
    Copy-Item "$stage\ModMenu\Prayer\holidays.ini" $prayerDst -Force
    Copy-Item "$stage\ModMenu\Tools\Scripts\*.mscr" $scriptsDst -Force
    # Deploy clean 7-file audio-only TCPMP_Audio (with language.tgz, no crashy GPU plugins)
    $tcpmpDst = Join-Path $SdRoot 'ModMenu\Tools\TCPMP_Audio'
    if (Test-Path "$stage\ModMenu\Tools\TCPMP_Audio") {
        New-Item -ItemType Directory -Force -Path $tcpmpDst | Out-Null
        Copy-Item "$stage\ModMenu\Tools\TCPMP_Audio\*" $tcpmpDst -Force
    }

    $maintDst = Join-Path $SdRoot 'ModMenu\Myvi_Maintenance.ini'
    if (-not (Test-Path $maintDst)) {
        Copy-Item "$stage\ModMenu\Myvi_Maintenance.ini" $maintDst -Force
    }
    if (-not (Test-Path "$quranDst\README_DROP_QURAN_MP3_HERE.txt")) {
        Copy-Item "$stage\Music\Quran\README_DROP_QURAN_MP3_HERE.txt" $quranDst -Force
    }
    $qAudioSrc = "$base\quran_audio"
    if (Test-Path $qAudioSrc) {
        Get-ChildItem "$qAudioSrc\*.mp3" | ForEach-Object {
            $dstMp3 = Join-Path $quranDst $_.Name
            if (-not (Test-Path $dstMp3) -or ((Get-Item $dstMp3).Length -ne $_.Length)) {
                Write-Output "Copying $($_.Name) to $quranDst..."
                Copy-Item $_.FullName $dstMp3 -Force
            }
        }
    }

    # Always sync JPJ AWAS / AES speedcam database into AltNav\speedcam\ for 7Ways GPS!
    $scSrc = "$stage\AltNav\speedcam"
    if (Test-Path $scSrc) {
        $scDst = Join-Path $altNavDst 'speedcam'
        New-Item -ItemType Directory -Force -Path $scDst | Out-Null
        Copy-Item "$scSrc\*" $scDst -Force
    }

    # 3. Deploy 7Ways Offline GPS + Malaysia OSM Maps to AltNav (skip if already installed)
    if (-not $SkipMaps) {
        New-Item -ItemType Directory -Force -Path $altNavDst | Out-Null
        if (-not (Test-Path "$altNavDst\7ways.exe")) {
            Write-Output "Installing 7Ways WinCE ARM GPS into $altNavDst..."
            Copy-Item "$sevenSrc\*" $altNavDst -Recurse -Force
        } else {
            Write-Output "7Ways GPS already present in $altNavDst."
        }
        $mapsDst = Join-Path $altNavDst 'maps'
        New-Item -ItemType Directory -Force -Path $mapsDst | Out-Null
        if (-not (Test-Path "$mapsDst\malaysia_000000.7w")) {
            Write-Output "Extracting Malaysia OSM offline maps (~1.1 GB) into $mapsDst (this takes ~1-2 min)..."
            Add-Type -AssemblyName System.IO.Compression.FileSystem
            [System.IO.Compression.ZipFile]::ExtractToDirectory($mapZip, $mapsDst)
            Write-Output "Malaysia maps extracted successfully!"
        } else {
            Write-Output "Malaysia OSM maps already present in $mapsDst."
        }
    }
}

# 4. Full integrity verification on SD card!
$utf16 = [System.Text.Encoding]::Unicode
$errors = 0
$iniFiles = Get-ChildItem $bulooDst -Filter 'page_*.ini' | Sort-Object Name

$sysBytes = [IO.File]::ReadAllBytes("$bulooDst\SysInfoSettings.ini")
$sysBom = ($sysBytes.Length -ge 2 -and $sysBytes[0] -eq 0xFF -and $sysBytes[1] -eq 0xFE)
$sysTarget = [IO.File]::ReadAllText("$bulooDst\SysInfoSettings.ini", $utf16).Trim()
Write-Output ("SysInfoSettings.ini -> '{0}' (UTF16-BOM={1}, TargetExists={2})" -f $sysTarget, $sysBom, (Test-Path (Join-Path $bulooDst $sysTarget)))
if (-not $sysBom -or -not (Test-Path (Join-Path $bulooDst $sysTarget))) { $errors++ }

foreach ($f in $iniFiles) {
    $b = [IO.File]::ReadAllBytes($f.FullName)
    $bomOk = ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE)
    if (-not $bomOk) { Write-Warning "Missing UTF-16 BOM: $($f.Name)"; $errors++ }
    $lines = ([IO.File]::ReadAllText($f.FullName, $utf16)) -split "\r?\n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $ln = $lines[$i].Trim()
        if ($ln -match '^NewIni\s*=\s*(.+)$') {
            $rel = $Matches[1].Trim()
            $nextLn = if ($i + 1 -lt $lines.Count) { $lines[$i + 1].Trim() } else { '' }
            if ($nextLn -notmatch '^ShutDownAnimation\s*=\s*NoAnimation$') {
                Write-Warning "$($f.Name):$($i+1) NewIni missing ShutDownAnimation!"
                $errors++
            }
            $resolved = [IO.Path]::GetFullPath((Join-Path $bulooDst $rel))
            if (-not (Test-Path $resolved)) { Write-Warning "$($f.Name): missing NewIni target $resolved"; $errors++ }
        }
        elseif ($ln -match '^(BackgroundBitmap|BitmapNormal|BitmapPushed)\s*=\s*(.+)$') {
            $bmpPath = Join-Path $bulooDst $Matches[2].Trim()
            if (-not (Test-Path $bmpPath)) { Write-Warning "$($f.Name): missing BMP $bmpPath"; $errors++ }
        }
        elseif ($ln -match '^Command\s*=\s*(.+)$') {
            $cmdVal = $Matches[1].Trim()
            if ($cmdVal.StartsWith('"')) {
                $parts = [regex]::Matches($cmdVal, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
                foreach ($p in $parts) {
                    if ($p -like '\SDMMC\*') {
                        $fp = $p -replace '^\\SDMMC\\', $SdRoot
                        if (-not (Test-Path $fp)) { Write-Warning "$($f.Name): missing Command path $fp"; $errors++ }
                    }
                }
            } elseif ($cmdVal -like '\SDMMC\*') {
                $fp = $cmdVal -replace '^\\SDMMC\\', $SdRoot
                if (-not (Test-Path $fp)) { Write-Warning "$($f.Name): missing Command path $fp"; $errors++ }
            }
        }
    }
}

$bmpCount = (Get-ChildItem $assetsDst -Filter '*.bmp').Count
$has7w = Test-Path "$altNavDst\7ways.exe"
$hasMap = Test-Path "$altNavDst\maps\malaysia_000000.7w"
Write-Output ("Verified {0} INI pages, {1} BMPs, Chime={2}, Holidays={3}, 7Ways={4}, MY_Maps={5}, IntegrityErrors={6}" -f $iniFiles.Count, $bmpCount, (Test-Path "$prayerDst\solat_chime.wav"), (Test-Path "$prayerDst\holidays.ini"), $has7w, $hasMap, $errors)
if ($errors -gt 0) { exit 2 }
