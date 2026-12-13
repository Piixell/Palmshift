# Localization

Place UTF-8 JSON files next to Palmshift.exe in locales/. Copy en-US.json to a Windows culture name such as pt-BR.json and translate the values. Keep keys, positional arguments like {0} and {1}, and the native name Palmshift unchanged. A missing or malformed string falls back to embedded English. Packs are read on startup. Change languages in Filters with the last row. The choice is stored separately in bin/scripts/.data/palmshift-language.txt. Delete only that file to reset to automatic.

Automatic matches Windows UI locale, then a pack with the same base language, then English. There is no verified GTA language query in this integration. The display localizes separators and units while retaining game dollars. The keyboard defaults to A–Z and digits for vehicle names and codes. An optional keyboard string can specify 36 single UTF-16 characters. The keyboard is not an IME. Font availability depends on Windows. The layout is left-to-right.

Run build.cmd to compile and render test screens. The bundled languages are en-US, it-IT, es-ES, fr-FR and de-DE.
