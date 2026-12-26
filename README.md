<h1 align="center">Valoria Real Vehicles</h1>

<p align="center">
  <strong>A new generation of real-world vehicle replacements for Grand Theft Auto VI.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-PC-1f2937?style=for-the-badge" alt="Platform">
  <img src="https://img.shields.io/badge/Generation-V2-ec4899?style=for-the-badge" alt="Generation">
  <img src="https://img.shields.io/badge/Game_Build-1.0.2.1-blue?style=for-the-badge" alt="Game Build">
  <img src="https://img.shields.io/badge/Development-Active-2ea44f?style=for-the-badge" alt="Development">
  <img src="https://img.shields.io/badge/Non--Commercial-CC_BY--NC--SA_4.0-orange?style=for-the-badge" alt="License">
</p>

<p align="center">
  <a href="https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/latest"><strong>Download Latest Release</strong></a> •
  <a href="#installation">Installation</a> •
  <a href="#vehicle-catalog">Vehicles</a> •
  <a href="#credits">Credits</a> •
  <a href="https://discord.gg/JAhaAT8bnj">Discord</a>
</p>

---

## About

**Valoria Real Vehicles** is an independent vehicle modification project for Grand Theft Auto VI, developed and maintained by **Valoria Mods**.

Version 2 represents a complete rebuild of the project, moving away from the previous 157-vehicle pack and introducing a new vehicle conversion approach focused on quality, functionality, compatibility and responsible asset distribution.

Instead of prioritizing the number of available vehicles, our goal is to deliver carefully converted real-world vehicles that integrate naturally into the GTA VI experience.

**Quality over quantity.**

## What's New in Version 2

The second generation of Valoria Real Vehicles introduces a completely redesigned approach to vehicle replacements.

| Feature | Description |
|---|---|
| New conversion method | Vehicles rebuilt around original GTA VI vehicle structures. |
| Native skeletons | Original vehicle skeletons and supported game mechanics are preserved. |
| Functional components | Doors, bonnet, boot, lights, paint and most tuning components use native game systems. |
| Unified installer | One installer designed for LARP, VODKA, SHADDER and other VODKA-based launchers. |
| Non-destructive installation | Original game archives remain unmodified. |
| Modular vehicle system | Each vehicle is installed in its own dedicated folder. |
| Local vehicle generation | Required original game data is processed directly on the user's computer. |
| Responsible distribution | No original game files are included in the download. |

## Vehicle Catalog

Every vehicle is individually converted, reviewed and tested before being added to the project.

| Vehicle | Original Vehicle | Spawn ID | Model Creator | Status |
|---|---|---|---|---|
| BMW M4 Competition | Übermacht Cypher | `cypher` | [Ricy](https://sketchfab.com/ngon_3d) | Tested on LARP 0.8.1 |

### BMW M4 Competition

- **Model:** 2021 BMW M4 Competition.
- **Replacement:** Übermacht Cypher.
- **Spawn ID:** `cypher`.
- **Original 3D model:** [View on Sketchfab](https://sketchfab.com/3d-models/2021-bmw-m4-competition-d3f07b471d9f4a2c9a2acf79d88a3645).
- **Model creator:** Ricy (@ngon_3d).
- **Original model license:** CC BY-NC 4.0.
- **Conversion:** Valoria Mods.

Additional vehicles will be introduced progressively once their models have been reviewed, cleared for redistribution and prepared for integration.

## Installation

### Requirements

- GTA VI build **1.0.2.1**.
- An unmodified `levels.rpf` archive.
- A supported or compatible launcher.
- Windows PC.

### Launcher Compatibility

| Launcher | Compatibility Status |
|---|---|
| LARP More Better 0.8.1 | Tested in game in a separate test installation |
| VODKA | Installer support — in-game testing pending |
| SHADDER 11.5 | Installer support — in-game testing pending |
| Other VODKA-based launchers | Automatic detection or manual selection — untested |

Compatibility with other game builds and launcher versions is not guaranteed.

### Download

Download the latest available version from the official GitHub Releases page.

**[Download Valoria Real Vehicles](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/latest)**

### Installation Instructions

1. Download the latest release.
2. Close GTA VI and your launcher completely.
3. Extract the entire ZIP archive into a folder outside your game directory.
4. Run `install.bat`.
5. Select your launcher from the available options.
6. If automatic detection fails, select your installation directory manually.
7. Wait for the installer to complete.
8. Launch GTA VI as usual.

The installer also opens the official Valoria Discord invitation in your browser. Joining the server is entirely optional.

## Upgrading from Version 1

> **Important:** Version 2 is not an update to the original 157-vehicle pack. It is a complete replacement built using a different conversion and installation approach.

If you previously installed Valoria Real Vehicles v1.0.0:

1. Close GTA VI and your launcher.
2. Run the `uninstall.bat` provided with your original installation.
3. Complete the removal process.
4. Install Version 2 using its new installer.

Do not install both generations simultaneously, as they may replace the same vehicles.

The previous 157-vehicle pack is no longer actively maintained but remains available for users who wish to continue using it.

- [Legacy v1.0.0 Release](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/tag/v1.0.0)
- [Legacy Vehicle Catalog & Credits](VEHICLES.md)
- [Original Project by Politohh](https://github.com/Politohh/gta6-real-vehicles-pack)

## How It Works

Valoria Real Vehicles uses a non-destructive approach to vehicle replacement.

The installer reads and verifies the required vehicle data from your original `levels.rpf` archive and combines it with the distributed conversion data to generate the replacement vehicle locally.

The generated vehicles are loaded at runtime through the dedicated car pack loader.

### Installation Structure

The following components are installed beside the launcher's engine:

```text
Launcher/
├── cars/
│   └── Vehicle folders/
└── mods/
    └── VODKA-CarPacks.dll
```

### Installation Safeguards

- Original game archives remain untouched.
- Required game data is verified before installation.
- Unsupported game builds are rejected.
- Conflicting vehicle replacements are detected.
- Original game files are not distributed.
- Each vehicle can be managed independently.
- Uninstallation preserves unrelated and modified files.

## Managing Vehicles

### Disable a Vehicle

To temporarily disable an individual vehicle, add an underscore (`_`) at the beginning of its folder name inside the `cars` directory.

### Re-enable a Vehicle

Remove the underscore from the vehicle folder name.

### Uninstallation

1. Close GTA VI and your launcher.
2. Run `uninstall.bat`.
3. Follow the on-screen instructions.

The uninstaller removes the files added by the installer while preserving unrelated files and files that have been modified after installation.

## Known Issues & Limitations

Valoria Real Vehicles is under active development. Some limitations remain due to the current state of GTA VI modding tools and vehicle conversion techniques.

### General Limitations

- Some body panels may remain rigid during collisions because the replacement geometry extends beyond the original vehicle's damage zones.
- Wheels, brakes, engine and wipers use the original game's systems.
- Compatibility with other game builds is not supported.
- Additional launcher configurations require further testing.

### BMW M4 Competition

- Off-road bumper options are currently empty.
- One tuning spoiler option is empty.
- One exhaust option retains its original position.
- One roof scoop may appear incorrectly positioned.

These limitations will be investigated as development progresses.

## Development Roadmap

### Core System

- [x] New vehicle conversion approach.
- [x] Original GTA VI skeleton preservation.
- [x] Modular vehicle installation.
- [x] Non-destructive game integration.
- [x] Unified installer.
- [x] Vehicle conflict detection.
- [x] Uninstallation support.
- [x] First BMW M4 Competition in-game test.
- [ ] Complete VODKA in-game compatibility testing.
- [ ] Complete SHADDER in-game compatibility testing.

### Future Development Goals

- [ ] Expand the vehicle catalog.
- [ ] Improve collision deformation.
- [ ] Improve tuning part compatibility.
- [ ] Improve vehicle materials and textures.
- [ ] Improve conversion and optimization tools.
- [ ] Expand launcher compatibility testing.
- [ ] Improve installation diagnostics.
- [ ] Reduce vehicle-specific visual issues.

The roadmap is subject to change depending on technical limitations, available tools and development progress.

## Vehicle Model Policy

Valoria Mods is committed to respecting the work and intellectual property of 3D artists and original creators.

A vehicle model may only be accepted when:

- It is an original creation.
- Its license permits the intended adaptation and redistribution.
- The original creator has granted permission where required.
- Attribution and licensing requirements are respected.

Models extracted from other video games are not accepted, even when an upload page claims that they are freely licensed.

Original GTA VI game files are never distributed through this project.

## Bug Reports

If you encounter an issue, please report it through GitHub Issues or our Discord community.

Include the following information:

- Valoria Real Vehicles version.
- GTA VI game build.
- Launcher name and version.
- Vehicle name and spawn ID.
- Description of the issue.
- Steps to reproduce the issue.
- Screenshots, videos or relevant logs.

**[Report an Issue](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/issues)**

## Contributing

Community contributions are welcome.

You can help the project by:

- Reporting bugs.
- Testing vehicle conversions.
- Suggesting new vehicles.
- Improving documentation.
- Contributing technical improvements.
- Creating original 3D vehicle models.
- Providing feedback on vehicle quality and performance.

All contributions must respect the applicable licenses and original creators' rights.

## Credits

Valoria Real Vehicles would not be possible without the work of talented creators, developers and members of the modding community.

| Contributor | Contribution |
|---|---|
| **[Ricy (@ngon_3d)](https://sketchfab.com/ngon_3d)** | Original 2021 BMW M4 Competition 3D model |
| **Kagasaki** | Vehicle conversion method, scripts and technical advice |
| **[Zelbrad](https://github.com/Zelbrad)** | VIda LARP car pack format |
| **VODKA-CarPacks** | Runtime vehicle pack loader |
| **[Politohh](https://github.com/Politohh)** | Creator of the original 157-vehicle pack |
| **[BSC](https://github.com/Biscuitfr)** | Vehicle conversions, installer, development and maintenance |
| **Valoria Mods** | Project development and community support |

### Original Resources

- [2021 BMW M4 Competition — Ricy](https://sketchfab.com/3d-models/2021-bmw-m4-competition-d3f07b471d9f4a2c9a2acf79d88a3645)
- [Kagasaki — GTA6-Mods.fr](https://gta6-mods.fr/en/profile/Kit2222/)
- [VIda LARP — Zelbrad](https://github.com/Zelbrad/VIda-R34)
- [Original GTA VI Real Vehicles Pack — Politohh](https://github.com/Politohh/gta6-real-vehicles-pack)

Full credit for all original models, tools and resources belongs to their respective creators.

## Licensing

Different components of this project are distributed under their respective licenses.

| Component | License |
|---|---|
| Original BMW M4 3D model | [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) |
| Valoria vehicle conversions | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) |
| Scripts and tests | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) |
| VODKA-CarPacks loader | GPL-3.0-or-later |

The loader source code and its license are available in the `loader` directory.

### Non-Commercial Distribution

Valoria Real Vehicles is a free, non-commercial project.

Redistribution and adaptations must respect the applicable licenses, including attribution, non-commercial use and share-alike requirements where applicable.

Selling the non-commercial vehicle content or distributing it behind a paywall is prohibited.

## Community

<p align="center">
  <a href="https://discord.gg/JAhaAT8bnj">
    <img src="https://img.shields.io/badge/Discord-Join_our_community-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Discord">
  </a>
  <a href="https://x.com/TomRico5">
    <img src="https://img.shields.io/badge/X-Follow_us-black?style=for-the-badge&logo=x" alt="X">
  </a>
  <a href="https://www.youtube.com/@valoria_fr">
    <img src="https://img.shields.io/badge/YouTube-Valoria-FF0000?style=for-the-badge&logo=youtube&logoColor=white" alt="YouTube">
  </a>
</p>

Join our community to discover development previews, upcoming vehicles, project announcements and technical support.

## Support the Project

You can support Valoria Mods by:

- Starring this repository.
- Sharing the project with others.
- Reporting bugs.
- Providing constructive feedback.
- Joining our community.
- Supporting original 3D artists.

Every contribution helps us improve the project.

## Disclaimer

Valoria Real Vehicles is an independent, unofficial and non-commercial community modification.

This project is not affiliated with, endorsed by or sponsored by Rockstar Games, Take-Two Interactive or any vehicle manufacturer.

All trademarks, vehicle designs, game assets and third-party resources belong to their respective owners.

Users must provide their own copy of the game and comply with applicable licenses and terms.

Use this modification at your own risk.

---

<p align="center">
  <strong>Developed and maintained by BSC — Valoria Mods 🇫🇷</strong>
</p>

<p align="center">
  <em>Quality over quantity. One vehicle at a time.</em>
</p>

<p align="center">
  ⭐ If you enjoy our work, consider starring this repository!
</p>
