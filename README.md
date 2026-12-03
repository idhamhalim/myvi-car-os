# Myvi Car OS (`myvi-car-os`)

> A custom, 100% offline **Windows CE 6.0 ARMv4I (800×480)** infotainment dashboard for the **Perodua Myvi Lagi Best (2011–2015)** OEM Betamek (`P8-BMK`) navigation head unit — built for large-print readability and 6.1" resistive touchscreens.

---

## Highlights & Features

### 1. Solat & Musafir Companion (Boot Landing Screen)
- **6 Iconic Masjid Backgrounds:** Masjid al-Haram (Makkah), Al-Masjid an-Nabawi (Madinah), Masjid al-Aqsa (Jerusalem), Masjid Putra (Putrajaya), Sheikh Zayed Grand Mosque (Abu Dhabi), and Blue Mosque (Istanbul) with `< BG` / `BG >` switching.
- **Official JAKIM e-Solat Times (Offline Full-Year DB):** 14 Malaysian zones (default `JHR04` Muar), giant live clock & date, Hijri date + Syuruk, and a `ZONE / NEXT` popup with exact **next-solat countdown + offline synthesized WAV chime**.
- **Musafir & Doa Suite (`MUSAFIR 1/6 .. 6/6`):**
  - **Doa Naik Kenderaan** (baked crisp Arabic + Rumi + BM) & **Doa Keluar Rumah**
  - **Solat Jamak & Qasar Guide** (Musafir > 81 km)
  - **Al-Ma'thurat Ringkas (Pagi & Petang)**
  - **Daily Doa (Doa Harian)**
  - **Masjid Jumaat Muar Directory** (Bandar Muar, Sg. Abong, Bakri, Parit Bakar, Parit Sakai, Pagoh & PLUS R&R)

![Prayer Times Landing](docs/screenshots/prayer_landing.png)

### 2. Weather & Malaysia IPU (`WEATHER 1/3 .. 3/3`)
- **1-Day Hourly Weather (Muar):** `06:00` to `21:00` temperature, condition & rain probability (Open-Meteo).
- **7-Day Daily Forecast:** Full 1-week outlook + offline 12-month Malaysia Monsoon & regional driving guide.
- **Malaysia IPU / Air Quality:** Synced Muar & Tangkak IPU / PM2.5 / PM10 readings + official DOE IPU scale & haze driving tips.

| Hourly Weather | 7-Day Daily | Malaysia IPU |
| :---: | :---: | :---: |
| ![Hourly](docs/screenshots/weather_hourly.png) | ![Daily](docs/screenshots/weather_daily.png) | ![IPU](docs/screenshots/weather_ipu.png) |

### 3. Perodua Myvi Lagi Best Owner's Manual & Road Companion (`CAR 1/10 .. 10/10`)
- **Tires, Battery & Wipers:** `175/65 R14 82S`, `220 kPa (32 PSI)`, `NS40ZL`, `20"/16"/12"` wipers.
- **Bulb & Fluid Capacity Chart:** `1.3L (3.1L)` / `1.5L (3.3L)` oil, `4.4L` Super LLC, `D3-SP` ATF, `H4/H11`, `T10`, `1156`, `1157`, `31mm` dome.
- **10k–100k km Maintenance Schedule** + interactive **Maintenance, Roadtax & Insurance Tracker**.
- **Dashboard Warning Lights Guide:** Custom vector **ISO dashboard warning logos** (Overheat, Oil Pressure, Battery, Check Engine, EPS, Brake/ABS) with plain-language actions.
- **Jump-Start & 4AT Towing Safety** + **Gear `SHIFT LOCK` & `O/D OFF` Hill Guide** + **Spare Tyre, Jack Points & Key Fuses**.
- **PLUS Highway Toll Fare Checker (Class 1 from Pagoh / Muar):** Interactive one-way/return toll + estimated Myvi RON95 fuel budget.
- **Muar & Tangkak Emergency Contacts:** MERS `999`, Polis IPD, Bomba BBP, HPSF Muar, Hospital Tangkak, PLUS & Perodua Assist.
- **JPJ AWAS (AES) & Speedtrap Zones (`CAR 10/10` + Live `7Ways` Speedcam Alerts):** Official PLUS E2 AWAS camera KM markers (Pagoh, Jasin, Alor Gajah, Kajang 90 km/h, JB) + common JPJ/PDRM mobile hotspots, plus `AltNav\speedcam\malaysia_awas_jpj.txt` for live GPS approach warnings in 7Ways.

| Drive Menu | Dashboard Warning Lights | PLUS Toll Checker |
| :---: | :---: | :---: |
| ![Drive](docs/screenshots/drive_clean.png) | ![Warning Lights](docs/screenshots/car_warning_lights.png) | ![Toll Checker](docs/screenshots/toll_checker.png) |

### 4. Offline GPS, Holidays & Utilities
- **7Ways Offline GPS** (`\SDMMC\AltNav\`) with full Malaysia OpenStreetMap offline maps.
- **Malaysia & Johor Public Holidays (2026 & 2027):** Instant native visual pages (`HOLIDAY 1/2 .. 2/2`).
- **Night HUD Clock**, **Live GPS Speedometer** (`NoniGPSPlot`), **RON95 Fuel Calculator**, **Total Commander CE**, and **WinCE Desktop** access.
- **PC WinCE ARM Emulator Launcher** (`wince6_emu/Launch_WinCE_Myvi.bat`) for rapid 800×480 testing on Windows 11 before deploying to the SD card.

---

## Hardware & WinCE 6.0 ARM Engineering Notes

Verified on real **Perodua Myvi Lagi Best (`P8-BMK`, WinCE 6.0 ARMv4I, 800×480, `\SDMMC`)** hardware:

1. **`NewIni` + `ShutDownAnimation = NoAnimation`:** In SystemInformation 1.6.1 (`menu.exe`), `NewIni` does not set `m_bIsNewIni` unless `ShutDownAnimation = NoAnimation` is present in the same `BITMAPBUTTON` block.
2. **`TopMost = yes` Required on Every Page:** Prevents Betamek's OEM Radio UI from stealing foreground focus during `NewIni` window switches.
3. **Persistent Nav-Tab Keeper (`buloo.exe` → `buloo.mscr` → `menu.exe`):** Unpacked `MortRunner.exe` (`7,680 B`) + unpacked `MortScript.exe` (`268 KB`, never UPX-packed!) keeps the Navigation tab locked and frees maximum RAM before launching `7Ways` / `Speedometer` / `File Manager` using a `launching.flag` handshake.
4. **UTF-16 LE BOM (`FF FE`) + CRLF:** Required on `SysInfoSettings.ini` and all `page_*.ini` files.

---

## Quick Start (Build & Deploy to SD Card)

```powershell
# 1. Refresh JAKIM yearly prayer times & Open-Meteo Muar weather/IPU
.\fetch_jakim.ps1
.\fetch_masjid_and_weather.ps1

# 2. Build all 31 UTF-16 LE INI pages, 643 24-bit BMPs & MortScripts into stage_v33\
.\build.ps1

# 3. Sync & integrity-verify onto your FAT32 SD card (e.g. F:\)
.\deploy.ps1 -SdRoot "F:\" -SkipMaps
```

> **Disclaimer:** Use at your own risk. Always back up your original factory navigation SD card before modifying anything, and never operate menus while driving.
