# GTA VI Real Vehicles Pack - Valoria (157 Vehicles — WIP)

<p align="center">
  <strong>Community Continuation by Valoria</strong>
  <br>
  An experimental real-world vehicle replacement pack for Grand Theft Auto VI on PC.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-PC-blue?style=for-the-badge">
  <img src="https://img.shields.io/badge/Vehicles-157-orange?style=for-the-badge">
  <img src="https://img.shields.io/badge/Status-WIP-yellow?style=for-the-badge">
  <img src="https://img.shields.io/badge/Maintained%20by-Valoria-white?style=for-the-badge">
</p>

![Lamborghini Huracán LP 610-4 in GTA VI](screenshots/03-huracan-mountain.jpg)

An experimental, work-in-progress **157 real-world vehicle replacement pack** for **GTA VI**, running on **Vodka** via **OpenSix Lite** and **Kerosene**.

The pack includes real-world vehicle replacements, custom private rims, converted lighting, glass and interiors, as well as the BMW M5 E60 V10 audio swap.

---

## About This Project

This repository is a community continuation of the original **GTA VI Real Vehicles Pack**, initially created by **Politohh**.

Following the original developer's decision to pause development while waiting for the official release of GTA VI and better modding tools, Valoria is continuing the project and maintaining its development.

Our objective is to preserve the original work while improving the existing pack, addressing known issues and exploring further possibilities for GTA VI vehicle modding.

The original project and its contributions remain credited to their respective creators.

### Project Objectives

- Maintain and improve the existing 157-vehicle pack.
- Investigate and fix existing visual and technical issues.
- Improve vehicle collisions, handling and door physics.
- Improve compatibility with future game versions and modding tools.
- Maintain installation and configuration tools.
- Document modifications and development progress.
- Preserve the credits of all original vehicle creators and contributors.

> **Important:** This is a work in progress. Existing modifications may contain bugs, incomplete features or compatibility limitations.

## In-Game Screenshots

| | |
|---|---|
| ![Ferrari Portofino](screenshots/01-ferrari-portofino.jpg) **Ferrari Portofino** *(Carbonizzare)* | ![Lamborghini Huracán LP 610-4](screenshots/02-lamborghini-huracan.jpg) **Lamborghini Huracán LP 610-4** *(Tempesta)* |
| ![Porsche 911 GT3](screenshots/05-porsche-911-gt3-992.jpg) **Porsche 911 GT3 (992)** *(Comet S2)* | ![Chevrolet Corvette C7 Stingray](screenshots/06-corvette-c7-stingray.jpg) **Chevrolet Corvette C7 Stingray** *(Coquette)* |
| ![Ford Mustang](screenshots/07-mustang-1965-conv.jpg) **Ford Mustang Convertible (1965)** *(Dominator Classic)* | ![Dodge Charger](screenshots/08-charger-hellcat-2020.jpg) **Dodge Charger SRT Hellcat (2020)** *(Buffalo)* |
| ![BMW M3](screenshots/09-bmw-m3-cs-g80.jpg) **BMW M3 CS G80** *(Cypher)* | ![Audi RS5](screenshots/10-audi-rs5-coupe.jpg) **Audi RS5 Coupe (2018)** *(8F Drafter)* |
| ![Audi RS7](screenshots/04-audi-rs7-c8.jpg) **Audi RS7 Sportback C8** *(Animus)* | ![BMW M4](screenshots/14-bmw-m4-g83-conv.jpg) **BMW M4 Competition Convertible G83** *(APOC)* |
| ![BMW M5](screenshots/11-bmw-m5-e60.jpg) **BMW M5 E60** *(Schafter V12)* | ![Mercedes S63](screenshots/12-mercedes-s63-w222.jpg) **Mercedes-AMG S63 W222** *(Schafter S)* |
| ![Ford F150](screenshots/15-ford-f150-raptor.jpg) **Ford F-150 Raptor (2018)** *(Caracara 4x4)* | ![Mercedes G63](screenshots/16-mercedes-g63-amg.jpg) **Mercedes-Benz G 63 AMG** *(Dubsta)* |
| ![BMW X5](screenshots/13-bmw-x5-g05.jpg) **BMW X5 G05 (2024)** *(Rebla GTS)* | |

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

**[See the complete vehicle list and original author credits in VEHICLES.md](VEHICLES.md)**

---

## Installation

### Requirements

- **GTA VI** (Xbox Series build 1.0.2.1 base archives).
- **[Vodka](https://github.com/skuza-oss/vodka)** — supports Vodka 0.9.0+ and 0.8.x installations.
- **[OpenSix Lite](https://github.com/OpenSix)** — required for the vehicle overlay.
- **[Kerosene](https://github.com/ACDevkit/Kerosene)** — recommended for spawning vehicles by name.
- Approximately **4 GB of free disk space** during installation (approximately 3.7 GB installed).
- GTA VI must be closed before running the installer.

### Simple 3-Step Setup

1. Download the repository using GitHub's green **Code** button and select **Download ZIP**.
2. Extract the archive to a location of your choice.
3. Run `install.bat` and follow the instructions.

The installer is designed to:

- Download the required release files.
- Verify downloaded files using SHA-256 checksums.
- Reassemble the `levels.o6tail` archive.
- Verify archive integrity.
- Synchronize OpenSix Lite metadata timestamps with the local game archives.
- Back up existing `xinput1_4.dll` and Kerosene vehicle-list files.
- Install the vehicle overlay and required loader files.
- Install the 157-vehicle Kerosene menu list.

### Recommended Vodka Settings

In Vodka's graphics settings, consider increasing:

`Vehicle HD Count`

The original project recommends a value between **8 and 16**, depending on available GPU VRAM.

This can help keep nearby traffic and parked vehicles at higher detail levels.

---

## Toggling Off / Uninstalling

### Temporarily Disable or Re-enable the Pack

1. Close GTA VI.
2. Run `toggle.bat`.
3. The script switches between the original GTA VI vehicles and the replacement vehicles.

### Complete Uninstallation

1. Close GTA VI.
2. Run `uninstall.bat`.
3. The script removes the installed overlay and restores the backed-up files where available.

### Updating Kerosene

When updating Kerosene, make sure not to overwrite the OpenSix Lite loader's `xinput1_4.dll` with another loader version.

The original installation uses its own loader configuration to load the relevant components, including ViceHook and Kerosene.

Check the compatibility of any updated components before replacing existing files.

---

## Manual Installation

A manual installation is also possible using the files provided in the Releases section.

The original installation procedure uses:

- `levels.o6tail.part1`
- `levels.o6tail.part2`
- `pack-extras.zip`

The two archive parts must be combined into `levels.o6tail`.

```cmd
copy /b levels.o6tail.part1 + levels.o6tail.part2 levels.o6tail
```

Afterwards, the required overlay files and loader components must be placed in their corresponding GTA VI and Vodka directories.

**Important:** The `.o6meta` metadata files must match the relevant local game archives. Follow the original installation documentation and verify compatibility before using a manual installation.

---

## Known Issues & Compatibility

This project is still under development.

Some known limitations include:

- Visual inconsistencies on certain vehicles.
- Collision-related issues.
- LOD and model detail inconsistencies.
- Door physics quirks.
- Potential compatibility problems following game updates.
- Dependencies on specific versions of Vodka and OpenSix Lite.

### Game Build Requirement

The original pack was built against the **Xbox Series 1.0.2.1** base archives (`levels.rpf` and `packs.rpf`) under **Vodka 0.8.1**.

OpenSix Lite metadata may prevent mounting on different game builds.

Compatibility with other versions must be tested before being considered supported.

Original GTA VI game files are not included in this repository.

---

## Development & Contributions

Valoria intends to continue improving this project while preserving the original work.

Potential development areas include:

- Vehicle collision improvements.
- Door and animation physics.
- Visual and texture fixes.
- LOD improvements.
- Compatibility testing.
- Installer improvements.
- Documentation and vehicle-list maintenance.

If you encounter an issue or want to contribute, you can open a GitHub Issue or submit a Pull Request.

Please include relevant information such as the vehicle name, game build, mod version and screenshots or logs whenever possible.

---

## Credits & Acknowledgements

### Original Project

**Politohh** — Original creator and developer of the GTA VI Real Vehicles Pack.

We would like to acknowledge the original work and development that made this project possible.

### Tools & Dependencies

- [OpenSix](https://github.com/OpenSix)
- [Vodka](https://github.com/skuza-oss/vodka)
- [Kerosene](https://github.com/ACDevkit/Kerosene)
- [ViceHook](https://github.com/0x000NULL/vicehook)

### Vehicle Models

The 157 real-world vehicle models originate from talented creators within the GTA V modding community, including authors publishing on GTA5-Mods.com and GTAinside.com.

Individual creators and their original releases are documented in **[VEHICLES.md](VEHICLES.md)**.

All third-party models, assets and resources remain subject to their respective creators' rights and usage conditions.

If you are an original author and have questions regarding attribution or the use of your work, please contact the maintainers.

---

## Community & Socials

Follow Valoria and stay up to date with the latest development news, updates and announcements.

<p align="center">
  <a href="https://x.com/TomRico5">
    <img src="https://img.shields.io/badge/X-TomRico5-black?style=for-the-badge&logo=x" alt="Follow Valoria on X">
  </a>
  <a href="https://discord.gg/BASZ5w4bzp">
    <img src="https://img.shields.io/badge/Discord-Join%20our%20community-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Join our Discord">
  </a>
  <a href="https://www.youtube.com/@valoria_fr">
    <img src="https://img.shields.io/badge/YouTube-Valoria-red?style=for-the-badge&logo=youtube&logoColor=white" alt="Subscribe to Valoria on YouTube">
  </a>
</p>

<p align="center">
  <a href="https://x.com/TomRico5">X / Twitter</a> •
  <a href="https://discord.gg/BASZ5w4bzp">Discord</a> •
  <a href="https://www.youtube.com/@valoria_fr">YouTube</a>
</p>

---

## Disclaimer

This is an independent, community-driven modding project.

This project is not affiliated with, endorsed by or officially associated with Rockstar Games or Take-Two Interactive.

Grand Theft Auto VI and all related trademarks and intellectual property belong to their respective owners.

Users are responsible for ensuring that their use of modifications complies with applicable game policies and terms.

---

<p align="center">
  <strong>VALORIA</strong>
  <br>
  <sub>Continuing the project. Improving the experience.</sub>
</p>
