param(
    [string]$TargetDir = 'F:\Buloo'
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path $TargetDir)) {
    Write-Error "Target directory not found: $TargetDir (plug in the SD card and check its drive letter)"
    exit 1
}

$files = Get-ChildItem -Path $TargetDir -Filter 'page_*.ini' | Sort-Object Name
if ($files.Count -eq 0) {
    Write-Error "No page_*.ini files found in $TargetDir"
    exit 1
}

$utf16 = [System.Text.Encoding]::Unicode
$totalAdded = 0

foreach ($f in $files) {
    $raw = [System.IO.File]::ReadAllText($f.FullName, $utf16)
    $lines = $raw -split "\r?\n"
    $out = [System.Collections.Generic.List[string]]::new()
    $added = 0
    $newIniCount = 0

    for ($i = 0; $i -lt $lines.Count; $i++) {
        $line = $lines[$i]
        $out.Add($line)
        if ($line -match '^\s*NewIni\s*=') {
            $newIniCount++
            $nextLine = if ($i + 1 -lt $lines.Count) { $lines[$i + 1] } else { '' }
            if ($nextLine -notmatch '^\s*ShutDownAnimation\s*=') {
                $out.Add('ShutDownAnimation = NoAnimation')
                $added++
            }
        }
    }

    $content = ($out -join "`r`n")
    [System.IO.File]::WriteAllText($f.FullName, $content, $utf16)
    $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
    $bomOk = ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE)
    $totalAdded += $added
    Write-Output ("{0,-26} NewIni={1,2}  AddedShutDownAnim={2,2}  UTF16-BOM={3}" -f $f.Name, $newIniCount, $added, $bomOk)
}

Write-Output ("Done! Patched {0} files in {1} ({2} ShutDownAnimation lines added)." -f $files.Count, $TargetDir, $totalAdded)
