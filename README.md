# GTA VI Real Vehicles Pack (157 Vehicles — WIP)

![Views](https://hits.sh/github.com/Politohh/gta6-real-vehicles-pack.svg?style=for-the-badge&label=Views&color=0e75b6)
[![Downloads](https://img.shields.io/github/downloads/Politohh/gta6-real-vehicles-pack/total?style=for-the-badge&logo=github&label=Downloads&color=2ea44f)](https://github.com/Politohh/gta6-real-vehicles-pack/releases)

![Lamborghini Huracán LP 610-4 in GTA VI](screenshots/03-huracan-mountain.jpg)

An experimental, work-in-progress **157 real-world vehicle replacement pack** for **GTA VI** running on **Vodka** via **OpenSix Lite** + **Kerosene** (with custom private rims, converted lighting/glass/interiors, and the BMW M5 E60 V10 audio swap).

> **⚠️ Work-in-Progress / Known Bugs**
> This pack was built as a personal project and archived here so it isn't lost. Expect bugs and rough edges:
> - Some vehicles still have visual, collision, LOD, or door-physics quirks in motion.
> - **Game build requirement:** Built against the **Xbox Series 1.0.2.1** base archives (`levels.rpf` / `packs.rpf`) under **Vodka 0.8.1**. Because OpenSix Lite metadata pins the exact base archive size/header, it may not mount on a different GTA VI build.
> - Original GTA VI game files are **not** included — this only contains the OpenSix Lite overlay, loader, and Kerosene vehicle list.

---

## In-Game Screenshots

| | |
|---|---|
| ![Ferrari Portofino](screenshots/01-ferrari-portofino.jpg)<br>**Ferrari Portofino** *(Carbonizzare)* | ![Lamborghini Huracán LP 610-4](screenshots/02-lamborghini-huracan.jpg)<br>**Lamborghini Huracán LP 610-4** *(Tempesta)* |
| ![Porsche 911 GT3 (992)](screenshots/05-porsche-911-gt3-992.jpg)<br>**Porsche 911 GT3 (992)** *(Comet S2)* | ![Chevrolet Corvette C7 Stingray](screenshots/06-corvette-c7-stingray.jpg)<br>**Chevrolet Corvette C7 Stingray** *(Coquette)* |
| ![Ford Mustang Convertible (1965)](screenshots/07-mustang-1965-conv.jpg)<br>**Ford Mustang Convertible (1965)** *(Dominator Classic)* | ![Dodge Charger SRT Hellcat (2020)](screenshots/08-charger-hellcat-2020.jpg)<br>**Dodge Charger SRT Hellcat (2020)** *(Buffalo)* |
| ![BMW M3 CS G80](screenshots/09-bmw-m3-cs-g80.jpg)<br>**BMW M3 CS G80** *(Cypher)* | ![Audi RS5 Coupe (2018)](screenshots/10-audi-rs5-coupe.jpg)<br>**Audi RS5 Coupe (2018)** *(8F Drafter)* |
| ![Audi RS7 Sportback C8](screenshots/04-audi-rs7-c8.jpg)<br>**Audi RS7 Sportback C8** *(Animus)* | ![BMW M4 Competition Convertible G83](screenshots/14-bmw-m4-g83-conv.jpg)<br>**BMW M4 Competition Convertible G83** *(APOC)* |
| ![BMW M5 E60](screenshots/11-bmw-m5-e60.jpg)<br>**BMW M5 E60** *(Schafter V12)* | ![Mercedes-AMG S63 W222](screenshots/12-mercedes-s63-w222.jpg)<br>**Mercedes-AMG S63 W222** *(Schafter S)* |
| ![Ford F-150 Raptor (2018)](screenshots/15-ford-f150-raptor.jpg)<br>**Ford F-150 Raptor (2018)** *(Caracara 4x4)* | ![Mercedes-Benz G 63 AMG](screenshots/16-mercedes-g63-amg.jpg)<br>**Mercedes-Benz G 63 AMG** *(Dubsta)* |
| ![BMW X5 G05 (2024)](screenshots/13-bmw-x5-g05.jpg)<br>**BMW X5 G05 (2024)** *(Rebla GTS)* | |

---

## Included Vehicles (157)

| Category | Count |
|---|---:|
| Sedans (Original Pair: BMW M5 E60 & Mercedes-AMG S63) | 2 |
| Super | 6 |
| Sports | 11 |
| Sports Classics | 14 |
| Muscle | 15 |
| Coupes & Sedans | 44 |
| SUVs & Pickups | 42 |
| Off-Road | 10 |
| Motorcycles | 13 |
| **Total** | **157** |

👉 **[See the full list of all 157 vehicles and original mod author credits in VEHICLES.md](VEHICLES.md)**

---

## How to Install (Simple 3-Step Setup)

### Requirements
- **GTA VI** running via **[Vodka](https://github.com/skuza-oss/vodka)**
- **[Kerosene](https://github.com/ACDevkit/Kerosene)** installed in `game\vodka\mods\` (optional, but recommended for spawning cars by name)
- ~**4 GB** of free disk space during install (~**3.7 GB** installed)
- **Close GTA VI** before running the installer (Vodka Launcher can stay open)

### Steps
1. Click the green **Code** button above → **Download ZIP**, and extract it anywhere (for example, your Desktop or Downloads folder).
2. Double-click **`install.bat`**.
3. Confirm your GTA VI `game` folder (it auto-detects `C:\Games\Grand Theft Auto VI\game`, or you can paste your own path).

The installer will automatically:
- Download the latest release files from GitHub (~3.7 GB total, split into two parts + extras)
- Verify every file's **SHA-256 checksum**
- Reassemble `levels.o6tail` and verify its integrity
- Back up your existing `vodka\xinput1_4.dll` and `vodka\mods\Kerosene\vehicles_captured.txt`
- Install the 157-vehicle overlay (`game\mods\`), the OpenSix Lite loader (`game\vodka\xinput1_4.dll`, which automatically chains into `ViceHook.dll` / Kerosene), and the 157-car Kerosene menu list (`vehicles_captured.txt`)

### Recommended Vodka Setting
In Vodka's graphics settings, raise **`Vehicle HD Count`** from `2` to **`8`–`16`** (if your GPU VRAM allows). Leaving it at `2` forces nearby traffic and parked cars onto lower-detail models even up close.

---

## Toggling Off / Uninstalling

- **Temporarily disable / re-enable all 157 cars:** Close GTA VI and double-click **`toggle.bat`**. This switches between the 157 real cars and stock GTA VI cars in one second without deleting any files.
- **Uninstall completely:** Close GTA VI and double-click **`uninstall.bat`**. This removes `game\mods\` and restores your backed-up `xinput1_4.dll` and `vehicles_captured.txt`.
- **Updating Kerosene later:** If you update Kerosene, **do not** overwrite `game\vodka\xinput1_4.dll` with Kerosene's own `xinput1_4.dll` — our OpenSix Lite `xinput1_4.dll` already loads `mods\ViceHook.dll` and `Kerosene.asi`. Just update `mods\ViceHook.dll`, `mods\Kerosene.asi`, and the `mods\Kerosene\` data files.

---

## Manual Install (Alternative)

If you prefer to install by hand from the [Releases](../../releases/latest) page:
1. Download `levels.o6tail.part1`, `levels.o6tail.part2`, and `pack-extras.zip`.
2. Combine the two parts into `levels.o6tail`:
   ```cmd
   copy /b levels.o6tail.part1 + levels.o6tail.part2 levels.o6tail
   ```
3. Extract `pack-extras.zip` into your GTA VI `game` folder (`mods\`, `vodka\xinput1_4.dll`, `vodka\mods\Kerosene\vehicles_captured.txt`).
4. Move the combined `levels.o6tail` into `game\mods\levels.o6tail`.

---

## Credits & Acknowledgements

- **Tools:** [OpenSix](https://github.com/OpenSix), [Vodka](https://github.com/skuza-oss/vodka), [Kerosene](https://github.com/ACDevkit/Kerosene), and [ViceHook](https://github.com/0x000NULL/vicehook).
- **Vehicle Models:** All 157 real-world vehicle models were created by talented GTA V modding community authors on GTA5-Mods.com and GTAinside.com. Individual links are listed in [VEHICLES.md](VEHICLES.md). If you are an original author and would like your model credited differently or removed, please open an issue.
