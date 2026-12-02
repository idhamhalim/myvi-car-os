$ErrorActionPreference = 'Stop'
$base   = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$emuDir = "$base\wince6_emu"
$vsd    = "$emuDir\VirtualSD"
$stage  = "$base\stage_v33"

Write-Output "Syncing Myvi Car OS v3.3 into WinCE VirtualSD ($vsd)..."
foreach ($d in @(
    "$vsd\Buloo\v3assets",
    "$vsd\ModMenu\Prayer",
    "$vsd\ModMenu\Weather",
    "$vsd\ModMenu\Tools\Scripts",
    "$vsd\ModMenu\Tools\TCPMP_Audio",
    "$vsd\ModMenu\Tools\Speedometer",
    "$vsd\ModMenu\Tools\TotalCommander",
    "$vsd\Music\Quran",
    "$vsd\AltNav"
)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}

# 1. Copy Buloo (menu.exe, buloo.exe, MortScript.exe, INIs, BMPs)
Copy-Item "$stage\Buloo\buloo.exe" "$vsd\Buloo\" -Force
Copy-Item "$stage\Buloo\MortScript.exe" "$vsd\Buloo\" -Force
Copy-Item "$stage\Buloo\menu.exe" "$vsd\Buloo\" -Force
Copy-Item "$stage\Buloo\SysInfoSettings.ini" "$vsd\Buloo\" -Force
Copy-Item "$stage\Buloo\v3assets\*.bmp" "$vsd\Buloo\v3assets\" -Force

# 2. Copy Prayer DBs (all 14 JAKIM zones + chime + holidays) & Weather DB
Copy-Item "$base\prayer_data\*.ini" "$vsd\ModMenu\Prayer\" -Force
Copy-Item "$stage\ModMenu\Prayer\*" "$vsd\ModMenu\Prayer\" -Force
Copy-Item "$stage\ModMenu\Weather\*" "$vsd\ModMenu\Weather\" -Force
Copy-Item "$stage\ModMenu\Myvi_Maintenance.ini" "$vsd\ModMenu\" -Force

# 3. Copy Tools (unpacked MortScript, Nitrogen + upgraded 22KB aygshell.dll, NoniGPSPlot, TotalCommander)
Copy-Item "$base\extracted\MortScript_unpacked.exe" "$vsd\ModMenu\Tools\Scripts\MortScript.exe" -Force
Copy-Item "$stage\ModMenu\Tools\TCPMP_Audio\*" "$vsd\ModMenu\Tools\TCPMP_Audio\" -Force
if (Test-Path "$base\stage\ModMenu\Tools\Speedometer") {
    Copy-Item "$base\stage\ModMenu\Tools\Speedometer\*" "$vsd\ModMenu\Tools\Speedometer\" -Recurse -Force
}
if (Test-Path "$base\stage\ModMenu\Tools\TotalCommander") {
    Copy-Item "$base\stage\ModMenu\Tools\TotalCommander\*" "$vsd\ModMenu\Tools\TotalCommander\" -Recurse -Force
}
# Copy Quran MP3s (Al-Kahfi & Al-Mulk)
if (Test-Path "$base\quran_audio") {
    Copy-Item "$base\quran_audio\*.mp3" "$vsd\Music\Quran\" -Force
}

# 4. Copy & patch \SDMMC\ -> \Storage Card\ in VirtualSD INIs (UTF-16 LE BOM) and MortScripts (ASCII)
$utf16 = [System.Text.Encoding]::Unicode
Get-ChildItem "$stage\Buloo\page_*.ini" | ForEach-Object {
    $txt = [IO.File]::ReadAllText($_.FullName, $utf16) -replace '\\SDMMC\\', '\Storage Card\'
    [IO.File]::WriteAllText((Join-Path "$vsd\Buloo" $_.Name), $txt, $utf16)
}

$mscrSources = @()
if (Test-Path "$base\stage\ModMenu\Tools\Scripts") {
    $mscrSources += Get-ChildItem "$base\stage\ModMenu\Tools\Scripts\*.mscr"
}
$mscrSources += Get-ChildItem "$stage\ModMenu\Tools\Scripts\*.mscr"
foreach ($mf in $mscrSources) {
    $txt = [IO.File]::ReadAllText($mf.FullName, [Text.Encoding]::ASCII) -replace '\\SDMMC\\', '\Storage Card\'
    [IO.File]::WriteAllText((Join-Path "$vsd\ModMenu\Tools\Scripts" $mf.Name), $txt, [Text.Encoding]::ASCII)
}
$bTxt = [IO.File]::ReadAllText("$stage\Buloo\buloo.mscr", [Text.Encoding]::ASCII) -replace '\\SDMMC\\', '\Storage Card\'
[IO.File]::WriteAllText("$vsd\Buloo\buloo.mscr", $bTxt, [Text.Encoding]::ASCII)

Write-Output "VirtualSD ready at $vsd!"
Write-Output "Launching WinCE ARM Emulator (800x480x16, 128MB RAM, /sharedfolder = VirtualSD)..."
Start-Process -FilePath "$emuDir\DeviceEmulator.exe" -ArgumentList "`"$emuDir\NK.bin`" /memsize 128 /video 800x480x16 /sharedfolder `"$vsd`"" -WorkingDirectory $emuDir
