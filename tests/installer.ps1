param([Parameter(Mandatory=$true)][string]$Archive)
$ErrorActionPreference='Stop'
function Get-PalmshiftDigest([string]$LiteralPath) {
    $stream=[IO.File]::OpenRead($LiteralPath)
    $sha=[Security.Cryptography.SHA256]::Create()
    try { return @{Hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')} }
    finally { $sha.Dispose(); $stream.Dispose() }
}
$root=Join-Path (Split-Path $PSScriptRoot -Parent) ("build/test-"+[guid]::NewGuid().ToString("N"))
$testBin=Join-Path $root 'Larp/bin'
$package=Join-Path $root 'package'
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::ExtractToDirectory($Archive, $package)
foreach($folder in 'plugins','scripts/lib','scripts/.data'){New-Item -ItemType Directory -Force -Path "$testBin/$folder" | Out-Null}
foreach($file in 'vise_core.dll','plugins/vise-luau.asi','scripts/lib/ui_kit_draw.luau','scripts/lib/ui_kit_font.luau','scripts/lib/ui_kit_atlas.png','scripts/lib/vehicle_helpers.luau','scripts/lib/world_nav.luau'){New-Item -ItemType File -Path "$testBin/$file" | Out-Null}
$install="$package/Install.ps1"
$target="$testBin/scripts/palmshift_rt.luau"
& $install -Bin $testBin
& $install -Bin $testBin -Restore
if(Test-Path $target){throw 'Fresh rollback failed'}
'-- Palmshift 2.0.0-test' | Set-Content $target -Encoding ascii
$old=(Get-PalmshiftDigest $target).Hash
$legacy="$testBin/scripts/.data/palmshift.json"
'{"garage_42":"banshee:empty:24000:0"}' | Set-Content $legacy -Encoding ascii
$before=(Get-PalmshiftDigest $legacy).Hash
& $install -Bin $testBin
& $install -Bin $testBin
if(!(Select-String -LiteralPath $target -SimpleMatch '["42"]="banshee:empty:24000:0"')){throw 'Import failed'}
& $install -Bin $testBin -Restore
if((Get-PalmshiftDigest $target).Hash -ne $old -or (Get-PalmshiftDigest $legacy).Hash -ne $before){throw 'Restore failed'}
'PASS installer and rollback'
