# Palmshift

[![Windows build](https://github.com/Piixell/Palmshift/actions/workflows/windows.yml/badge.svg?branch=main)](https://github.com/Piixell/Palmshift/actions/workflows/windows.yml)
![Version](https://img.shields.io/badge/version-0.1.0-2563eb)
![Platform](https://img.shields.io/badge/platform-Windows_x64-0078D4)
![VISE](https://img.shields.io/badge/VISE-0.5.0-087E75)
[![License](https://img.shields.io/badge/license-MIT-15803d)](LICENSE)

**A car marketplace in the palm of your hand.** Browse 155 vehicles, save favorites and manage a two-car garage from the in-game iFruit screen.

DILIH 1.4 · English · Italiano · Español · Français · Deutsch

<p align="center">
  <img src="docs/screenshots/catalog.png" width="32%" alt="Palmshift catalog with six vehicle photos and the Bravado Banshee selected">
  <img src="docs/screenshots/italirsx.png" width="32%" alt="Grotti Itali RSX with price, performance and purchase options">
  <img src="docs/screenshots/garage.png" width="32%" alt="Two-car garage with a Bravado Banshee and one free space">
</p>

The Italian offline preview shows the catalog, the Grotti Itali RSX and the garage with [local vehicle photos](#local-photos). The balance is simulated. All 155 vehicle images are included in the source ZIP and Windows package.

> **Compatibility**
> In-game use requires the Palmshift native-home renderer for DILIH 1.4. Stock VISE alone cannot draw this interface. The offline preview runs without a game installation. See [renderer setup](docs/renderer.md) before installing.

## Downloads and versioning

Download [Palmshift 0.1.0 for Windows x64](https://github.com/Piixell/Palmshift/releases/download/v0.1.0/Palmshift-0.1.0-win64.zip) or see the [release notes and source code](https://github.com/Piixell/Palmshift/releases/tag/v0.1.0).

0.1.0 starts the public release series. Routine updates will use 0.1.1, 0.1.2 and subsequent patch numbers. The next planned milestone is 0.2.0. Version 1.0.0 is reserved for the first final build. Older 1.x labels refer to development builds predating this series.

## Languages and tools

| Technology | Role | Location |
| --- | --- | --- |
| C# / .NET Framework 4.8 | iFruit interface, catalog, photos and input | `src/app/` |
| C++17 | Native ASI plugin that connects VISE to the UI helper | `src/plugin/` |
| C | VISE ABI declarations used by the C++ plugin | `src/plugin/vise.h` |
| Luau | Purchases, bank transactions, garage and delivery | `src/scripts/palmshift.luau` |
| Python | Packaging, integration tests and renderer preparation | `package.py`, `tests/`, `tools/` |
| Lua 5.3 | Offline gameplay tests | `tests/test.lua` |
| Windows Batch | Build and test automation | `build.cmd` |
| JSON | Five translation packs | `locales/` |
| GitHub Actions | Windows builds and downloadable ZIPs | `.github/workflows/windows.yml` |

## Build from source

Use Windows x64, Visual Studio 2022 Build Tools with **Desktop development with C++** (MSVC x64 and Windows SDK), and .NET Framework 4.8. For packaging, also install Python 3.10 or later. The build and offline tests run without the game.

1. Download **Code → Download ZIP** and extract it, or clone the repository with a Git client that supports SHA-256 repositories.
2. Open PowerShell in the folder containing `build.cmd` and run the following command.

   ```powershell
   .\build.cmd
   ```

3. Look for `PASS catalog, filters, favorites and garage`. The runtime files are in `build/bin/`.
4. To rebuild, run tests and produce `dist/Palmshift-0.1.0-win64.zip` in one step, run `python package.py`. The script prints the ZIP's SHA-256 checksum.

## Try it offline

Open **build/bin/plugins/Palmshift/Palmshift.exe** directly for a simulated garage. Use arrow keys, Enter, Esc and X. Preview purchases do not change game data.

## Why does this build have an executable?

The phone renderer starts Palmshift.exe as a child process. It passes input over stdin and receives RGBA frames over stdout. The ASI plugin selects the executable. Luau owns the garage and delivery logic. VISE 0.5.0 can register a home tile from Luau, but its phone_app canvas targets a calibrated overlay. This build uses the host renderer to keep the catalog on the phone surface.

## Install on a compatible host

1. Close the game and launcher. Back up your existing mod files and bin/scripts/.data if upgrading. Read [the migration guide](docs/upgrade.md) first.
2. Check that VISE 0.5.0, vise-luau, vehicle_helpers and world_nav are installed. Merge all files and folders from build/bin into the matching folders in the host's bin directory. The binary release already has bin at its root.
3. Start Ignition and open the phone. Select the native Palmshift car icon. If the app is missing, see [startup order](docs/renderer.md#startup-order).

Use the D-pad to browse 11 categories. Press Up from the top row and A to filter by brand, budget or favorites and to search by name or ID. Press A to open a vehicle, X from the grid for the garage and B to go back. Request delivery while on foot.

## Language

Open Filters from the top of the grid. Press Up once to wrap to the last row, then Left or Right to switch languages. System uses the Windows UI language. New JSON packs and the search keyboard are described in [Localization](docs/localization.md).

## BuckMe payments

Live gameplay uses only the active player's Bank bucket through VISE 0.5.0. The $75,000 preview wallet exists only in offline mode. Prices are in game dollars. Confirm a purchase to debit the bank. Sell a vehicle to recover its original bank payment. Delivery is free. Cars imported from an older simulated wallet can be delivered or removed for $0.

Check the amount against BuckMe on a backup save before confirming a purchase. The mapping and persistence still need testing on a live host. See [bank verification and recovery](docs/bank.md).

## Upgrades and removal

If upgrading, follow [the migration guide](docs/upgrade.md) before first launch. To uninstall, remove bin/plugins/palmshift.asi, bin/plugins/Palmshift/, bin/scripts/palmshift/icon.png and bin/scripts/palmshift.luau and restore any previous versions. Keep your .data folder.

### Duplicate home icons on older installations

If the launcher can select both larp.exe and larp-v3.exe, check that **both** use the native-home renderer. A legacy renderer can paint the old MOTORI label over Settings. The [Windows repair tool](https://github.com/Piixell/Palmshift/tree/main/tools/home-fix) only supports the exact legacy and replacement file hashes from the original test installation under Desktop/Larp. It backs up the standard executable and refuses unknown builds. For other installations, build matching renderers using the [renderer guide](docs/renderer.md).

## Local photos

The build copies [155 photos](assets/photos/) to **build/bin/palmshift/photos/**. Packaging checks every vehicle ID and SHA-256 checksum against [photos.csv](photos.csv), which also lists the original URLs. Keep the entire bin folder together.

To customize a vehicle after installation, replace its file in **bin/palmshift/photos/**. Keep just one JPEG or PNG per vehicle ID, for example banshee.jpg. Back up custom photos before upgrading or rebuilding. Restart the app after changes. Missing or unreadable files fall back to illustrations. No image downloads or accounts are required.

## Development

- src/plugin registers the helper path with VISE and restores the previous environment on shutdown.
- src/app draws a 512 × 1024 RGBA surface and handles input. The image cache holds up to 16 decoded photos.
- src/scripts handles purchases, sales, storage and delivery. Keep its prices in sync with Catalog.cs.
- tests includes a mock ABI host and a simulated game. Run **python tests/integration.py PATH_TO_LUA53_DLL** with 64-bit Python 3.11+ and a 64-bit Lua 5.3 shared library for the optional pipe and garage suite.

This is an unofficial fan project. Review [third-party notices](NOTICE.md) before redistribution. The release candidate has been tested offline. Live gameplay on this exact build still needs verification.
