# Checking BuckMe

Use a separate story save and back up bin/scripts/.data before testing. The phone must display the same balance as the Bank row in VISE diagnostics and the BuckMe in-game account. Check with distinct wallet and bank balances. If they differ, stop before buying. The specific BuckMe display and transaction feed have not been verified. This integration adjusts the bank bucket directly, without creating a named statement entry.

1. Open Palmshift. Wait one second for a refresh. Check the balance against BuckMe. Confirm that canceling a purchase leaves it unchanged.
2. On the test save, buy a car you can afford and compare the debit to the price. Check that the wallet and stash are unchanged. Reopen the garage, request delivery on foot and verify that no second debit occurs.
3. Save and reload, check ownership and balance, then resell. The bank should return to the original amount if no other spending occurred. A character change should refresh the garage when the inventory ID changes.

## Limits and recovery

The bank follows game saves. The garage uses VISE local storage by inventory ID, which is not guaranteed stable across saves. Restoring a different story save requires restoring its matching Palmshift data too. Keep paired backups. A new inventory receives the old simulated garage only on the first successful migration. No simulated credit is copied to the bank.

If the account is unavailable, the interface shows Offline. No local funds are substituted. Each payment checks the active inventory, current bank balance and available slot. Palmshift records a pending operation, applies one signed delta, then checks the result and rereads the account. A pending record blocks further transactions if the result cannot be established. Never repeat the payment manually.

With the game closed, inspect the garage_ key in bin/scripts/.data/palmshift.json. A pending record contains pending|before|after|previous slots|new slots. Preserve the file for diagnosis. If interrupted, restore the matching pre-purchase game save and Palmshift backup together. Never change just the bank figure in this file. Only the game holds the actual funds.

[VISE transfer behavior](https://github.com/letilav0/VISE/pull/214) uses VISE::_ADD_CASH with zero to query and signed amounts to transact. The installed vise_helpers.luau names 0x545AA73A as PATHSET_PLAYER_CURRENCY_BANK.
