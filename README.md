<h1 align="center">Valoria Real Vehicles for GTA VI</h1>

<p align="center"><strong>Rebuilt from scratch: fewer cars, each one made to behave like a real GTA VI vehicle</strong></p>

<p align="center"><a href="https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/latest"><strong>Download the latest version</strong></a></p>

## What is new in version 2

- **A new start.** Version 2 replaces the previous 157-vehicle pack. Each car is rebuilt on a stock GTA VI vehicle and keeps its skeleton, so doors, bonnet, boot, lights, paint and most tuning parts are the game's own systems.
- **One simple installer** for LARP More Better, VODKA and SHADDER.
- **No game file is modified.** The cars are read from a separate folder while the game runs.
- **No game file is shared.** The download holds only the new data. The installer reads your own copy of the game to finish each car.

## Cars

| Car | Replaces | Spawn ID | 3D model | Status |
| --- | --- | --- | --- | --- |
| BMW M4 Competition | Übermacht Cypher | `cypher` | [Ricy](https://sketchfab.com/ngon_3d) | Tested in game on LARP 0.8.1 |

More cars will follow, one at a time, once their models are cleared for sharing.

## Install

1. Extract the whole ZIP anywhere, except inside the game folder.
2. Close the game and your launcher.
3. Double-click `install.bat` and pick your launcher in the list. It also opens the [Valoria Discord invitation](https://discord.gg/JAhaAT8bnj) in your browser. Joining is optional.

The installer looks for your game by itself and asks for the folder if it cannot find it. Then start the game as usual. To remove everything, run `uninstall.bat`.

**You need** GTA VI build **1.0.2.1** with an unmodified `levels.rpf`, and one of these launchers:

| Launcher | Status |
| --- | --- |
| LARP 0.8.1 | Car tested in game in a separate test copy |
| VODKA | Same engine family, not tested in game yet |
| SHADDER 11.5 | Same engine family, not tested in game yet |
| Others based on VODKA | Detected by the installer, untested. Choose `F` to pick the folder |

### Coming from the 157-vehicle pack?

Remove it first with the `uninstall.bat` you installed it with. Both packs change the same cars.

The old pack is no longer developed. It stays available in [release v1.0.0](https://github.com/Biscuitfr/gta6-real-vehicles-pack-valoria/releases/tag/v1.0.0), and its vehicle list and credits are in [VEHICLES.md](VEHICLES.md).

## What the installer does

It reads the blocks of the replaced car in your `levels.rpf`, checks them, and builds the new car on your PC. It adds one folder per car in `cars` and one file, `VODKA-CarPacks.dll`, in `mods`, both beside the launcher's engine. It stops without changing anything if your game is another build, or if another mod in `cars` already replaces the same car. Uninstall removes only the files it added and leaves edited files in place.

To switch off one car, put `_` in front of its folder name.

## Known limits

- Some panels stay rigid in crashes, because the new body is larger than the original car's damage zones.
- Wheels, brakes, engine and wipers are the game's own.
- BMW M4: the off-road bumpers and one tuning spoiler are empty. One exhaust and one roof scoop keep their original position and may look misplaced.
- Other game builds are not supported.

## Adding a car

A car is accepted only when its model is an original work whose licence allows sharing it here, or when its author has given permission. Models taken from other games are refused, even when a download page shows a free licence. Original game files are never shared.

## Credits

- **Ricy** ([@ngon_3d](https://sketchfab.com/ngon_3d)): [2021 BMW M4 Competition](https://sketchfab.com/3d-models/2021-bmw-m4-competition-d3f07b471d9f4a2c9a2acf79d88a3645), [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Adapted for the game by Valoria.
- **Kagasaki**: conversion method, scripts and advice. [GTA6-Mods.fr](https://gta6-mods.fr/en/profile/Kit2222/)
- **VODKA-CarPacks**: loader, GPL-3.0-or-later, based on the car pack format of [VIda LARP](https://github.com/Zelbrad/VIda-R34) by Zelbrad. Source and licence are in `loader`.
- **Politohh**: creator of the [original 157-vehicle pack](https://github.com/Politohh/gta6-real-vehicles-pack).
- **Valoria**: car conversions, installer and maintenance.

The cars, `scripts` and `tests` are shared under [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/): free use with credits, no sale and no paywall.

[Discord](https://discord.gg/JAhaAT8bnj) · [X](https://x.com/TomRico5) · [YouTube](https://www.youtube.com/@valoria_fr)

This independent, non-commercial project is unaffiliated with Rockstar Games, Take-Two Interactive or any car maker.
