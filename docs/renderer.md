# Display lifecycle

The VISE icon event starts a handset lookup. Palmshift checks the object held in either hand against the current phone model, prepares a 690 by 1206 render target, then assigns it to display slot zero after three draws. It redirects the script HUD destination for the page draw and resets it afterward, including on drawing errors.

The engine may report the previous display ID for several frames or longer. Deferred reads at ticks 1, 5 and 30 are diagnostic. If the game takes over a previously confirmed display, the app exits. During cleanup Palmshift checks ownership, requests restoration and releases its target. There is no overlay fallback.

Look for [PalmshiftRT] in bin/vise.log. If the icon loads but the catalog stays blank, close the app, check the VISE game backend and verify the UI Kit atlas and seven sheets. Restart the host before changing files. The screenshots in the earlier release show the legacy desktop preview.
