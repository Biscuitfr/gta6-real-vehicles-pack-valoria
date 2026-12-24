<h1 align="center">Valoria Real Vehicles for GTA VI</h1>

<p align="center">
  <strong>157 vehicle replacements · Community continuation of Politohh’s original pack</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-PC-1f2937?style=for-the-badge" alt="PC">
  <img src="https://img.shields.io/badge/Vehicles-157-e66a25?style=for-the-badge" alt="157 vehicles">
  <img src="https://img.shields.io/badge/Preview-v1.1.0-b45309?style=for-the-badge" alt="v1.1.0 development preview">
  <img src="https://img.shields.io/badge/Pipeline-In%20development-475569?style=for-the-badge" alt="Pipeline in development">
</p>

![Lamborghini Huracán LP 610-4 replacing the Tempesta on a mountain road in GTA VI](screenshots/03-huracan-mountain.jpg)

<p align="center">
  <a href="#development-preview">v1.1.0 preview</a> ·
  <a href="#installation">Install the pack</a> ·
  <a href="VEHICLES.md">Vehicle list and spawn IDs</a> ·
  <a href="#gallery">Gallery</a> ·
  <a href="#valoria-pipeline">Valoria Pipeline</a> ·
  <a href="#community">Community</a>
</p>

The **157-vehicle pack** replaces fictional vehicles in GTA VI with real-world cars, trucks and motorcycles. It includes custom private rims, converted lighting, glass and interiors, plus a V10 audio swap for the BMW M5 E60.

**Valoria** continues the project after original creator **Politohh** paused development while waiting for the official GTA VI release and improved modding tools. Our priorities are to keep the existing pack usable, fix vehicle-specific issues and preserve each contributor’s credit.

| What you want to do | Where to start |
| --- | --- |
| Play with the current pack | Follow the [Windows installation guide](#installation). The pack uses Vodka and OpenSix Lite. No Python or Sketchfab account is required. |
| Find a vehicle or credit | Open [VEHICLES.md](VEHICLES.md) for all 157 replacements, spawn IDs and source references. |
| Follow development | Read about [Valoria Pipeline](#valoria-pipeline), the separate Python tools being developed for future replacements. |

## Development preview

**Valoria v1.1.0 is in local testing.** The [public installer](#installation) is still **v1.0.0**. The preview tools and vehicle experiments below are separate from that download.

| Area | What we are testing |
| --- | --- |
| Performance | An optional 6 GB VRAM profile turns off neural rendering and lowers texture detail by one step. Changes require confirmation and can be restored. Frame-time gains have yet to be measured. |
| Installation | A read-only check reports the state of the overlay and its manifest. |
| Doors | A reversible diagnostic disables redirects for the 42 SUVs and pickups as a group to help isolate door stretching. The Blender tool checks panel weights and deformation cells at both high and medium detail. |
| Glass and convertible roofs | We are testing how to keep the original panes and roof mechanism when replacing bodywork. Glass damage and roof movement still need in-game verification. |

See the [Valoria Pipeline](#valoria-pipeline) for the conversion workflow and [credits](#credits-and-acknowledgements) for Kagasaki's separate BMW M4 to Cypher conversion example.

## Installation

**[Download the Valoria v1.0.0 Windows installer (ZIP)](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/download/v1.0.0/Valoria-Real-Vehicles-v1.0.0.zip)** · [Release notes and SHA-256](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/tag/v1.0.0)

### Before you start

| Requirement | Details |
| --- | --- |
| Base archives | GTA VI Xbox Series build **1.0.2.1** with `levels.rpf` and `packs.rpf`. The repository includes no game files. |
| Runtime | [Vodka](https://github.com/skuza-oss/vodka) on PC. The original pack was built with 0.8.1. The installer accommodates 0.8.x and 0.9.0+ installation layouts. |
| Overlay | [OpenSix Lite](https://github.com/OpenSix) mounts the vehicle overlay. The installer retrieves the loader with the pack files. |
| Optional menu | [Kerosene](https://github.com/ACDevkit/Kerosene) lets you spawn vehicles by name. Install it first if you want the installer to add the vehicle list. |
| Windows tools | Use Windows PowerShell 5.1 and the Windows system copy of `curl.exe`. Choose local folders without junctions or symbolic links. |
| Disk space | The installed pack uses about **3.7 GB**. Downloads and extraction need additional temporary space. Allow **9 GB or more** if the extracted repository and game share a drive, plus room for backups. |

> [!WARNING]
> Close GTA VI and Vodka before changing the pack. Back up your mods first. The new installer stops if it finds an existing overlay or a different `levels.rpf` size. If the original 157-vehicle pack is already installed, you can use the new toggle and uninstall tools directly. Avoid older uninstallers that remove entire mods folders.

### Install in three steps

1. Extract the complete installer ZIP to a writable folder outside the game and Vodka directories. Keep the `scripts` folder beside the batch files.
2. Run `install.bat`. It opens the [Valoria Discord invitation](https://discord.gg/JAhaAT8bnj) in your browser. Joining is optional. In the console, enter the game folder containing both base archives and the Vodka folder containing `vodka.exe`. Confirm with `Y`.
3. Wait for verification to finish before launching GTA VI through Vodka. If you use Kerosene, try a spawn ID such as `tempesta` from the [vehicle list](VEHICLES.md).

The installer downloads about 3.71 GB directly from [Politohh’s v1.0.0-wip release](https://github.com/Politohh/gta6-real-vehicles-pack/releases/tag/v1.0.0-wip). If interrupted, rerun it from the same folder to resume. After a checksum failure, move the indicated cache file aside before retrying. The installer ZIP contains no vehicle assets, game archives or loaders.

<details>
<summary><strong>What the installer changes</strong></summary>

- Downloads the two archive parts and `pack-extras.zip`. Checks them against the [pinned checksums](scripts/payload.sha256) from Politohh.
- Verifies SHA-256 checksums before and after assembling `levels.o6tail`.
- Moves the existing `xinput1_4.dll` and optional Kerosene `vehicles_captured.txt` to adjacent `.valoria-backup` files. Keep those backups and the game folder’s `.valoria-157.json` record until uninstall. The record contains your local Vodka path and backup hashes. Do not share it.
- Installs the overlay and audio files in the game’s `mods` folder. Synchronizes the overlay metadata timestamps with the local base archives.
- Places the OpenSix Lite loader beside `vodka.exe` and copies the spawn list if the Kerosene folder exists.

See [the shared installer code](scripts/valoria.ps1) for the exact operations.

</details>

<details>
<summary><strong>Manual installation reference</strong></summary>

The [original release](https://github.com/Politohh/gta6-real-vehicles-pack/releases/tag/v1.0.0-wip) provides `levels.o6tail.part1`, `levels.o6tail.part2`, `pack-extras.zip` and `SHA256SUMS.txt`. Verify the downloaded files against the checksum list. In **Command Prompt**, combine the two parts in order.

```cmd
copy /b levels.o6tail.part1 + levels.o6tail.part2 levels.o6tail
```

Verify the assembled file as well. Assembly alone does not install the overlay. The overlay and loader components must go in their respective game and Vodka directories. The `.o6meta` files must match the local archives. Review [the installation script](scripts/valoria.ps1) for file placement, backup and timestamp handling before attempting a manual installation.

</details>

### Graphics and loader settings

If Vodka reports that VRAM is full, keep **Vehicle HD Count** unchanged while testing a lower texture setting. Compare real frame times over the same route before raising vehicle detail. The earlier recommendation of 8–16 was for systems with spare graphics memory.

When updating Kerosene, preserve the OpenSix Lite `xinput1_4.dll` and check compatibility with your loader configuration, including ViceHook and Kerosene.

## Disable or uninstall

Close the game and Vodka first. Keep your separate backups of unrelated mods.

| Action | Run | Effect |
| --- | --- | --- |
| Disable or re-enable | [toggle.bat](toggle.bat) | Moves six verified overlay files between `mods` and `mods.real-vehicles-off` and switches the managed Kerosene list. Run again to reverse the switch. |
| Uninstall | [uninstall.bat](uninstall.bat) | Removes verified pack files and restores the original loader and menu list when backed up. Leaves unrelated mods in place. |

Select the same folders used during installation. Verification of the 3.58 GB overlay can take a moment. When managing a legacy installation without a Valoria record, check the suggested timestamped backup before confirming any restore. A modified loader or list may require manual review. See [the shared operations](scripts/valoria.ps1) and [offline installer tests](tests/installer.ps1).

## Vehicle catalog

| Category | Vehicles |
| --- | ---: |
| Original sedans — BMW M5 E60 and Mercedes-AMG S63 | 2 |
| Super | 6 |
| Sports | 11 |
| Sports classics | 14 |
| Muscle | 15 |
| Coupes and sedans | 44 |
| SUVs and pickups | 42 |
| Off-road | 10 |
| Motorcycles | 13 |
| **Total** | **157** |

**[Browse every replacement, spawn ID and original source →](VEHICLES.md)**

## Gallery

The names in parentheses identify the original GTA VI vehicles.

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

## Valoria Pipeline

Valoria Pipeline is a separate **Python 3.12** project for evaluating future vehicle replacements. Its first milestone focuses on finding candidate models on Sketchfab, documenting their origins and checking what can be inspected locally.

> [!NOTE]
> The foundation is under local development. This repository ZIP currently contains the existing pack installer. The Python CLI and its developer guides have not yet been published here.

### Implemented in the development build

| Stage | What it does |
| --- | --- |
| Catalog | Reads the 157 documented vehicles into SQLite and allows multiple candidates per vehicle. Existing replacement names and creator credits stay separate from new proposals. |
| Search | Searches the official [Sketchfab Data API](https://sketchfab.com/developers/data-api/v3) by name and alias, follows result pages and caches search metadata. |
| License review | Records the creator, original URL, license, attribution requirements and download status. Unknown licenses are blocked. A source can be flagged for manual review even if its license label appears eligible. |
| Download | Requires an explicit request, a passing policy check and an authenticated grant from the [Sketchfab Download API](https://sketchfab.com/developers/download-api). |
| Inspection | Checks the local archive fingerprint, extracts it temporarily, inspects glTF declarations and writes a JSON report. |

The development build has passed **28 offline tests**. Public search and model metadata were also checked against Sketchfab. Authenticated downloads were tested with simulated API responses. License decisions are preliminary safeguards and require review before redistribution.

### Next milestone

A local Blender panel tool adapts Kagasaki’s deformation-cell approach to separated moving parts. It checks UVs, rebinds specified panels, validates declared budgets and can downsize selected textures in a new Blender file. Validation used synthetic scenes only.

A future full-vehicle inspection worker will measure dimensions and triangle counts, inspect materials and textures, and identify possible wheel assemblies. The first validation targets are a synthetic test model and an explicitly authorized vehicle.

Optimization and GTA VI export remain future work. A glTF archive cannot be installed directly into GTA VI. Export requires a verified toolchain, a documented target build and successful integration tests. The pipeline does not run the legacy installer or write to the game directory.

## Compatibility and known issues

The pack remains a work in progress. The updated installer has been tested with synthetic files under Windows PowerShell 5.1. In-game verification is still pending. OpenSix Lite may refuse to mount an overlay when the base archives or their metadata differ from the expected build. Other game builds and newer tool combinations require separate testing.

Players have reported doors stretching when opened, the BMW M4 G83 roof disappearing on entry (APOC, `zion2`), glass staying intact after impacts, and distorted dashboard textures. Other open issues include collision, handling and uneven detail across LODs.

For a useful bug report, include the **spawn ID**, the build and overlay version, and a short before-and-after clip. For roof issues, show the parked vehicle, entry, a full open/close cycle and exit. For texture issues, include the camera view, texture setting and VRAM usage.

## Community

<p align="center">
  <a href="https://x.com/TomRico5">
    <img src="https://img.shields.io/badge/X-TomRico5-black?style=for-the-badge&logo=x" alt="Follow Valoria on X">
  </a>
  <a href="https://discord.gg/JAhaAT8bnj">
    <img src="https://img.shields.io/badge/Discord-Join%20our%20community-5865F2?style=for-the-badge&logo=discord&logoColor=white" alt="Join our Discord">
  </a>
  <a href="https://www.youtube.com/@valoria_fr">
    <img src="https://img.shields.io/badge/YouTube-Valoria-red?style=for-the-badge&logo=youtube&logoColor=white" alt="Subscribe to Valoria on YouTube">
  </a>
</p>

<p align="center">
  <a href="https://x.com/TomRico5">X (Twitter)</a> •
  <a href="https://discord.gg/JAhaAT8bnj">Discord</a> •
  <a href="https://www.youtube.com/@valoria_fr">YouTube</a>
</p>

### Report an issue or contribute

[Open an issue](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/issues) with the vehicle name and spawn ID, game build, pack version, Vodka version and steps to reproduce the problem. Include screenshots or relevant log excerpts when possible. Remove personal paths and credentials before posting.

Pull requests are welcome for documented fixes, compatibility findings and catalog corrections. Preserve existing credits and provide source and permission information for any proposed asset. Do not upload original game files or third-party assets without permission.

## Credits and acknowledgements

- **Politohh** created and developed the [original GTA VI Real Vehicles Pack](https://github.com/Politohh/gta6-real-vehicles-pack). The current 157-vehicle pack builds on that work.
- **Kagasaki** shared the BMW M4 → Cypher conversion example and advice on moving parts, deformation cells, LODs, normals and lights. [GTA6-Mods.fr](https://gta6-mods.fr/en/profile/Kit2222/) · [Instagram](https://www.instagram.com/kawxz?) · Discord `kagasakikoi`. His example and our adaptations of his scripts are licensed under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/). The example excludes models and game files.
- **Valoria** maintains this community continuation and develops the separate pipeline.
- **Vehicle creators** supplied the original GTA V community models, including releases on GTA5-Mods.com and GTAinside.com. See [VEHICLES.md](VEHICLES.md) for individual source references and credits.
- **Tools and dependencies** include [OpenSix](https://github.com/OpenSix), [Vodka](https://github.com/skuza-oss/vodka), [Kerosene](https://github.com/ACDevkit/Kerosene) and [ViceHook](https://github.com/0x000NULL/vicehook).

All third-party models, assets and resources remain subject to their creators’ rights and usage conditions. Original authors can contact the maintainers through the [community channels](#community) with attribution or usage concerns.

## Disclaimer

This independent community project is unaffiliated with Rockstar Games and Take-Two Interactive. Grand Theft Auto VI and all related trademarks and intellectual property belong to their respective owners. Users are responsible for complying with applicable game policies and terms.
