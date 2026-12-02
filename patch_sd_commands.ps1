param(
    [string]$BulooDir = 'F:\Buloo',
    [string]$ScriptsDir = 'F:\ModMenu\Tools\Scripts',
    [string]$UnpackedMortScript = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod\extracted\MortScript_unpacked.exe'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $BulooDir)) {
    Write-Error "Directory not found: $BulooDir"
    exit 1
}

$replacements = [ordered]@{
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_music.exe'      = 'Command = "\SDMMC\ModMenu\Tools\TCPMP\player.exe" "\SDMMC\ModMenu\music.m3u"'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_speedo.exe'     = 'Command = \SDMMC\ModMenu\Tools\Speedometer\NoniGPSPlot.exe'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_media.exe'      = 'Command = \SDMMC\ModMenu\Tools\TCPMP\player.exe'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_explorer.exe'   = 'Command = \Windows\explorer.exe'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_exit.exe'       = 'QuitOnExecute = yes'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_prayer.exe'     = 'Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_prayer.mscr"'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_sysinfo.exe'    = 'Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_sysinfo.mscr"'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_servicelog.exe' = 'Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_servicelog.mscr"'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.exe'   = 'Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_fuelcalc.mscr"'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_game.exe'       = 'Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_game.mscr"'
    'Command = \SDMMC\ModMenu\Tools\Scripts\launch_altnav.exe'     = 'Command = "\SDMMC\ModMenu\Tools\Scripts\MortScript.exe" "\SDMMC\ModMenu\Tools\Scripts\launch_altnav.mscr"'
}

$utf16 = [System.Text.Encoding]::Unicode
$files = Get-ChildItem -Path $BulooDir -Filter 'page_*.ini' | Sort-Object Name
$totalChanges = 0

foreach ($f in $files) {
    $raw = [System.IO.File]::ReadAllText($f.FullName, $utf16)
    $lines = $raw -split "\r?\n"
    $out = [System.Collections.Generic.List[string]]::new()
    $changed = 0

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        $trimmed = $line.Trim()
        if ($replacements.Contains($trimmed)) {
            $out.Add($replacements[$trimmed])
            $changed++
        } else {
            $out.Add($line)
        }
    }

    [System.IO.File]::WriteAllText($f.FullName, ($out -join "`r`n"), $utf16)
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    $bomOk = ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE)
    $totalChanges += $changed
    Write-Output ("{0,-26} CommandsUpdated={1,2}  UTF16-BOM={2}" -f $f.Name, $changed, $bomOk)
}

if ($ScriptsDir -ne '' -and (Test-Path $ScriptsDir) -and (Test-Path $UnpackedMortScript)) {
    Copy-Item $UnpackedMortScript (Join-Path $ScriptsDir 'MortScript.exe') -Force
    $msLen = (Get-Item (Join-Path $ScriptsDir 'MortScript.exe')).Length
    Write-Output ("Replaced {0}\MortScript.exe with unpacked binary ({1} bytes)." -f $ScriptsDir, $msLen)
}

Write-Output ("Done! Updated {0} command entries across {1} INI files." -f $totalChanges, $files.Count)
