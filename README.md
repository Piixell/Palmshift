# Palmshift 0.1.1

[![Windows build](https://github.com/Piixell/Palmshift/actions/workflows/windows.yml/badge.svg?branch=main)](https://github.com/Piixell/Palmshift/actions/workflows/windows.yml)
[![Version](https://img.shields.io/badge/version-0.1.1-087E75)](https://github.com/Piixell/Palmshift/releases/tag/v0.1.1)

Browse 155 cars, compare performance and manage a two-car garage on the iFruit phone in GTA VI story mode. Palmshift 0.1.1 draws the marketplace directly on the phone in the character's hand using the game's own graphics functions.

**[Download the Windows x64 package](https://github.com/Piixell/Palmshift/releases/download/v0.1.1/Palmshift-0.1.1-win64.zip)** · [Release notes](docs/releases/0.1.1.md) · [Upgrade guide](docs/upgrade.md)

## What changed since 0.1.0

- **One Luau app.** The previous Windows companion, Palmshift ASI and custom LARP renderer have been replaced by a VISE script. The installer leaves game and host executables untouched.
- **Photos on the phone.** The build packs 155 vehicle images into seven texture sheets. Each card samples its own region. A simple vehicle illustration covers a missing sheet.
- **Compare cars.** Sort by speed, acceleration, handling or braking as well as name and price. Filter by category, make, favorites or available bank balance.
- **See what you paid.** The receipt shows the amount, garage location and remaining balance. Request delivery from the receipt or return to the catalog.
- **Keep your garage.** Palmshift reads compatible legacy records by inventory ID, preserves paid amounts and assigns zero resale credit to imported demo cars. A pending payment blocks further transactions for that garage.

## Install

Use Windows x64, GTA VI Xbox Series build 1.0.2.1 in story mode, a compatible LARP host (development testing used DILIH 1.4.1) and VISE 0.5.0 with Luau, UI Kit, vehicle helpers and world navigation. The host, VISE and game files are separate downloads.

1. Close the game and launcher. Back up your story save and the matching `bin/scripts/.data` folder together. If upgrading, [retire the previous app first](docs/upgrade.md).
2. Extract **Palmshift-0.1.1-win64.zip**. Run `Install.cmd` for the default Desktop/Larp location. For another location, run `Install.cmd -Bin "D:\Larp\bin"`.
3. Start story mode, choose the intended character and select **Palmshift RT** on iFruit. Check that the balance matches BuckMe before buying anything.

**Confirmed purchases spend in-game bank funds.** Use a separate test save for the first purchase and resale. Check [bank verification and recovery](docs/bank.md) before restoring an older save.

## Controls

| Action | Controller | Keyboard |
|---|---|---|
| Browse cars and pages | D-pad | Arrow keys |
| Open or confirm | A | Enter |
| Go back | B | Esc or Backspace |
| Open garage from catalog | X | X |
| Toggle favorite in details | X | X |
| Open filters from the first row | Up, then A | Up, then Enter |

Use the last filter row to choose English, Italian, Spanish, French, German or the Windows language detected at installation. In search, type directly or use the D-pad and X to add a character. Stand on foot on level ground with six clear meters ahead before requesting delivery.

## How it works

The script registers the icon with VISE, identifies the handset, and draws three frames into a 690 × 1206 render target before assigning it to the phone. The game places the image on the moving model. Palmshift restores the HUD target after drawing and requests the original phone display on close. It uses no screen-space overlay fallback. See [rendering and diagnostics](docs/renderer.md).

## Build from source

Use the [tagged source](https://github.com/Piixell/Palmshift/tree/v0.1.1) on Windows with Python 3.11+, Windows PowerShell and the .NET Framework 4.x compiler. Run `python package.py` from the repository root. The first run downloads checksum-pinned Luau tools and VISE test inputs. No installed copy of the game is read.

The build assembles the Luau modules and [translations](docs/localization.md), generates the icon and texture sheets, compiles the script for validation, runs simulated gameplay tests and checks the ZIP. GitHub Actions repeats the build from the release tag. The Windows ZIP includes readable Luau and source modules. The tagged repository also contains the original photo inputs.

## Credits and licensing

Based on vise-trailer by bagelshootingvertigo (https://github.com/bagelshootingvertigo/vise-trailer)

The combined application is distributed under [GPL-3.0-or-later](LICENSE) with the attribution terms in [NOTICE](NOTICE). Original MIT-licensed components retain their [MIT notice](LICENSE-MIT). See [credits and image sources](NOTICE.md).
