# Upgrading from 0.1.0

Close the game. Keep a paired backup of the story save and bin/scripts/.data. Back up your previous installation before changing it.

1. Move the old bin/scripts/palmshift.luau, bin/plugins/palmshift.asi and bin/plugins/Palmshift directory outside the host. Keep the .data directory in place. If you used a customized host, switch to a clean compatible LARP installation with VISE. The installer does not replace host binaries.
2. Run Install.cmd from the extracted Windows release. It checks VISE dependencies and backs up the previous RT script and existing Palmshift data in Backup-Palmshift-RT-Public beside bin. It reads legacy garage records and favorites into the local script. Do not share that personalized copy. Use the clean tagged sources for distribution.
3. Choose the character who should receive demo vehicles before opening Palmshift RT. Existing per-inventory records take priority. Demo vehicles use vacant spaces once and carry zero credit. Overflow remains in the old data. Keep the original backup. Do not run both versions against the same save.

Restore.cmd accepts the same -Bin argument. It restores the preceding RT script or disables a fresh installation. It preserves images and data. It does not undo in-game spending or reinstall a retired 0.1.0 host.
