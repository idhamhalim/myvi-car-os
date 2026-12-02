$ErrorActionPreference = 'Stop'
$base = 'C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod'
$masjidDir = "$base\masjid_photos"
$weatherDir = "$base\weather_data"
New-Item -ItemType Directory -Force -Path $masjidDir, $weatherDir | Out-Null

$headers = @{ 'User-Agent' = 'MyviNavMod/3.2 (https://commons.wikimedia.org; personal-use)' }

# 6 famous masjids around the world (Wikimedia Commons verified filenames)
$masjids = @(
    @{ id='masjid_1'; title='MASJID AL-HARAM, MAKKAH';          files=@('File:Masjid al-Haram, Mecca at night.jpg', 'File:Kaaba at night.jpg') },
    @{ id='masjid_2'; title='AL-MASJID AN-NABAWI, MADINAH';     files=@('File:Masjid An-Nabawi in Madinah.jpg', 'File:The Green Dome, Masjid Nabawi, Madina.jpg', 'File:Al-Masjid an Nabawi.jpg') },
    @{ id='masjid_3'; title='MASJID AL-AQSA, JERUSALEM';        files=@('File:Dome of The Rock, Jerusalem.jpg', 'File:Al-Aqsa Mosque-Jerusalem.jpg') },
    @{ id='masjid_4'; title='MASJID PUTRA, PUTRAJAYA';          files=@('File:Masjid Putra, Putrajaya, Malaysia.jpg') },
    @{ id='masjid_5'; title='SHEIKH ZAYED MOSQUE, ABU DHABI';   files=@('File:Sheikh Zayed Mosque Silhouette.jpg', 'File:Sheikh Zayed Mosque view.jpg') },
    @{ id='masjid_6'; title='BLUE MOSQUE, ISTANBUL';            files=@('File:Sultan Ahmed Mosque.jpg', 'File:Blue Mosque Courtyard Dusk Wikimedia Commons.jpg') }
)

foreach ($m in $masjids) {
    $outPath = "$masjidDir\$($m.id).jpg"
    $downloaded = $false
    foreach ($fn in $m.files) {
        try {
            $enc = [Uri]::EscapeDataString($fn)
            $apiUrl = "https://commons.wikimedia.org/w/api.php?action=query&titles=$enc&prop=imageinfo&iiprop=url|size&iiurlwidth=1024&format=json"
            $resp = Invoke-RestMethod -Uri $apiUrl -Headers $headers -TimeoutSec 20
            $page = ($resp.query.pages.PSObject.Properties | Select-Object -First 1).Value
            if ($page.imageinfo -and $page.imageinfo.Count -gt 0) {
                $ii = $page.imageinfo[0]
                $imgUrl = if ($ii.thumburl) { $ii.thumburl } else { $ii.url }
                Invoke-WebRequest -Uri $imgUrl -OutFile $outPath -Headers $headers -TimeoutSec 30
                $sz = (Get-Item $outPath).Length
                if ($sz -gt 15000) {
                    Write-Output ("OK  {0} ({1}) -> {2} bytes [{3}]" -f $m.id, $m.title, $sz, $fn)
                    $downloaded = $true
                    break
                }
            }
        } catch {
            Write-Output ("RETRY {0} ({1}): {2}" -f $m.id, $fn, $_.Exception.Message)
        }
    }
    if (-not $downloaded) {
        Write-Warning "Failed to download $($m.id) ($($m.title))"
    }
}

# Fetch current 7-day forecast for Muar, Johor (Open-Meteo, no API key required)
try {
    $wUrl = 'https://api.open-meteo.com/v1/forecast?latitude=2.0442&longitude=102.5689&daily=weathercode,temperature_2m_max,temperature_2m_min,precipitation_probability_max&timezone=Asia%2FKuala_Lumpur&forecast_days=7'
    $w = Invoke-RestMethod -Uri $wUrl -Headers $headers -TimeoutSec 20
    $w | ConvertTo-Json -Depth 6 | Out-File "$weatherDir\muar_forecast.json" -Encoding UTF8
    Write-Output "OK  Open-Meteo 7-day forecast saved for Muar, Johor ($($w.daily.time[0]) .. $($w.daily.time[-1]))"
} catch {
    Write-Warning "Weather fetch warning: $($_.Exception.Message)"
}
