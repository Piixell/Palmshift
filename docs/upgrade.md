# Starting from Palmshift 1.3

Back up your current renderer and mod. Install the matching native-home renderer and the complete bin tree together. Keep scripts/.data and back up palmshift/photos before merging. Restore custom photos after installation. For rollback restore the entire previous runtime set together.

# Upgrading from Mercato Motori 1.1 or Palmshift RC1

Close the game and Ignition. Paths below are relative to the host's bin folder. Keep a backup outside bin. Skip these steps on a fresh install.

1. Move plugins/mercato-motori.asi, plugins/MercatoMotori/ and scripts/mercato-motori.luau to your backup. Never run both versions at once. Stop using old launch shortcuts that point to Motori.exe.
2. Before the first launch, **copy** scripts/.data/mercato-motori.json to scripts/.data/palmshift.json. Only the previous vehicles migrate. Palmshift creates its own reply and session keys on startup. If present, copy scripts/.data/motori-preferiti.txt to scripts/.data/palmshift-favorites.txt. Keep originals. Never overwrite an existing destination profile.
3. The package includes 155 vehicle photos. To use your own, restore them from mm-art/foto after merging the new bin folder, keeping one file per vehicle ID.
4. Merge the new bin folder and launch normally. Check your garage before purchasing. Replace the old renderer with a matching 1.4 build before launching.

To roll back, close the game, move the new runtime files outside bin and restore your backup. Profiles are independent after migration.
