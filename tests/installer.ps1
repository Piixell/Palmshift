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
if(!(Test-Path "$testBin/plugins/PalmshiftInventory.asi")){throw "Missing plugin"}
if(!(Test-Path "$testBin/scripts/palmshift_photos/bikes_gtabase.png")){throw 'Missing bikes'}
& $install -Bin $testBin -Restore
if(Test-Path "$testBin/plugins/PalmshiftInventory.asi"){throw "Plugin rollback failed"}
if(Test-Path $target){throw 'Fresh rollback failed'}
'-- Palmshift 2.0.0-dev.4 | test' | Set-Content $target -Encoding ascii
$old=(Get-PalmshiftDigest $target).Hash
$legacy="$testBin/scripts/.data/palmshift.json"
'{"garage_42":"banshee:empty:24000:0"}' | Set-Content $legacy -Encoding ascii
$before=(Get-PalmshiftDigest $legacy).Hash
$prior=Join-Path (Split-Path $Archive -Parent) 'Palmshift-2.0.0-dev.4-win64.zip'
$previousBeta=Join-Path $root '../Palmshift-2.0.0-beta.1-win64.zip'
if(Test-Path $previousBeta){$prior=$previousBeta}
if(Test-Path $prior){
    $dev4=[IO.Compression.ZipFile]::OpenRead($prior)
    try{[IO.Compression.ZipFileExtensions]::ExtractToFile($dev4.GetEntry('bin/plugins/PalmshiftInventory.asi'),"$testBin/plugins/PalmshiftInventory.asi")}finally{$dev4.Dispose()}
}
& $install -Bin $testBin
if((Get-PalmshiftDigest "$testBin/plugins/PalmshiftInventory.asi").Hash -ne (Get-PalmshiftDigest "$package/bin/plugins/PalmshiftInventory.asi").Hash){throw "Wrong plugin"}
& $install -Bin $testBin
if(!(Select-String -LiteralPath $target -SimpleMatch '["42"]="banshee:empty:24000:0"')){throw 'Import failed'}
& $install -Bin $testBin -Restore
if((Get-PalmshiftDigest $target).Hash -ne $old -or (Get-PalmshiftDigest $legacy).Hash -ne $before){throw 'Restore failed'}
if((Test-Path $prior) -and !(Test-Path "$testBin/plugins/PalmshiftInventory.asi")){throw 'Previous plugin restore failed'}
if((Test-Path $previousBeta) -and (Get-PalmshiftDigest "$testBin/plugins/PalmshiftInventory.asi").Hash -ne '2C1A920232FF6C94F89950B98A2C2DE6FE07ACBF0272CFE7B468C25D7FE68A1F'){throw 'Beta 1 rollback mismatch'}
foreach($version in '0.1.1','2.0.0-beta.1','2.0.0-beta.2'){
    $priorZip=Join-Path $root "../Palmshift-$version-win64.zip"
    if(!(Test-Path $priorZip)){continue}
    $priorBin="$root/$version/bin"
    New-Item -ItemType Directory -Path "$root/$version" | Out-Null
    Copy-Item -LiteralPath $testBin -Destination $priorBin -Recurse
    if(Test-Path "$priorBin/plugins/PalmshiftInventory.asi"){
        Move-Item -LiteralPath "$priorBin/plugins/PalmshiftInventory.asi" -Destination "$root/$version/fixture.bak"
    }
    $priorPackage="$root/$version-package"
    [IO.Compression.ZipFile]::ExtractToDirectory($priorZip,$priorPackage)
    Copy-Item -Path "$priorPackage/bin/*" -Destination $priorBin -Recurse -Force
    & $install -Bin $priorBin
    if((Get-PalmshiftDigest "$priorBin/plugins/PalmshiftInventory.asi").Hash -ne (Get-PalmshiftDigest "$package/bin/plugins/PalmshiftInventory.asi").Hash){throw 'Upgrade failed'}
    & $install -Bin $priorBin -Restore
    foreach($previousFile in Get-ChildItem "$priorPackage/bin" -File -Recurse){
        $relative=$previousFile.FullName.Substring((Resolve-Path "$priorPackage/bin").Path.Length)
        if((Get-PalmshiftDigest "$priorBin$relative").Hash -ne (Get-PalmshiftDigest $previousFile.FullName).Hash){throw "Rollback mismatch $relative"}
    }
    Write-Output "PASS $version upgrade and rollback"
}
$flat=Join-Path $root 'Whiskey'
Copy-Item -LiteralPath $testBin -Destination $flat -Recurse
$flatTarget="$flat/scripts/palmshift_rt.luau"
'-- Palmshift 0.1.2-dev.2 | test' | Set-Content $flatTarget -Encoding ascii
$beforeFlat=(Get-PalmshiftDigest $flatTarget).Hash
& $install -Bin $flat
if(!(Test-Path "$flat/Backup-Palmshift-RT-Public/active.txt")){throw 'Missing Whiskey backup'}
& $install -Bin $flat -Restore
if((Get-PalmshiftDigest $flatTarget).Hash -ne $beforeFlat){throw 'Whiskey restore failed'}
'PASS installer and rollback'
