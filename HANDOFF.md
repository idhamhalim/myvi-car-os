# Perodua Myvi Lagi Best Navigation SD Mod — Compact Handoff (v3.3)

## Hardware & OS Constraints
- **Vehicle / Head Unit:** Perodua Myvi Lagi Best (2011–2015) OEM Betamek (`P8-BMK`)
- **OS / CPU:** **Windows CE 6.0 ARMv4I** (`Machine=0x01C0`/`0x01C2`, `Subsystem=9`, OEM `_Buloo.exe` `SubVer=6.0`), Chinese ROM UI
- **Display:** 6.1" resistive touchscreen, **800×480** WVGA, 16-bit color (large print + big tap targets)
- **SD Mount Path:** `\SDMMC` (NAV button boot entry: `\SDMMC\Buloo\buloo.exe`)
- **SD Card:** 32 GB SDHC (FAT32, MBR, labeled `SDMMC`, `F:\` on PC). Original 2 GB card backup saved on PC.
- **No Wi-Fi / No OBD-II CAN bus wiring** on factory head unit.

## Critical Verified Rules (From ARM Disassembly — Do NOT Break)
1. **`NewIni` MUST be paired with `ShutDownAnimation = NoAnimation` inside each `BITMAPBUTTON` block:** In SystemInformation 1.6.1 (`menu.exe`), `NewIni` does NOT set `CommandObj+0x0D` (`m_bIsNewIni`); only `ShutDownAnimation` sets it. Without it, WinCE calls `ShellExecuteEx` on the `.ini` and throws *"no application associated"*.
2. **No UPX-packed binaries on WinCE 6.0:** Bundled `MortScript.exe` (78 KB) was UPX-packed and failed silently on WinCE 6.0. Always use unpacked `extracted\MortScript_unpacked.exe` (`268,288 B`, imports only `COREDLL.dll` + `commctrl.dll`).
3. **UTF-16 LE BOM (`FF FE`) + CRLF required** on `SysInfoSettings.ini` and all `page_*.ini` files. Never overwrite them with MortScript `WriteFile` (ASCII).
4. **Launch conventions & `TopMost = yes` (VERIFIED ON CAR):** Every `page_*.ini` MUST have **`TopMost = yes`** (otherwise Betamek's Radio UI grabs focus during `NewIni` tab switches and covers the new tab!) and positive top-bar clock `x = 690`. `buloo.exe` (`7,680 B` MortRunner) + `MortScript.exe` (`268 KB`) + `buloo.mscr` launches `menu.exe` and stays resident; external apps (`Nitrogen.exe`, `7ways.exe`) launch via MortScript wrappers that temporarily close `menu.exe` so `TopMost = yes` doesn't cover them, and `buloo.mscr` auto-restores `menu.exe` when they exit. `Exit Radio` runs `launch_exit.mscr`.

## Local PC Project Files (`C:\Users\iddy9\.gemini\antigravity\scratch\myvi-nav-mod\`)
- `build_v33.ps1` — **Current v3.3 builder** (Persistent Nav-Tab Keeper `buloo.exe`+`buloo.mscr`→`menu.exe`, 27 UTF-16 LE INI pages + 591 24-bit BMPs + `solat_chime.wav` + `holidays.ini` + `Myvi_Maintenance.ini` + 7 MortScripts into `stage_v33\`)
- `deploy_v33.ps1` — Fast MD5-diff sync + Nav-Tab Keeper + Quran MP3s (`quran_audio\`) + 7Ways GPS & Malaysia OSM maps (`downloads\malaysia_7w.zip`) installer + full integrity verifier for `F:\` (`-VerifyOnly` and `-SkipMaps` supported)
- `build_v32.ps1` / `deploy_v32.ps1` — Previous v3.2 build/deploy scripts (kept for reference)
- `fetch_masjid_and_weather.ps1` — Downloads 6 Wikimedia Commons Masjid photos (`masjid_photos\masjid_1..6.jpg`) + Open-Meteo 7-day Muar forecast (`weather_data\muar_forecast.json`)
- `fetch_jakim.ps1` — Official JAKIM e-Solat yearly API downloader (14 Malaysian zones, default `JHR04` Muar)
- `backup\Buloo\` — Original Lokatoo factory backup (`buloo.exe`, `_Buloo.exe`, `dp_Buloo.exe`, `MapTemp.lic`, etc.)
- `extracted\` — Verified ARM binaries (`MioMenuQ\...\menu.exe` [SystemInformation 1.6.1], `MortScript_unpacked.exe` [268 KB], `nitrogen`, `nonigps`, `tcmd`, `upx`)

## Current Installed State on 32 GB SD Card (`F:\`) — Verified `IntegrityErrors=0`
- **`F:\Buloo\` (Persistent Bootloader — v3.2):**
  - `buloo.exe` (`66,560 B`) — SystemInformation 1.6.1 directly (stays resident so head unit doesn't drop back to radio)
  - `SysInfoSettings.ini` → **`page_prayer_1.ini`** (boots straight to Prayer Times!)
  - **16 UTF-16 LE `page_*.ini` screens + `v3assets\` (352 24-bit BMPs):**
    - `page_prayer_1.ini` .. `_6.ini` — Landing screen with 6 famous Masjid backgrounds (Masjid al-Haram Makkah, Al-Masjid an-Nabawi Madinah, Masjid al-Aqsa Jerusalem, Masjid Putra Putrajaya, Sheikh Zayed Mosque Abu Dhabi, Blue Mosque Istanbul), live giant clock/date, 5 JAKIM `JHR04` Solat cards, `< MASJID` / `MASJID >` switcher, `ZONE / LIVE` (`launch_prayer.mscr`), and tappable **Weather card** (`launch_weather.mscr`)
    - `page_drive_day_1.ini` / `_2.ini` & `page_drive_night_1.ini` / `_2.ini` — Page 1: `Prayer Times` (→ Masjid landing), `Music` (`Nitrogen.exe`), `Speedometer` (`NoniGPSPlot.exe`), `Car Guide`; Page 2: `Night Clock`, `Weather`, `Alt GPS Slot`, `Exit Radio`
    - `page_clock.ini` — Giant OLED Night Clock + 4-button dock (`PRAYER TIMES`, `MUSIC` [Nitrogen], `SPEEDOMETER`, `DRIVE MENU`)
    - `page_car_1.ini` .. `_3.ini` — Myvi Lagi Best specs (Tyres `175/65 R14 82S`, `220 kPa / 32 PSI`, `NS40ZL`, Next Service `193,344 km`, Fuses & Malaysia SOS)
    - `page_tools_1.ini` / `_2.ini` — File Manager (`cecmd.exe`), WinCE Desk (`\Windows\explorer.exe`), System Info, Service Log, Fuel Calc, Mini Game, Weather, Exit Radio
- **`F:\ModMenu\`:**
  - `Tools\Nitrogen\Nitrogen.exe` + `aygshell.dll` + plugins/skins
  - `Tools\Speedometer\NoniGPSPlot.exe` + `aygshell.dll` / `VoiceCtl.dll`
  - `Tools\TotalCommander\cecmd.exe` + plugins
  - `Tools\Scripts\` — Unpacked `MortScript.exe` (`268,288 B`) + `.mscr` scripts (`launch_prayer`, `launch_weather`, `launch_altnav`, `launch_sysinfo`, `launch_servicelog`, `launch_fuelcalc`, `launch_game`)
  - `Prayer\` — 14 full-year JAKIM `.ini` files (`JHR04` default) + `Update_JAKIM_Zones.bat`
  - `Weather\` — `weather.ini` (Open-Meteo 7-day Muar forecast + 12-month offline Malaysia Monsoon & regional driving guide) + `Update_Weather.bat`
  - `Myvi_Service_Log.txt` (`Next Engine Oil: 193,344 km`)
- **`F:\AltNav\`** — Empty slot ready for iGO Primo / Papago WinCE ARM

## Next Step (Pending SD Card Deploy & Car Test)
- **v3.3 staged in `stage_v33\`** (`27 INI pages`, `591 BMPs`, `IntegrityErrors=0`):
  - **Nav-Tab Lock Fix:** `buloo.exe` (unpacked MortScript) + `buloo.mscr` keeps the Betamek NAV process alive across all `menu.exe` tab switches; `Exit Radio` calls `launch_exit.mscr`; top-bar `TIME` uses positive `x = 690`.
  - **Islamic & Musafir (`MUSAFIR 1/6..6/6`):** Doa Naik Kenderaan (Arabic+Rumi+BM) & Keluar Rumah, Solat Jamak & Qasar, Al-Ma'thurat Ringkas, Daily Doa, Masjid Jumaat Muar (Bandar/Bakri & Pagoh/R&R), Hijri & Johor Holidays, Next-Solat countdown + `solat_chime.wav`, and `01_Surah_Al_Kahfi.mp3` + `02_Surah_Al_Mulk.mp3` in `quran_audio\`.
  - **Myvi Manual & Highway (`CAR 1/8..8/8`):** Tires/Battery/Wipers, Bulb & Fluid Capacity Chart, 10k–100k Maintenance Schedule, Dashboard Warning Lights (6 ISO logos), Jump-Start & 4AT Towing Safety, Gear SHIFT LOCK & O/D OFF Hill Guide, Spare Tyre/Jack Points/Fuses/SOS, PLUS Highway E2 Guide, upgraded Maintenance & Roadtax Tracker, and **7Ways Offline GPS + Malaysia OSM maps** ready for `F:\AltNav\`.
- Plug in the 32 GB SD card (`F:\`) and run `deploy_v33.ps1` to sync everything onto `F:\`.
