$ErrorActionPreference = 'Stop'
$outDir = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod\quran_audio'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Get-FileIfMissing([string]$url, [string]$dst) {
    if ((Test-Path $dst) -and ((Get-Item $dst).Length -gt 100000)) {
        Write-Output "Already exists: $(Split-Path -Leaf $dst) ($([Math]::Round((Get-Item $dst).Length/1MB, 2)) MB)"
        return
    }
    Write-Output "Downloading $(Split-Path -Leaf $dst)..."
    Invoke-WebRequest -Uri $url -OutFile $dst -TimeoutSec 120 -UseBasicParsing
    Write-Output "Saved: $(Split-Path -Leaf $dst) ($([Math]::Round((Get-Item $dst).Length/1MB, 2)) MB)"
}

# 1. Surah Al-Kahfi (Mishary Rashid Alafasy)
Get-FileIfMissing 'https://server8.mp3quran.net/afs/018.mp3' "$outDir\01_Surah_Al_Kahfi.mp3"

# 2. Surah Al-Mulk (Mishary Rashid Alafasy)
Get-FileIfMissing 'https://server8.mp3quran.net/afs/067.mp3' "$outDir\02_Surah_Al_Mulk.mp3"

# 3. Al-Mathurat (Internet Archive - AlMathuratImamShaheedHasanAlBanna)
$mathDst = "$outDir\03_Al_Mathurat.mp3"
if (-not ((Test-Path $mathDst) -and ((Get-Item $mathDst).Length -gt 100000))) {
    $meta = Invoke-RestMethod -Uri 'https://archive.org/metadata/AlMathuratImamShaheedHasanAlBanna' -TimeoutSec 30
    $mp3 = $meta.files | Where-Object { $_.name -like '*.mp3' } | Select-Object -First 1
    if ($mp3) {
        $encName = [Uri]::EscapeDataString($mp3.name)
        $mUrl = "https://archive.org/download/AlMathuratImamShaheedHasanAlBanna/$encName"
        Get-FileIfMissing $mUrl $mathDst
    } else {
        Write-Warning "No MP3 found in archive.org AlMathurat item."
    }
} else {
    Write-Output "Already exists: 03_Al_Mathurat.mp3 ($([Math]::Round((Get-Item $mathDst).Length/1MB, 2)) MB)"
}

Get-ChildItem $outDir | Format-Table Name, Length -AutoSize
