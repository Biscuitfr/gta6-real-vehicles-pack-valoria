<h1 align="center">🚗 Valoria Real Vehicles</h1>

<p align="center">
  <strong>A new generation of real-world vehicle replacements for Grand Theft Auto VI.</strong>
</p>

<p align="center">
  <em>Quality over quantity. One vehicle at a time.</em>
</p>

<p align="center">
  <img src="https://img.shields.io/github/v/release/Biscuitfr/gta6-real-vehicles-pack-valoria?style=for-the-badge&color=ec4899" alt="Release">
  <img src="https://img.shields.io/github/downloads/Biscuitfr/gta6-real-vehicles-pack-valoria/total?style=for-the-badge&color=2ea44f" alt="Downloads">
  <img src="https://img.shields.io/github/stars/Biscuitfr/gta6-real-vehicles-pack-valoria?style=for-the-badge&color=yellow" alt="Stars">
  <img src="https://img.shields.io/badge/Platform-Windows-0078D4?style=for-the-badge&logo=windows" alt="Platform">
  <img src="https://img.shields.io/badge/GTA_VI-1.0.2.1-ec4899?style=for-the-badge" alt="Game Build">
  <img src="https://img.shields.io/badge/Development-Active-2ea44f?style=for-the-badge" alt="Development">
</p>

<p align="center">
  <a href="https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/latest"><strong>📥 Download</strong></a> •
  <a href="#-vehicle-catalog">🚘 Vehicles</a> •
  <a href="#-installation">📦 Installation</a> •
  <a href="#-development-roadmap">🗺️ Roadmap</a> •
  <a href="https://discord.gg/JAhaAT8bnj">💬 Discord</a>
</p>

---

## 📖 About

**Valoria Real Vehicles** is an independent vehicle modification project for Grand Theft Auto VI, developed and maintained by **Valoria Mods**.

Our mission is to bring iconic real-world vehicles to the streets of Vice City while preserving the native functionality of GTA VI's vehicle systems.

With **Version 2**, we are starting from scratch. The previous 157-vehicle collection has been replaced by a completely new conversion approach focused on quality, functionality, compatibility and responsible asset distribution.

> We don't want to simply add more cars. We want to make better cars.

Every vehicle is individually rebuilt around an original GTA VI vehicle, allowing it to integrate naturally into the game.

## ✨ What's New in Version 2?

| Feature | Description |
|---|---|
| 🚘 Vehicle conversions | Individually rebuilt real-world vehicles. |
| 🦴 Native skeletons | Preserves original GTA VI vehicle skeletons. |
| 🚪 Functional components | Native doors, hood, trunk, lights and paint systems. |
| 🎨 Customization | Preserves most original tuning systems. |
| 📦 Unified installer | Designed for LARP More Better, VODKA, Vodka Continued, Tequila, Suspect, Jaxe and SHADDER. |
| 🛡️ Non-destructive installation | Original game archives remain untouched. |
| 🧩 Modular architecture | Each vehicle has its own dedicated folder. |
| 💻 Local generation | Vehicles are generated directly on your computer. |
| 🔒 Responsible distribution | No original GTA VI game files included. |
| 🗑️ Easy uninstallation | Removes the files added by the installer. |

## 🆕 What's New in 2.3.2?

- 🚗 **Original cars still showing on Tequila Native?** Our loader missed the file that reads the cars there. This is fixed on our test engine; an in-game check is still pending.
- 🧩 **Works next to VISE.** When VISE changes textures, it could remove our loader without a word. The loader now takes its place back.
- 🚀 **Jaxe is supported by the installer.** It finds `bin\jaxe.exe` by itself: no need to add a `vodka.exe`. A player reports that the pack works on it. Keep **Mods (mods folder)** turned **On** in Jaxe.
- 🔎 **Launchers are found better:** SHADDER 12, SHADDER Native, and Suspect with its data in another folder. Tequila, Jaxe and LARP More Better are no longer listed twice.
- 🔧 **An interrupted install repairs itself.** Run the installer again: nothing to delete by hand.
- 💬 **Clearer messages,** for example when another mod changed `levels.rpf`, or when mods are switched off in Tequila.
- 📝 **A more useful log:** `mods\VODKA-CarPacks.log` says how many reads were seen and replaced.

The cars and sounds are the same as in 2.3.0.

## 🆕 What's New in 2.3.1?

- 🔎 **The installer finds your launcher in more places:** the folder where `VODKA-Setup.exe` installs (`%LOCALAPPDATA%\VODKA`), a Desktop synced by OneDrive, other drives, and the folder that VODKA, Vodka Continued and Tequila note in their own settings.
- 📁 **Add a folder** also accepts the folder above the launcher.
- 💬 If the search fails, the window says why.

The cars and sounds are the same as in 2.3.0.

## 🆕 What's New in 2.3.0?

- 🚘 **New car:** Porsche 911 GT3 RS, on the Comet S2.
- 🔊 **New real engine sound:** a recorded GT3 RS flat-six.
- 💡 **Shared lamps:** when cars from several Valoria downloads share a lamp table of the game, the installer now joins them.
- 🪟 **A real installer window.** Open `Valoria-Installer.exe`: it finds your launchers and your game, and speaks English and French. `install.bat` still works.
- 🔄 **Install over the previous version.** Run the new installer. There is no need to uninstall first.

## 🚘 Vehicle Catalog

<p align="center">
  <img src="https://img.shields.io/badge/Available_Vehicles-8-ec4899?style=for-the-badge" alt="Available Vehicles">
  <img src="https://img.shields.io/badge/More_Vehicles-Coming_Soon-blue?style=for-the-badge" alt="Coming Soon">
</p>

| Real-World Vehicle | GTA VI Replacement | Spawn ID |
|---|---|---|
| 🇩🇪 BMW M4 Competition | Übermacht Cypher | `cypher` |
| 🇩🇪 Audi RS7 2014 | Animus | `animus` |
| 🇺🇸 Ford Mustang 1965 | Dominator 1965 | `dominatorclassic` |
| 🇯🇵 Toyota AE86 Sprinter Trueno | Futo | `futo` |
| 🇸🇪 Volvo S90 Recharge | V-STR | `vstr` |
| 🇩🇪 Porsche 911 (930) Turbo 1975 | Comet Retro | `cometretro` |
| 🇺🇸 Chevrolet Corvette C2 1963 | Coquette Classic | `coquette2` |
| 🇩🇪 Porsche 911 GT3 RS | Comet S2 | `comet7` |

### 🏎️ BMW M4 Competition

- **Model:** 2021 BMW M4 Competition.
- **Replacement:** Übermacht Cypher.
- **Spawn ID:** `cypher`.
- **Original creator:** [Ricy (@ngon_3d)](https://sketchfab.com/ngon_3d).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/2021-bmw-m4-competition-d3f07b471d9f4a2c9a2acf79d88a3645).
- **Original license:** CC BY-NC 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Audi RS7 2014

- **Replacement:** Animus.
- **Spawn ID:** `animus`.
- **Engine sound:** real V8, included.
- **Original creator:** [drbanana](https://sketchfab.com/drbanana).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/audi-rs7-2014-384931e3cff9451db310bc74e45b99b6).
- **Original license:** CC BY 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Ford Mustang 1965

- **Replacement:** Dominator 1965.
- **Spawn ID:** `dominatorclassic`.
- **Original creator:** [Pooya_dh](https://sketchfab.com/Pooya_dh).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/ford-mustang-1965-5f4e3965f79540a9888b5d05acea5943).
- **Original license:** CC BY-NC 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Toyota AE86 Sprinter Trueno

- **Replacement:** Futo.
- **Spawn ID:** `futo`.
- **Original creator:** [Martin Trafas](https://sketchfab.com/Bexxie).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/toyota-ae86-sprinter-trueno-zenki-a5737bf3cc9b4179a6e5ebe173ff70d9).
- **Original license:** CC BY 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Volvo S90 Recharge

- **Replacement:** V-STR.
- **Spawn ID:** `vstr`.
- **Engine sound:** real four-cylinder, included.
- **Original creator:** [lazercar](https://sketchfab.com/lazercar).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/volvo-s90-recharge-free-9462b07c10244fd4a28d86846dc9e3a9).
- **Original license:** CC BY 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Porsche 911 (930) Turbo 1975

- **Replacement:** Comet Retro.
- **Spawn ID:** `cometretro`.
- **Original creator:** [Lionsharp Studios](https://sketchfab.com/lionsharp).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/free-1975-porsche-911-930-turbo-8568d9d14a994b9cae59499f0dbed21e).
- **Original license:** CC BY 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Chevrolet Corvette C2 1963

- **Replacement:** Coquette Classic.
- **Spawn ID:** `coquette2`.
- **Original creator:** [Kryox Shade](https://sketchfab.com/kryoxshade).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/1963-chevy-corvette-c2-stingray-11b73ee6e15445f6bd488d6ffc2b82a8).
- **Original license:** CC BY 4.0.
- **Conversion:** Valoria Mods.

### 🏎️ Porsche 911 GT3 RS

- **Replacement:** Comet S2.
- **Spawn ID:** `comet7`.
- **Engine sound:** real flat-six, included.
- **Original creator:** [jasonUWU](https://sketchfab.com/jason0128022280).
- **3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/porsche-911-gt3-rs-semester-2-5fd62615f72a4012a5ebc15cd4c64461).
- **Original license:** CC BY 4.0.
- **Conversion:** Valoria Mods.

## 🔊 Engine Sounds

| Sound | Heard on | Recording |
|---|---|---|
| Audi 4.0 TFSI V8 | Animus (RS7), and also the Paragon and Schafter S, which share it in the game | [The Drivers Hub](https://www.youtube.com/watch?v=G106vgrWvfc), CC BY 3.0 |
| Volvo T6 four-cylinder | V-STR (S90) | [FiExhaust](https://www.youtube.com/watch?v=wIZH4a6pyC0), CC BY 3.0 |
| Porsche 911 GT3 RS flat-six | Comet S2 (GT3 RS), and also the Astron and Growler, which share it in the game | [Automotion Media](https://www.youtube.com/watch?v=otznJ2rBoks), CC BY 3.0 |

Sounds work with or without the cars. More are in progress.

> 🚧 More vehicles are planned and will be introduced progressively once their models are cleared for redistribution and prepared for integration.

## 📋 Requirements

Before installing Valoria Real Vehicles, make sure you meet the following requirements:

- 💻 Windows PC.
- 🎮 GTA VI build **1.0.2.1**.
- 📁 Unmodified `levels.rpf` and `audio.rpf` archives.
- 🚀 LARP More Better, VODKA, Vodka Continued, Tequila, Suspect, Jaxe or SHADDER.

### 🔌 Launcher Compatibility

| Launcher | Status |
|---|---|
| LARP More Better 0.9.1 | 🟢 Tested in-game |
| LARP More Better 0.8.1 | 🟢 Tested in-game |
| VODKA | 🟡 Installer supported — in-game testing pending |
| Vodka Continued, Legacy and Native | 🟡 Installer supported — in-game testing pending |
| Tequila, Classic and Native | 🟡 Installer supported — in-game testing pending |
| Suspect Classic | 🟡 Installer supported — in-game testing pending |
| Suspect Native | 🟠 Not confirmed: choose Suspect's Classic engine |
| Jaxe | 🟢 Reported working by a player |
| SHADDER 11.5 and 12 | 🟡 Installer supported — in-game testing pending |
| SHADDER Native | 🟠 Installer supported — not confirmed |
| Other VODKA-based launchers | 🟠 Detected or manually selected — untested |
| Other GTA VI builds | 🔴 Unsupported |

Community feedback is welcome to help us improve compatibility.

## 📦 Installation

### 📥 Download

<p align="center">
  <a href="https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/latest">
    <img src="https://img.shields.io/badge/DOWNLOAD-VALORIA_REAL_VEHICLES-ec4899?style=for-the-badge&logo=github&logoColor=white" alt="Download">
  </a>
</p>

### 🛠️ Installation Instructions

1. Download `Valoria-Real-Vehicles-v2.3.2.zip`.
2. Extract the entire ZIP outside your game directory.
3. Close GTA VI and your launcher completely.
4. Open `Valoria-Installer.exe`.
5. Tick your launcher. Not in the list? Click **Add a folder**, or drop its folder on the window.
6. Choose cars and sounds, cars only, or sounds only.
7. If your game is not detected, select the folder containing `levels.rpf`.
8. Click **Install**. Building the cars takes a minute or two.
9. Launch GTA VI and spawn your desired vehicle.

<p align="center">
  <img src="installer/art/window.jpg" alt="The Valoria installer window" width="760">
</p>

The installer also opens the official Valoria Discord invitation in your browser. Joining is entirely optional.

**Windows shows a blue "Windows protected your PC" screen?** The program is not signed, because a signing certificate is paid. Its full source is in [`installer`](installer), and `installer\build.bat` builds it with the compiler that comes with Windows. If you prefer not to use it, run `install.bat`: it does exactly the same thing in a text window.

> 🛡️ Your original game files are only read, never modified.

## 🔄 Updating from an earlier 2.x

Close the game and your launcher, then run the new `Valoria-Installer.exe` or `install.bat`. It updates the loader and our cars, and adds what is missing. A car folder that you edited yourself is not replaced.

With LARP More Better 0.9, the installer uses the launcher's main folder instead of `bin`.

## 🔄 Upgrading from Version 1

> ⚠️ Version 2 is a complete rebuild, not a direct update to the previous 157-vehicle pack.

If you previously installed Valoria Real Vehicles v1.0.0:

1. Close GTA VI and your launcher.
2. Run the `uninstall.bat` provided with the original pack.
3. Complete the removal process.
4. Install Version 2 using its new installer.

Do not install both generations simultaneously, as they may replace the same vehicles.

The legacy pack remains available but is no longer actively maintained.

- 📦 [Legacy v1.0.0 Release](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/tag/v1.0.0)
- 📖 [Legacy Vehicle Catalog & Credits](VEHICLES.md)
- 🔗 [Original Project by Politohh](https://github.com/Politohh/gta6-real-vehicles-pack)

## ⚙️ How It Works

Valoria Real Vehicles uses a non-destructive approach to vehicle replacement.

The installer reads and verifies the required vehicle data from your original `levels.rpf` and `audio.rpf` archives. It then combines that data with the distributed conversion files to generate replacement vehicles locally on your computer.

The generated vehicles are loaded at runtime through the dedicated car pack loader.

Native engines read the archives without the game's DirectStorage. For them, the installer also packs each block again so that it fits in its original space, and the loader hands it to the engine in memory. The archives on disk stay as they are.

### 📂 Installation Structure

```text
Launcher/
├── cars/
│   └── Vehicle and sound folders/
└── mods/
    └── VODKA-CarPacks.dll
```

With Suspect, both folders are in its data folder (`%LOCALAPPDATA%\Suspect`, or the one you chose on its first page), so they stay when its engine is updated.

### 🔐 Installation Safeguards

- ✅ Original game archives remain untouched.
- ✅ Required game data is verified before installation.
- ✅ Unsupported game builds are rejected.
- ✅ Conflicting vehicle replacements are detected.
- ✅ No original game files are distributed.
- ✅ Vehicles can be managed independently.
- ✅ Uninstallation preserves unrelated and modified files.

## 🎛️ Vehicle Management

### ⏸️ Disable a Vehicle

Add an underscore (`_`) at the beginning of its folder name inside the `cars` directory.

### ▶️ Enable a Vehicle

Remove the underscore from the vehicle folder name.

### 🗑️ Uninstallation

1. Close GTA VI and your launcher.
2. Open `Valoria-Installer.exe` and choose **Uninstall**, or run `uninstall.bat`.
3. Select your launcher.
4. Choose what to remove.

The uninstaller removes the files added by Valoria while preserving unrelated and modified files.

## 🐛 Known Issues & Limitations

Valoria Real Vehicles remains under active development. Some limitations exist due to the current state of GTA VI modding tools and vehicle conversion techniques.

### General Limitations

- Some body panels may remain rigid during collisions.
- Wheels, brakes, engine and wipers use the original game's systems.
- Other GTA VI builds are not supported.
- Additional launcher configurations require further testing.

### BMW M4 Competition

- Off-road bumper options are currently empty.
- One tuning spoiler option is empty.
- One exhaust option retains its original position.
- One roof scoop may appear incorrectly positioned.

### Ford Mustang 1965

- Wheels and tuning parts are the game's own.
- The left gauge stays black.
- White stripes take the body colour.

### Porsche 911 (930) Turbo and Chevrolet Corvette C2

- Interior, engine and wheels are the game's own.
- Some tuning parts are empty.
- Corvette: the headlights are always raised.

### Porsche 911 GT3 RS

- Interior, engine and wheels are the game's own.
- Some tuning parts are empty.
- The door lettering disappears at a distance.

These limitations will be investigated as development progresses.

## 🗺️ Development Roadmap

### ✅ Completed

- [x] Completely redesigned vehicle conversion approach.
- [x] Native GTA VI skeleton preservation.
- [x] Modular vehicle installation.
- [x] Non-destructive game integration.
- [x] Unified installer and uninstaller.
- [x] Vehicle conflict detection.
- [x] BMW M4 Competition.
- [x] Audi RS7 2014.
- [x] Ford Mustang 1965.
- [x] First real engine sound.
- [x] LARP More Better 0.9 support.
- [x] Toyota AE86, Volvo S90, Porsche 911 (930) Turbo and Chevrolet Corvette C2.
- [x] Installer support for Tequila, Vodka Continued and Suspect Classic.
- [x] Porsche 911 GT3 RS and its real engine sound.

### 🚧 Upcoming

- [ ] Expand the vehicle catalog.
- [ ] More real engine sounds.
- [ ] Complete VODKA compatibility testing.
- [ ] Complete SHADDER compatibility testing.
- [ ] Complete Tequila, Vodka Continued and Suspect compatibility testing.
- [ ] Improve collision deformation.
- [ ] Improve tuning part compatibility.
- [ ] Improve vehicle materials and textures.
- [ ] Improve vehicle conversion tools.
- [ ] Improve installation diagnostics.
- [ ] Reduce vehicle-specific visual issues.
- [ ] Further vehicle optimization.

The roadmap may evolve depending on technical limitations, available tools and community feedback.

## 🎨 Vehicle Model Policy

Valoria Mods is committed to respecting the work and intellectual property of original creators and 3D artists.

A vehicle model may only be accepted when:

- It is an original creation.
- Its license permits adaptation and redistribution.
- Permission has been obtained where required.
- Attribution and licensing requirements are respected.

Models extracted from other video games are not accepted, even when their download pages claim that they are freely licensed.

**Original GTA VI game files are never distributed through this project.**

## 🐞 Bug Reports

Found a bug? Help us improve Valoria Real Vehicles by submitting a detailed report.

Please include:

- Valoria Real Vehicles version.
- GTA VI game build.
- Launcher name and version.
- Vehicle name and spawn ID.
- Description of the issue.
- Steps to reproduce the issue.
- Screenshots, videos or relevant logs.

<p align="center">
  <a href="https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/issues">
    <img src="https://img.shields.io/badge/GitHub-Report_a_Bug-d73a49?style=for-the-badge&logo=github" alt="Report a Bug">
  </a>
  <a href="https://discord.gg/JAhaAT8bnj">
    <img src="https://img.shields.io/badge/Discord-Get_Support-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Support">
  </a>
</p>

## 🤝 Contributing

Community contributions are always welcome!

You can help Valoria Mods by:

- 🐛 Reporting bugs.
- 🧪 Testing vehicle conversions.
- 🚘 Suggesting new vehicles.
- 📝 Improving documentation.
- 💻 Contributing technical improvements.
- 🎨 Creating original 3D vehicle models.
- 💬 Providing constructive feedback.

All contributions must respect applicable licenses and original creators' rights.

## ❤️ Credits

Valoria Real Vehicles would not be possible without the talented creators, developers and members of the modding community who contributed to the project.

| Contributor | Contribution |
|---|---|
| 🎨 **[Ricy (@ngon_3d)](https://sketchfab.com/ngon_3d)** | Original BMW M4 Competition 3D model |
| 🎨 **[drbanana](https://sketchfab.com/drbanana)** | Original Audi RS7 2014 3D model |
| 🎨 **[Pooya_dh](https://sketchfab.com/Pooya_dh)** | Original Ford Mustang 1965 3D model |
| 🎨 **[Martin Trafas](https://sketchfab.com/Bexxie)** | Original Toyota AE86 3D model |
| 🎨 **[lazercar](https://sketchfab.com/lazercar)** | Original Volvo S90 3D model |
| 🎨 **[Lionsharp Studios](https://sketchfab.com/lionsharp)** | Original Porsche 911 (930) Turbo 3D model |
| 🎨 **[Kryox Shade](https://sketchfab.com/kryoxshade)** | Original Chevrolet Corvette C2 3D model |
| 🎨 **[jasonUWU](https://sketchfab.com/jason0128022280)** | Original Porsche 911 GT3 RS 3D model |
| 🔊 **The Drivers Hub** | Audi V8 engine recording |
| 🔊 **FiExhaust** | Volvo engine recording |
| 🔊 **Automotion Media** | Porsche 911 GT3 RS engine recording |
| 🎨 **VTDAT23, outpiston, VuckyZ123** | 3D models used in version 2.0.0 |
| 🛠️ **[Kagasaki](https://gta6-mods.fr/en/profile/Kit2222/)** | Conversion methods, scripts and technical guidance |
| ⚙️ **[Zelbrad](https://github.com/Zelbrad)** | VIda LARP car pack format |
| 🔌 **VODKA-CarPacks** | Runtime vehicle pack loader |
| 🚗 **[Politohh](https://github.com/Politohh)** | Creator of the original 157-vehicle pack |
| 💻 **[BSC](https://github.com/Biscuitfr)** | Vehicle conversions, installer, development and maintenance |
| 💗 **Valoria Mods** | Project development and community support |

### 🔗 Original Resources

- [2021 BMW M4 Competition — Ricy](https://sketchfab.com/3d-models/2021-bmw-m4-competition-d3f07b471d9f4a2c9a2acf79d88a3645)
- [Audi RS7 2014 — drbanana](https://sketchfab.com/3d-models/audi-rs7-2014-384931e3cff9451db310bc74e45b99b6)
- [Ford Mustang 1965 — Pooya_dh](https://sketchfab.com/3d-models/ford-mustang-1965-5f4e3965f79540a9888b5d05acea5943)
- [Toyota AE86 Sprinter Trueno — Martin Trafas](https://sketchfab.com/3d-models/toyota-ae86-sprinter-trueno-zenki-a5737bf3cc9b4179a6e5ebe173ff70d9)
- [Volvo S90 Recharge — lazercar](https://sketchfab.com/3d-models/volvo-s90-recharge-free-9462b07c10244fd4a28d86846dc9e3a9)
- [Porsche 911 (930) Turbo 1975 — Lionsharp Studios](https://sketchfab.com/3d-models/free-1975-porsche-911-930-turbo-8568d9d14a994b9cae59499f0dbed21e)
- [Chevrolet Corvette C2 1963 — Kryox Shade](https://sketchfab.com/3d-models/1963-chevy-corvette-c2-stingray-11b73ee6e15445f6bd488d6ffc2b82a8)
- [Porsche 911 GT3 RS (semester 2) — jasonUWU](https://sketchfab.com/3d-models/porsche-911-gt3-rs-semester-2-5fd62615f72a4012a5ebc15cd4c64461)
- [Audi S6 engine and exhaust sound — The Drivers Hub](https://www.youtube.com/watch?v=G106vgrWvfc)
- [Volvo XC60 with Fi Exhaust — FiExhaust](https://www.youtube.com/watch?v=wIZH4a6pyC0)
- [Porsche 991 GT3 RS — Automotion Media](https://www.youtube.com/watch?v=otznJ2rBoks)
- [Kagasaki — GTA6-Mods.fr](https://gta6-mods.fr/en/profile/Kit2222/)
- [VIda LARP — Zelbrad](https://github.com/Zelbrad/VIda-R34)
- [Original GTA VI Real Vehicles Pack — Politohh](https://github.com/Politohh/gta6-real-vehicles-pack)

Full credit for all original models, tools and resources belongs to their respective creators.

## 📜 Licensing

<p align="center">
  <img src="https://img.shields.io/badge/License-CC_BY--NC--SA_4.0-orange?style=for-the-badge" alt="License">
  <img src="https://img.shields.io/badge/Loader-GPL--3.0-blue?style=for-the-badge" alt="Loader License">
  <img src="https://img.shields.io/badge/Project-Non_Commercial-green?style=for-the-badge" alt="Non Commercial">
</p>

| Component | License |
|---|---|
| Original BMW M4 3D model | [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) |
| Original Ford Mustang 1965 3D model | [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) |
| Original Audi RS7 2014 3D model | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Original Toyota AE86, Volvo S90, Porsche 911 (930) Turbo, Corvette C2 and Porsche 911 GT3 RS 3D models | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| Original Audi V8, Volvo and Porsche GT3 RS recordings | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) |
| Valoria vehicle conversions | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) |
| Scripts and tests | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) |
| VODKA-CarPacks loader | GPL-3.0-or-later |

Other third-party models retain their respective licenses.

The loader source code and license are available in the `loader` directory.

### 🚫 Non-Commercial Distribution

Valoria Real Vehicles is a free, non-commercial project.

Redistribution and adaptations must respect applicable attribution, non-commercial and share-alike requirements.

Selling non-commercial vehicle content or distributing it behind a paywall is prohibited.

## 🌐 Community

<p align="center">
  <a href="https://discord.gg/JAhaAT8bnj">
    <img src="https://img.shields.io/badge/Discord-Join_our_community-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Discord">
  </a>
  <a href="https://x.com/TomRico5">
    <img src="https://img.shields.io/badge/X-Follow_us-000000?style=for-the-badge&logo=x&logoColor=white" alt="X">
  </a>
  <a href="https://www.youtube.com/@valoria_fr">
    <img src="https://img.shields.io/badge/YouTube-Valoria-FF0000?style=for-the-badge&logo=youtube&logoColor=white" alt="YouTube">
  </a>
  <a href="https://gta6-mods.fr/en/profile/bsc/">
    <img src="https://img.shields.io/badge/GTA6--Mods-Our_Mods-ec4899?style=for-the-badge" alt="GTA6 Mods">
  </a>
</p>

Join our community to discover:

- 🔥 Exclusive development previews.
- 🚘 Upcoming vehicles.
- 📢 Official announcements.
- 📸 Screenshots and showcases.
- 🛠️ Technical support.
- 💡 Community suggestions.

## ⭐ Support the Project

Enjoying Valoria Real Vehicles?

Consider supporting the project by starring this repository, sharing it with friends, reporting bugs and joining our community.

<p align="center">
  <a href="https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria">
    <img src="https://img.shields.io/github/stars/Biscuitfr/gta6-real-vehicles-pack-valoria?style=for-the-badge&logo=github&label=Star%20this%20repository&color=yellow" alt="Star Repository">
  </a>
</p>

Every contribution helps us improve the project and create a better modding experience.

## ⚠️ Disclaimer

Valoria Real Vehicles is an independent, unofficial and non-commercial community modification.

This project is not affiliated with, endorsed by or sponsored by Rockstar Games, Take-Two Interactive or any vehicle manufacturer.

All trademarks, vehicle designs, game assets and third-party resources belong to their respective owners.

Users must provide their own copy of the game and comply with applicable licenses and terms.

Use this modification at your own risk.

---

<h2 align="center">VALORIA MODS</h2>

<p align="center">
  <strong>Real vehicles. New possibilities. A different Vice City.</strong>
</p>

<p align="center">
  <em>Quality over quantity. One vehicle at a time.</em>
</p>

<p align="center">
  🇫🇷 Developed and maintained in France by <strong>BSC — Valoria Mods</strong>.
</p>

<p align="center">
  ❤️ Made with passion for the GTA VI modding community.
</p>
