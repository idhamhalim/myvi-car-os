$ErrorActionPreference = 'Stop'
$outDir = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod\prayer_data'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$monthMap = @{
    'Jan'='01'; 'Feb'='02'; 'Mar'='03'; 'Mac'='03'; 'Apr'='04';
    'May'='05'; 'Mei'='05'; 'Jun'='06'; 'Jul'='07'; 'Aug'='08'; 'Ogo'='08'; 'Ogos'='08';
    'Sep'='09'; 'Oct'='10'; 'Okt'='10'; 'Nov'='11'; 'Dec'='12'; 'Dis'='12'
}

$zones = @('JHR04','JHR02','MLK01','NGS02','WLY01','SGR01','PRK02','PNG01','PHG02','KTN01','TRG01','KDH01','SBH07','SWK08')

foreach ($z in $zones) {
    if (Test-Path "$outDir\$z.ini") { Write-Output "$z -> already saved"; continue }
    Start-Sleep -Milliseconds 300
    $r = Invoke-RestMethod -Uri "https://www.e-solat.gov.my/index.php?r=esolatApi/takwimsolat&period=year&zone=$z"
    if (-not $r.prayerTime) { Write-Output "$z -> skipped (no data)"; continue }
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add("[PrayerTimes]")
    $cnt = 0
    foreach ($p in $r.prayerTime) {
        if (-not $p.date) { continue }
        $parts = $p.date -split '-'
        if ($parts.Count -lt 3) { continue }
        $dd = $parts[0].PadLeft(2, '0')
        $mm = $monthMap[$parts[1]]
        if (-not $mm) { throw "Unknown month in date: $($p.date)" }
        $key = "$mm-$dd"
        $val = "$($p.hijri)|$($p.imsak.Substring(0,5))|$($p.fajr.Substring(0,5))|$($p.syuruk.Substring(0,5))|$($p.dhuhr.Substring(0,5))|$($p.asr.Substring(0,5))|$($p.maghrib.Substring(0,5))|$($p.isha.Substring(0,5))"
        $lines.Add("$key=$val")
        $cnt++
    }
    [System.IO.File]::WriteAllLines("$outDir\$z.ini", $lines, [System.Text.Encoding]::ASCII)
    Write-Output "$z -> $cnt days saved"
}
