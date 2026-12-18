# Palmshift 2.0 Beta

[Download the beta](https://github.com/Piixell/Palmshift/releases/tag/v2.0.0-beta.1) | [Stable v0.1.1](https://github.com/Piixell/Palmshift/releases/tag/v0.1.1)

This experimental Windows build for GTA VI story mode adds the original vehicle garage to Palmshift on the iFruit phone. It targets DILIH 1.4.1 with VISE 0.5.2 and game profile 1.0.2.1.

**Back up your saves before testing.** Purchases and sales affect your in-game inventory and BuckMe balance. Autosaves can make changes permanent. Restoring the previous mod version does not undo a transaction.

## Changes since v0.1.1

- Browse 155 cars and 9 motorcycles with photos.
- View active and parked vehicles in the original garage. Each entry has its own ID, including duplicate models.
- Choose Buy and Register to request an available standard garage space. Once registered, request delivery in Scooter Bros.
- Open an eligible parked vehicle and select Resell to review the credit before confirming. The credit is 100% of the current catalog price. Empty the trunk first.
- Press F10 to log garage and vehicle details for troubleshooting.

The original garage uses a Luau script and the PalmshiftInventory.asi VISE plugin. The legacy two-slot Palmshift garage remains available separately.

## Installation

Download `Palmshift-2.0.0-beta.1-win64.zip` from the release assets. Close GTA and the launcher, extract the archive and run `Install.cmd`. The default target is Desktop/Larp/bin. Use `Restore.cmd` to roll back the mod.

## Test status

Scooter Bros successfully delivered a Double-T after a manual save repair in dev.8. The automated purchase process introduced in dev.9 still needs an end-to-end in-game test, including delivery and a reload. It creates a temporary vehicle to capture its configuration. If identification fails, that vehicle may remain in the world.

This beta fixes a filter that blocked a parked Banshee and adds a visible Resell button or a reason for ineligibility. The Banshee preview and cancellation, simulated sale and credit, installation and rollback passed offline tests. In-game sale and credit still need confirmation.

## Feedback

Please include your build, model, garage, and relevant PalmshiftRT lines from vise.log before and after the operation. If the balance or inventory looks wrong, stop and check both before trying again. Do not upload personal save files.

## Controls

| Action | Controller | Keyboard |
|---|---|---|
| Browse cars and pages | D-pad | Arrow keys |
| Open or confirm | A | Enter |
| Go back | B | Esc or Backspace |
| Open garage from catalog | X | X |
| Toggle favorite in details | X | X |
| Open filters from the first row | Up, then A | Up, then Enter |

Use the last filter row to choose English, Italian, Spanish, French, German or the Windows language detected at installation. In search, type directly or use the D-pad and X to add a character. For legacy local delivery, stand on foot on level ground with six clear meters ahead before requesting delivery.

## How it works

The script registers the icon with VISE, identifies the handset, and draws three frames into a 690 Ã— 1206 render target before assigning it to the phone. The game places the image on the moving model. Palmshift restores the HUD target after drawing and requests the original phone display on close. It uses no screen-space overlay fallback. See [rendering and diagnostics](docs/renderer.md).

## Build from source

Use the full workspace checkout on Windows with Python 3.11+, Windows PowerShell, the .NET Framework 4.x compiler and MSVC x64 (Visual Studio Build Tools). Run `python package.py` from the repository root. The first run downloads checksum-pinned Luau tools and VISE test inputs. Set VISE_BIN to test against your own native profile and UI kit.

The build assembles the Luau modules and [translations](docs/localization.md), generates the icon and texture sheets, compiles the script for validation, runs simulated gameplay tests and checks the ZIP. The Windows ZIP includes readable Luau and source modules. The workspace also contains the original photo inputs.

## Credits and licensing

Based on vise-trailer by bagelshootingvertigo (https://github.com/bagelshootingvertigo/vise-trailer)

The combined application is distributed under [GPL-3.0-or-later](LICENSE) with the attribution terms in [NOTICE](NOTICE). Original MIT-licensed components retain their [MIT notice](LICENSE-MIT). See [credits and image sources](NOTICE.md).
