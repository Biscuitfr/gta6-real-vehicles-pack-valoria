# GTA VI Real Vehicles Pack (157 Vehicles — WIP)

An experimental, work-in-progress **157 real-world vehicle replacement pack** for **GTA VI** running on **Vodka** via **OpenSix Lite** + **Kerosene** (with custom private rims, converted lighting/glass/interiors, and the BMW M5 E60 V10 audio swap).

> **⚠️ Work-in-Progress / Known Bugs**
> This pack was built as a personal project and archived here so it isn't lost. Expect bugs and rough edges:
> - Some vehicles still have visual, collision, LOD, or door-physics quirks in motion.
> - **Game build requirement:** Built against the **Xbox Series 1.0.2.1** base archives (`levels.rpf` / `packs.rpf`) under **Vodka 0.8.1**. Because OpenSix Lite metadata pins the exact base archive size/header, it may not mount on a different GTA VI build.
> - Original GTA VI game files are **not** included — this only contains the OpenSix Lite overlay, loader, and Kerosene vehicle list.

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
