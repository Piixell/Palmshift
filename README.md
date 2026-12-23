# Palmshift 2.0

[Download for Windows](https://github.com/Piixell/Palmshift/releases/download/v2.0.0/Palmshift-2.0.0-win64.zip) · [Release notes and SHA-256](https://github.com/Piixell/Palmshift/releases/tag/v2.0.0)

Palmshift 2.0 brings the original vehicle garage to your iFruit phone in GTA VI story mode. Browse 155 cars and 9 motorcycles, check which vehicles are active and find the exact car you want to sell, even when you own two of the same model.

**Back up your story saves and `bin/scripts/.data` before using the original garage.** Purchases and sales affect your inventory and BuckMe balance. Autosaves can make changes permanent.

## What's new since 0.1.1

- **Original garage** — Choose Buy and Register to use an available garage space. Once registered, request delivery in Scooter Bros. The two local Palmshift slots remain available separately.
- **Resale** — Open a parked vehicle and select Resell to review the credit before confirming. Empty the trunk first. Eligible vehicles in the original garage sell for 100% of the current catalog price.
- **Adjustable prices** — Open Filters and select Prices. Left and Right adjust prices from 10% to 500% in 10-point steps. Choose 100% to restore default pricing. Local slots keep the amount paid.
- **ViceGarage support** — With [ViceGarage](https://github.com/vicegarage/vicegarage) loaded and Pegassi Tower owned, Palmshift recognizes all 118 bays, displays bay numbers and rechecks availability before purchase.
- **Controller support** — PlayStation button aliases and a fallback to the game's phone controls help when VISE misses controller input.

## Install or upgrade

Download `Palmshift-2.0.0-win64.zip` from the release assets. Close GTA and the launcher, extract the ZIP and run `Install.cmd`. The Windows package targets DILIH 1.4.1 with VISE 0.5.2 and game profile 1.0.2.1. ViceGarage is optional.

Install the Luau script and `PalmshiftInventory.asi` together. The installer recognizes both public 2.0 beta plugins. `Restore.cmd` rolls back the mod files. It cannot undo in-game transactions.

## Known limitations

Original garage purchases and sales remain experimental. The automated purchase process creates a temporary vehicle to capture its configuration. If identification fails, that vehicle may remain in the world. In-game verification is still needed for the full purchase, delivery and reload sequence, resale credits, ViceGarage persistence and a physical DualSense on Linux/Proton.

If the balance or garage looks wrong, stop before retrying. Press F10 and include relevant PalmshiftRT lines from `vise.log` in your [issue report](https://github.com/Piixell/Palmshift/issues). Keep personal save files private.

## Controls

| Action | Controller | Keyboard |
|---|---|---|
| Browse cars and pages | D-pad | Arrow keys |
| Open or confirm | A | Enter |
| Go back | B | Esc or Backspace |
| Open garage from catalog | X | X |
| Toggle favorite in details | X | X |
| Open filters from the first row | Up, then A | Up, then Enter |

Use the Language row in Filters to choose English, Italian, Spanish, French, German or the Windows language detected at installation. In search, type directly or use the D-pad and X to add a character. For legacy local delivery, stand on foot on level ground with six clear meters ahead before requesting delivery.

## How it works

The script registers the icon with VISE, identifies the handset, and draws three frames into a 690 x 1206 render target before assigning it to the phone. The game places the image on the moving model. Palmshift restores the HUD target after drawing and requests the original phone display on close. It uses no screen-space overlay fallback. See [rendering and diagnostics](docs/renderer.md).

## Build from source

Use the full workspace checkout on Windows with Python 3.11+, Windows PowerShell, the .NET Framework 4.x compiler and MSVC x64 (Visual Studio Build Tools). Run `python package.py` from the repository root. The first run downloads checksum-pinned Luau tools and VISE test inputs. Set VISE_BIN to test against your own native profile and UI kit.

The build assembles the Luau modules and [translations](docs/localization.md), generates the icon and texture sheets, compiles the script for validation, runs simulated gameplay tests and checks the ZIP. The Windows ZIP includes readable Luau and source modules. The workspace also contains the original photo inputs.

## Credits and licensing

Based on vise-trailer by bagelshootingvertigo (https://github.com/bagelshootingvertigo/vise-trailer)

The combined application is distributed under [GPL-3.0-or-later](LICENSE) with the attribution terms in [NOTICE](NOTICE). Original MIT-licensed components retain their [MIT notice](LICENSE-MIT). See [credits and image sources](NOTICE.md).
