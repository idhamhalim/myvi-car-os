param(
    [string]$SdRoot = 'F:\',
    [switch]$VerifyOnly
)

$ErrorActionPreference = 'Stop'
$stage = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod\stage_v32'
$bulooDst   = Join-Path $SdRoot 'Buloo'
$assetsDst  = Join-Path $bulooDst 'v3assets'
$weatherDst = Join-Path $SdRoot 'ModMenu\Weather'
$scriptsDst = Join-Path $SdRoot 'ModMenu\Tools\Scripts'

if (-not (Test-Path $bulooDst)) {
    Write-Error "SD card Buloo directory not found at $bulooDst"
    exit 1
}

if (-not $VerifyOnly) {
    # 1. Fast-sync v3assets (only copy changed/new BMPs and remove stale ones)
    New-Item -ItemType Directory -Force -Path $assetsDst | Out-Null
    $srcBmps = Get-ChildItem "$stage\Buloo\v3assets\*.bmp"
    $srcMap = @{}
    foreach ($sb in $srcBmps) { $srcMap[$sb.Name] = $sb }
    Get-ChildItem "$assetsDst\*.bmp" -ErrorAction SilentlyContinue | ForEach-Object {
        if (-not $srcMap.ContainsKey($_.Name)) { Remove-Item $_.FullName -Force }
    }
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
        if ($needCopy) { Copy-Item $sb.FullName $dstFile -Force }
    }
    Remove-Item "$bulooDst\page_*.ini" -Force -ErrorAction SilentlyContinue
    Copy-Item "$stage\Buloo\page_*.ini" $bulooDst -Force
    Copy-Item "$stage\Buloo\SysInfoSettings.ini" $bulooDst -Force

    # 2. Deploy Weather database + PC updater + MortScript viewer
    New-Item -ItemType Directory -Force -Path $weatherDst | Out-Null
    Copy-Item "$stage\ModMenu\Weather\*" $weatherDst -Force
    Copy-Item "$stage\ModMenu\Tools\Scripts\launch_weather.mscr" $scriptsDst -Force
}

# 3. Full integrity verification on SD card!
$utf16 = [System.Text.Encoding]::Unicode
$errors = 0
$iniFiles = Get-ChildItem $bulooDst -Filter 'page_*.ini' | Sort-Object Name

$sysBytes = [IO.File]::ReadAllBytes("$bulooDst\SysInfoSettings.ini")
$sysBom = ($sysBytes.Length -ge 2 -and $sysBytes[0] -eq 0xFF -and $sysBytes[1] -eq 0xFE)
$sysTarget = [IO.File]::ReadAllText("$bulooDst\SysInfoSettings.ini", $utf16).Trim()
Write-Output ("SysInfoSettings.ini -> '{0}' (UTF16-BOM={1}, TargetExists={2})" -f $sysTarget, $sysBom, (Test-Path (Join-Path $bulooDst $sysTarget)))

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
Write-Output ("Verified {0} INI pages, {1} BMPs, Weather DB={2}, launch_weather.mscr={3}, IntegrityErrors={4}" -f $iniFiles.Count, $bmpCount, (Test-Path "$weatherDst\weather.ini"), (Test-Path "$scriptsDst\launch_weather.mscr"), $errors)
if ($errors -gt 0) { exit 2 }
