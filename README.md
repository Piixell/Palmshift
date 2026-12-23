# Palmshift 2.0 Beta 2

[Download the beta](https://github.com/Piixell/Palmshift/releases/tag/v2.0.0-beta.2) | [Stable v0.1.1](https://github.com/Piixell/Palmshift/releases/tag/v0.1.1)

This experimental Windows build for GTA VI story mode adds the original vehicle garage to Palmshift on the iFruit phone. It targets DILIH 1.4.1 with VISE 0.5.2 and game profile 1.0.2.1.

**Back up your saves before testing.** Purchases and sales affect your in-game inventory and BuckMe balance. Autosaves can make changes permanent. Restoring the previous mod version does not undo a transaction.

## Changes in Beta 2

- **[Pegassi Tower #5](https://github.com/Piixell/Palmshift/issues/5)**. With [ViceGarage](https://github.com/vicegarage/vicegarage) loaded and the tower owned, Palmshift recognizes all 118 bays in the original garage. It chooses the first available bay, checks it again before charging and shows the bay number in the list and both confirmation screens. Resale identifies the selected vehicle even when models match. Standard garages and the two local slots keep their capacities.
- **[DualSense #6](https://github.com/Piixell/Palmshift/issues/6)**. Palmshift checks PlayStation button names, held-button transitions and the game's own phone controls before disabling them. If input still fails, include the `opening pad=` line in your report.
- **[Prices #7](https://github.com/Piixell/Palmshift/issues/7)**. From the first catalog row press Up, open Filters and select Prices. Left and Right change the multiplier from 10% to 500% in steps of 10 percentage points. Set 100% to restore default pricing. VISE saves this preference. Original garage resale follows current prices. Local slots keep the amount paid.

## Installation and verification

Back up your story saves before testing. Close the game and launcher, extract `Palmshift-2.0.0-beta.2-win64.zip` and run `Install.cmd`. Upgrade both the script and inventory plugin together. ViceGarage is optional and distributed separately. Restore.cmd rolls back the mod files. Purchases, sales and game saves are separate.

Offline tests cover all 118 slots, a full tower, gaps, occupancy changing during purchase, buying and selling in bay 118, simulated controller input and price persistence. A physical DualSense under Linux/Proton and live ViceGarage delivery and persistence still need verification. Original garage purchases and sales remain experimental.

## Changes since v0.1.1

- Browse 155 cars and 9 motorcycles with photos.
- View active and parked vehicles in the original garage. Each entry has its own ID, including duplicate models.
- Choose Buy and Register to request an available standard garage space. Once registered, request delivery in Scooter Bros.
- Open an eligible parked vehicle and select Resell to review the credit before confirming. The credit is 100% of the current catalog price. Empty the trunk first.
- Press F10 to log garage and vehicle details for troubleshooting.

The original garage uses a Luau script and the PalmshiftInventory.asi VISE plugin. The legacy two-slot Palmshift garage remains available separately.

## Original garage test status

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
