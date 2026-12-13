# Palmshift

**A car marketplace in the palm of your hand.** Browse 155 vehicles, save favorites and manage a two-car garage from the in-game iFruit screen.

Windows x64 Â· VISE 0.5.0 Â· DILIH 1.4 Â· English · Italiano · Español · Français · Deutsch Â· 1.4.0-rc.1

<p>
  <img src="docs/catalog.png" width="30%" alt="Six vehicles in the Palmshift catalog">
  <img src="docs/filters.png" width="30%" alt="Brand, budget and favorite filters">
  <img src="docs/details.png" width="30%" alt="Vehicle details and purchase controls">
</p>

These screenshots come from the offline preview. The public build draws vehicle illustrations. You can supply local photos.

> **Compatibility**
> In-game use requires the Palmshift 1.4 native-home renderer for DILIH. Stock VISE alone cannot draw this interface. The offline preview runs without a game installation. See [renderer setup](docs/renderer.md) before installing.

## Try it offline

On Windows with Visual Studio 2022 C++ Build Tools, the Windows SDK and .NET Framework 4.8, run **build.cmd** from the project root. It builds the plugin and runs the native and UI tests. Open **build/bin/plugins/Palmshift/Palmshift.exe** directly for a simulated garage. Use arrow keys, Enter, Esc and X. Preview purchases do not change game data.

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

If the launcher can select both larp.exe and larp-v3.exe, check that **both** use the native-home renderer. A legacy renderer can paint the old MOTORI label over Settings. The [Windows repair tool](tools/home-fix/) only supports the exact legacy and replacement file hashes from the original test installation under Desktop/Larp. It backs up the standard executable and refuses unknown builds. For other installations, build matching renderers using the [renderer guide](docs/renderer.md).

## Local photos

Place your own JPEG or PNG files in **bin/palmshift/photos/**, named by vehicle ID, for example banshee.jpg. Restart the app after changes. Missing or unreadable files fall back to illustrations. No image downloads or accounts are required.

## Development

- src/plugin registers the helper path with VISE and restores the previous environment on shutdown.
- src/app draws a 512 Ã— 1024 RGBA surface and handles input. The image cache holds up to 16 decoded photos.
- src/scripts handles purchases, sales, storage and delivery. Keep its prices in sync with Catalog.cs.
- tests includes a mock ABI host and a simulated game. Run **python tests/integration.py PATH_TO_LUA53_DLL** with 64-bit Python 3.11+ and a 64-bit Lua 5.3 shared library for the optional pipe and garage suite.
- Run **python package.py** with Python 3.10+ to rebuild, test and package the runtime files, language packs and icon with notices and instructions in dist.

This is an unofficial fan project. Review [third-party notices](NOTICE.md) before redistribution. The release candidate has been tested offline. Live gameplay on this exact build still needs verification.
