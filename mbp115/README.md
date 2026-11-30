# MacBookPro11,5 Dual-GPU Port (Intel Iris Pro 5200 + AMD Radeon R9 M370X)

Portovanie výskumu a UEFI/ACPI postupu z [`MacBookPro13,3` Dual-GPU Hack](../README.md) (autor pôvodného výskumu: **Martin Tarasovič**, [`github.com/tarasovic7/macbookpro13-3-dual-gpu`](https://github.com/tarasovic7/macbookpro13-3-dual-gpu)) na zariadenie **Apple MacBookPro11,5** (15" Mid 2015 Retina).

> [!IMPORTANT]
> **Stav: DOKONČENÉ A HARDVÉROVO OVERENÉ END-TO-END (Mode 1 Hybrid aj Mode 2 Intel-Only).**
> - **Mode 1 (`Hybrid Mode 5`) po S3 spánku/prebudení** ([`m2_mode1_hybrid_mbp115_hybrid_s3_20261130-200812.txt`](../diag/m2/m2_mode1_hybrid_mbp115_hybrid_s3_20261130-200812.txt)): **Intel Iris Pro 5200** (`00:02.0`, `OK`, `2880×1800 @ 59 Hz`, `dwm`/`Antigravity`/desktop, DXGI `#0 UNSPECIFIED`/`MINIMUM_POWER`, `101`-úrovňová regulácia jasu cez `SSDT_HYBRID_MBP115.aml`) + **AMD Radeon R9 M370X** (`01:00.0`, `OK`, headless `VRAM=2048MB`, v pokoji `1 MB` dedicated / `0.5 MB` shared, DXGI `#0 HIGH_PERFORMANCE`).
> - **Mode 2 (`Intel-Only Mode 4`)** ([`m2_mode2_intel_only_mbp115_m2_20261130-185321.txt`](../diag/m2/m2_mode2_intel_only_mbp115_m2_20261130-185321.txt)): **Intel Iris Pro 5200** (`2880×1800 @ 59 Hz`), AMD dGPU úplne odpojená cez GMUX (`0x50 = 0x00`, `0xFFFF:0xFFFF`), `101` úrovní jasu aj po S3 spánku/prebudení (`SSDT_IGPU_MBP115.aml`).

> [!CAUTION]
> **Bezpečnostné pravidlá (USB-First):**
> 1. **Testujte najskôr z externého FAT32 USB kľúča (`REFIND_USB`)** cez bootovaciu ponuku Apple (`Option` / `Alt` pri štarte → `EFI Boot`).
> 2. **NIKDY neprepisujte `\EFI\Microsoft\Boot\bootmgfw.efi` ani `\EFI\APPLE\`** — USB kľúč si vždy ponechajte ako záchranný boot stick.
> 3. **Návrat na továrenský Boot Camp (AMD):** pri štarte podržte **`Cmd + Option + P + R`** (Reset NVRAM vymaže `gpu-power-prefs`), alebo zvoľte v rEFInd **`Boot Camp Default`**.

---

## 1. Zistený hardvérový základ (`MacBookPro11,5`)

| Komponent | Overená hodnota na tomto stroji |
|---|---|
| **Model / Board ID** | `MacBookPro11,5` (`Mac-06F11F11946D27C5`) |
| **Apple EFI BIOS** | `195.0.0.0.0` (`07/22/2019`) |
| **CPU / Chipset** | `Intel(R) Core(TM) i7-4870HQ CPU @ 2.50GHz` (Haswell Crystalwell `8086:0D04`, PCH `8C1x`/`8C2x`/`8C3x`/`8C4B`) |
| **iGPU** | **Intel Iris Pro Graphics 5200** (`PCI\VEN_8086&DEV_0D26&SUBSYS_0148106B&REV_08`), WHQL ovládač `20.19.15.5171` (`win64_15.40.5171.zip`) |
| **dGPU** | **AMD Radeon R9 M370X** (`PCI\VEN_1002&DEV_6821&SUBSYS_0149106B&REV_83`, Cape Verde GCN 1.0 + Audio `1002:AAB0`, hlásená v WMI ako `AMD Radeon R9 M375X Series`, `27.20.15030.4000`) |
| **Interný panel** | `DISPLAY\APPA02F\4&29F6EEA4&0&UID265988`, `2880×1800 @ 59 Hz`, `DPCD rev=0x11`, `max_rate=0x0A`, `max_lanes=4` |
| **Apple ACPI zariadenia** | `APP0001` (SMC), `APP0002` (`\_SB.PNLF` backlight), `APP000B` (Pre-T2 Indexed I/O GMUX `0x700..0x7FE`, `Ver=0x04001400`, `MaxBrightness=0x03FF`) |
| **OS** | Windows 11 Pro (`26H2`, build `26300`) |

---

## 2. Hlavné rozdiely a odmerané nálezy oproti `MacBookPro13,3`

| Subsystém | `MacBookPro13,3` (Late 2016) | `MacBookPro11,5` (Mid 2015) — odmeraná realita |
|---|---|---|
| **CPU / iGPU & `DEVEN`** | Skylake `i7-6920HQ`, HD 530 (`8086:191B`); `HB80` + `DEVEN.D2EN` | Haswell `i7-4870HQ`, Iris Pro 5200 (`8086:0D26`); **`DEVEN` bit 4 (`D2EN`) sa po vymazaní hardvérovo zamkne** (`0x3F -> 0x0F`, späť sa odomkne iba bit 5 `00:03.0`, [`m115_mode3_normal_unhide_igpu_20261130-181843.txt`](diag/m115_mode3_normal_unhide_igpu_20261130-181843.txt)) → **`AppleSetOs("Mac OS X 10.15")` je povinné** |
| **eDP / `$VBT` / PWM** | `$VBT SKYLAKE`, Skylake `PWR_WELL_CTL2`, `DDI_BUF_CTL_A` | **`$VBT HASWELL`** (`4493 B`, `ASLS=0x78D01190`), `BDB[43]` (`esz=6`, `0x4A,0x4A -> 0x00`, `sum8=0`), Haswell `PWR_WELL_CTL2 (0x45404) = 0x40000000` (bity 31/30), `DDI_BUF_CTL_A` (`0x81 -> 0x91` v Mode 2 / natívne `0x80000017` v Mode 1) |
| **dGPU MMIO BAR & Fix** | Polaris 11 (`BAR5 = 0x82600000`, SMU7 indirect `0x1AC/0x1AD`) | Cape Verde (`1002:6821`): **MMIO je v `BAR2 = 0xB0C00000`** (`0x18`, `BAR5 = 0`; bez Polaris SMU7 indirect registrov). Post-EBS **3-reg fix** (`0x0809 -> 0xF47FF400`, `0x0B01 -> 0xF4000000`, `0x1A07 -> 0xF4` s latchom `0x1A04`) úplne eliminuje `WATCHDOG 0x141` TDR |
| **ACPI `DSDT`, `PEG0GFX0`, `VFCT`** | `VFCT`: `dp/conn/enc 5 -> 4`, `dev_sup 0x068A -> 0x0688` | `DSDT` (`29 489 B`, `_BCM` na `\_SB.PCI0.IGPU.DD01._BCM`), `PEG0GFX0` (`6 585 B`, `_DOD -> XDOD @ 0x15ED`, natívne `SGMX`/`ABCM`/`VID0`), `VFCT` (`62 084 B`, `dev_sup 0x028A -> 0x0288`, **`dp/conn/enc 4 -> 3`**, odstránený eDP `0x0002:0x3114`, zachované 2× TB2 + 1× HDMI `[0x3113, 0x3213, 0x310c]`) |
| **Apple NVRAM `gpu-power-prefs`** | Čitateľné aj zapisovateľné priamo z UEFI | **Kľúčový rozdiel EFI `195.0.0.0.0`:** GUID `fa4ce28d-b62f-4c99-9cc3-6815686e30f9` vracia `0x800000000000000F` (`EFI_ACCESS_DENIED`) pri `GetVariable`/`SetVariable` z UEFI aj pri `csr-active-config = 0x77`. Pre **Mode 1 Hybrid** ho treba jednorazovo nastaviť cez **Apple Internet Recovery (`Cmd + Option + R`)** skriptom [`scripts/set_igpu.sh`](scripts/set_igpu.sh) (funguje aj bez nainštalovaného macOS na SSD) |
| **Kompilácia UEFI & ASL** | GNU-EFI v WSL Ubuntu | **Natívny Windows LLVM** (`clang.exe` + `lld-link.exe` bez WSL2/VMX) + `tools/acpica/iasl.exe` |

---

## 3. Overená architektúra a súbory v `mbp115/`

| Súbor | Účel |
|---|---|
| [`uefi/mbp115_m2_hybrid.c`](uefi/mbp115_m2_hybrid.c) | Hlavný 4-režimový UEFI loader (`Mode 1..4` + interaktívne menu, `M2HY` ACPI tabuľka, `PatchVfctRemoveEdp` 4→3, `PatchPeg0Gfx0Dod`, `VBT BDB[43]=0`, `ExitBootServices()` 3-reg `BAR2` fix, `[C]` `csr-active-config`) |
| [`uefi/efi_min.h`](uefi/efi_min.h) | Samostatné x86_64 UEFI ABI hlavičky so `_Static_assert` kontrolami pre LLVM bez externého EDK2/GNU-EFI |
| [`uefi/SSDT_HYBRID_MBP115.asl`](uefi/SSDT_HYBRID_MBP115.asl) | Hybrid S3 (`_PTS`/`_WAK`, nikdy nevypína GMUX `0x50`) + `_BCM -> ABCM` jas (`453 B`, `sum8=0`) |
| [`uefi/SSDT_IGPU_MBP115.asl`](uefi/SSDT_IGPU_MBP115.asl) | Intel-Only S3 (udrží GMUX `0x50=0x00` po prebudení) + `_BCM -> ABCM` jas (`846 B`, `sum8=0`) |
| [`uefi/mbp115_ebs_xray.c`](uefi/mbp115_ebs_xray.c) | Diagnostická `ExitBootServices()` X-Ray sonda (`M115` ACPI tabuľka + [`scripts/Read-MBP115-XRay.py`](scripts/Read-MBP115-XRay.py)) |
| [`scripts/Build-MBP115-Uefi.ps1`](scripts/Build-MBP115-Uefi.ps1) | Kompiluje `.asl` → `.aml` a `.c` → PE32+ `.efi` cez LLVM a nasadí ich na `REFIND_USB` s SHA-256 overením |
| [`scripts/Prepare-MBP115-USB.ps1`](scripts/Prepare-MBP115-USB.ps1) | Pripraví čistý bootovateľný GPT/FAT32 USB kľúč (`REFIND_USB`) s rEFInd `0.14.2` |
| [`scripts/Install-IntelIrisPro5200.ps1`](scripts/Install-IntelIrisPro5200.ps1) | Stiahne a nainštaluje oficiálny WHQL ovládač Intel Iris Pro 5200 (`win64_15.40.5171.zip`) |
| [`scripts/Install-BootCampManagerOnly.ps1`](scripts/Install-BootCampManagerOnly.ps1) | Stiahne Boot Camp `6.0.6136` cez `brigadier`, **odstráni GPU ovládače** a nainštaluje iba `BootCamp.msi` pre Mac klávesy |
| [`scripts/Install-MBP115-InternalESP.ps1`](scripts/Install-MBP115-InternalESP.ps1) | Bezpečne nasadí rEFInd + `mbp115_m2_hybrid.efi` + obe `.aml` na interný SSD ESP (`\EFI\refind\` + `\EFI\tools\`) bez zásahu do `bootmgfw.efi` |
| [`scripts/usb_refind/refind_internal_mbp115.conf`](scripts/usb_refind/refind_internal_mbp115.conf) | Čistá 3-režimová konfigurácia rEFInd pre interný SSD ESP |
| [`scripts/set_igpu.sh`](scripts/set_igpu.sh) & [`scripts/bless_refind.sh`](scripts/bless_refind.sh) | Pomocné skripty pre Apple Internet Recovery (`Cmd+Option+R`): zápis `gpu-power-prefs` a prípadný `bless` interného `refind_x64.efi` |
| [`scripts/Run-MBP115-Phase0.ps1`](scripts/Run-MBP115-Phase0.ps1) & [`scripts/Check-MBP115-Events.ps1`](scripts/Check-MBP115-Events.ps1) | Read-only ACPI/PCI forenzika a kontrola Event Log / NVRAM / Fast Startup |
| [`scripts/Setup-MBP115-Windows11.ps1`](scripts/Setup-MBP115-Windows11.ps1) | Idempotentný (Ansible-style) runbook: export offline balíka ovládačov, nastavenie čistého Windows 11 a zámok GPU voči Windows Update |
| [`tools/MBP115Hotkeys.cs`](tools/MBP115Hotkeys.cs) | Voliteľná bez-driverová C# RawInput/WMI diagnostika a sonda klávesnice (`--probe`) |

### Overené režimy na `MacBookPro11,5`

| Režim v rEFInd ([`refind_m2.conf`](scripts/usb_refind/refind_m2.conf)) | Stav | Dôkazový log |
|---|---|---|
| **Mode 1: `Windows 11: Hybrid [Recommended]`** | **OVERENÉ (`OK` + `OK`, jas, S3 sleep/wake)** — vyžaduje jednorazové `gpu-power-prefs=%01%00%00%00` cez `Cmd+Option+R` | [`m2_mode1_hybrid_mbp115_hybrid_s3_20261130-200812.txt`](../diag/m2/m2_mode1_hybrid_mbp115_hybrid_s3_20261130-200812.txt) |
| **Mode 2: `Windows 11: Intel Only`** | **OVERENÉ (`OK`, AMD `0x50=0x00`, jas, S3 sleep/wake)** — funguje aj bez `gpu-power-prefs`; pri štarte počkať ~15–25 s na prebudenie eDP | [`m2_mode2_intel_only_mbp115_m2_20261130-185321.txt`](../diag/m2/m2_mode2_intel_only_mbp115_m2_20261130-185321.txt) |
| **Mode 4: `Boot Camp Default`** *(alebo `Cmd+Option+P+R`)* | Továrenský fallback na AMD R9 M370X | — |

---

## 4. Natívne Mac klávesy (`F1`/`F2`, `F5`/`F6`, `F10`–`F12`) & inštalácia na interný SSD

### Mac funkčné klávesy (bez prepisovania Dual-GPU ovládačov)
1. Skript [`scripts/Install-BootCampManagerOnly.ps1`](scripts/Install-BootCampManagerOnly.ps1) stiahne oficiálny Apple Boot Camp balík `6.0.6136` pre `MacBookPro11,5`, zmaže všetky GPU/ostatné ovládače (`AMD`, `Intel`, `NVIDIA` aj `Setup.exe`) a nainštaluje iba `Drivers\Apple\BootCamp.msi` (`MacHALDriver.sys` + `AppleOSSMgr` + `Bootcamp.exe`).
2. Ak v systéme predtým zostali novšie ovládače klávesnice z Boot Campu `6.1` (`KeyMagic.sys` `6.1.8086.1` / `KeyManager.sys` — vtedy `F1`/`F2` fungujú priamo cez Windows HID `55-6F`/`55-70`, ale `F5`/`F6` a `F10`–`F12` nereagujú), odinštaluj nesúrodé `.inf` balíky a doinštaluj `AppleKeyboardInstaller64.exe` zo zložky `6.0.6136`:
   ```powershell
   pnputil /delete-driver oem45.inf /uninstall /force
   pnputil /delete-driver oem48.inf /uninstall /force
   $kbd = Get-ChildItem 'C:\Temp\BootCampMBP115' -Filter 'AppleKeyboardInstaller64.exe' -Recurse | Select-Object -First 1
   Start-Process -FilePath $kbd.FullName -Wait
   ```
   Po jednom reštarte fungujú **jas displeja (`F1`/`F2`), podsvietenie klávesnice (`F5`/`F6`) aj hlasitosť (`F10`–`F12`)** popri oboch GPU `OK`.

### Inštalácia rEFInd + loaderu na interný SSD (až po 100 % overení na USB)
1. S pripojeným `REFIND_USB` spusti v Admin PowerShell:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Install-MBP115-InternalESP.ps1 -SetDefault
   ```
   - Skript skopíruje rEFInd (`\EFI\refind\refind_x64.efi`, `icons`, [`refind_internal_mbp115.conf`](scripts/usb_refind/refind_internal_mbp115.conf)) a 3 produkčné binárky (`mbp115_m2_hybrid.efi`, `SSDT_HYBRID_MBP115.aml`, `SSDT_IGPU_MBP115.aml`) do `\EFI\tools\`, overí SHA-256 hash a potvrdí, že **`\EFI\Microsoft\Boot\bootmgfw.efi` zostal 100 % nedotknutý**.
2. Odpoj USB (ponechaj si ho ako záchranný kľúč) a reštartuj Mac.
3. Ak Apple EFI namiesto rEFInd menu načíta priamo Windows (`Boot0080` ignoruje `{bootmgr}`), pripoj USB, reštartuj s **`Cmd + Option + R`** (*Internet Recovery* → *Terminal*) a spusti:
   ```bash
   sh /Volumes/REFIND_USB/bless_refind.sh
   reboot
   ```
4. **Návrat späť / odinštalovanie:** spusti `powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Install-MBP115-InternalESP.ps1 -Uninstall` (vráti `{bootmgr}` a zmaže `\EFI\refind\`) a pri štarte podrž **`Cmd + Option + P + R`** (Reset NVRAM).

---

## 5. Idempotentný provisioning čistého Windows 11 & zámok GPU aktualizácií

Skript [`scripts/Setup-MBP115-Windows11.ps1`](scripts/Setup-MBP115-Windows11.ps1) funguje ako lokálny idempotentný runbook (`[OK]` / `[CHANGED]` / `[DRIFT]`):

1. **Jednorazový export aktuálne fungujúcich ovládačov na USB kľúč (`REFIND_USB:\MBP115_DRIVER_BUNDLE`):**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -ExportDriverBundle
   ```
   *(Zálohuje všetky aktuálne OEM ovládače vrátane AMD `31.0.22002.14`, Intel `20.19.15.5171`, Precision Touchpadu, Cirrus Audio, Broadcom Wi-Fi aj zladenej klávesnice `6.0.6136`.)*
2. **Zablokovanie Intel (`0D26`) a AMD (`6821`) ovládačov proti Windows Update:**
   ```powershell
   # Zamknúť len GPU Hardware IDs (10 záznamov v DeviceInstall\Restrictions\DenyDeviceIDs)
   powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -LockGpuUpdates

   # Kedykoľvek v budúcnosti odomknúť:
   powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -UnlockGpuUpdates
   ```
3. **Automatické nastavenie novej / čistej inštalácie Windows 11 v jednom kroku:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -ApplyAll
   ```
   *(Vypne Fast Startup, nastaví `hidserv`, obnoví offline balík ovládačov alebo stiahne Intel WHQL `20.19.15.5171`, nainštaluje Boot Camp `6.0.6136` bez zásahu do GPU, zladí klávesnicu, prípadne s `-InstallInternalEsp` nasadí rEFInd na interný SSD a na záver zamkne GPU voči Windows Update.)*
4. **Dry-run audit bez akýchkoľvek zmien:** `powershell -ExecutionPolicy Bypass -File .\mbp115\scripts\Setup-MBP115-Windows11.ps1 -Check`
