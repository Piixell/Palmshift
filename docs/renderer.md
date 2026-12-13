# Phone renderer

Palmshift 0.1.0 requires a matching native-home renderer. Earlier versions paint over Settings and cannot dispatch the new launch event. VISE registers the Palmshift label and icon. The renderer leaves home pixels and inputs untouched until the helper emits byte 3 on a native launch. The helper is started with the extra native-home argument. Byte 2 returns input to iFruit. Check vise.log for "native tile registered" or a provider error.

## Native launch events

Start the helper before accepting tile input. In `native-home` mode the helper treats the first valid `palmshift_launch` value as a snapshot, even when it contains a nonzero counter from the previous session. A tap already stored before that snapshot is indistinguishable from an old event. The session reset (`epoch-0`) never opens the app.

The helper consumes the current launch counter on close, including a renderer close (input byte 0). After a normal close acknowledgement (output byte 2), a new tap can immediately trigger byte 3. Duplicate and older counters are ignored. If a reopen still occurs, record the launch token before and after the close and the timing of bytes 2 and 3. A new counter generated after close is indistinguishable from a genuine tap at the helper boundary.

## Community compatibility

[Issue #1](https://github.com/Piixell/Palmshift/issues/1) reports native phone rendering on VODKA 0.7.0 using Keystone's optional `phone-media` feature. This was tested by the contributor on one Windows setup. Stock VODKA and the separate overlay bridge do not provide the same native rendering path.

## Preparing a separate developer build

Use Python 3.10+ and Git. Place the original DropItLikeItsHot-1.4.zip and scorpion-youtube-phone-main.zip archives in a local directory. Run **python tools/renderer.py ARCHIVE_DIRECTORY build/renderer** from the repository root with a new output directory. Both archive hashes are pinned in the tool. A later main branch snapshot may have a different hash. Use the matching archive or review the upstream changes before porting.

The tool stages six Rust files under build/renderer/crates. Merge that tree into a fresh matching DILIH 1.4 source checkout and follow its Windows x64 build instructions. Keep your original installation intact. Run python tests/renderer_input.py build/renderer to test the input protocol. On Windows the C dependencies may require CFLAGS=/std:c11 /experimental:c11atomics. No game files are included.

## Startup order

The renderer samples MM_PHONE_MEDIA on first use. If it starts before VISE loads the plugin, exit both game and launcher. Run these commands in PowerShell from the host directory containing Launcher.exe.

~~~powershell
$env:MM_PHONE_MEDIA = (Resolve-Path '.\bin\plugins\Palmshift\Palmshift.exe').Path
Start-Process -FilePath '.\Launcher.exe' -WorkingDirectory $PWD.Path
~~~

Use a fresh shell and close it afterwards. Avoid running multiple phone media providers at the same time. This setting only selects the helper on a compatible renderer.
