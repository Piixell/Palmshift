param([string]$Bin="$env:USERPROFILE\Desktop\Larp\bin",[switch]$Restore)
$ErrorActionPreference='Stop'
function Get-PalmshiftDigest([string]$LiteralPath) {
    $stream=[IO.File]::OpenRead($LiteralPath)
    $sha=[Security.Cryptography.SHA256]::Create()
    try { return @{Hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')} }
    finally { $sha.Dispose(); $stream.Dispose() }
}
$Bin=(Resolve-Path -LiteralPath $Bin).Path
function Assert-GameClosed {
    $root=$Bin
    if((Split-Path $Bin -Leaf) -eq 'bin'){$root=Split-Path $Bin -Parent}
    $prefix=$root.TrimEnd([char]92)+[char]92
    foreach($game in (Get-Process -Name larp,larp-avx2,larp-v3,whiskey,whiskey-launcher,game_scarlett_master -ErrorAction SilentlyContinue)){
        if(!$game.Path -or $game.Path.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)){
            if($game.Name -eq 'whiskey-launcher' -and $game.Path){
                $modules=@($game.Modules | ForEach-Object { $_.ModuleName })
                if($modules.Count -gt 0 -and !($modules -like 'vise*')){continue}
            }
            throw "Close GTA and its launcher first ($($game.Name))."
        }
    }
}
Assert-GameClosed
$scripts=Join-Path $Bin 'scripts'
$dest=Join-Path $scripts 'palmshift_rt.luau'
$backBase=if((Split-Path $Bin -Leaf) -eq 'Whiskey'){$Bin}else{Split-Path $Bin -Parent}
$backRoot=Join-Path $backBase 'Backup-Palmshift-RT-Public'
$data=Join-Path $scripts '.data'
$utf8=New-Object System.Text.UTF8Encoding($false)
function Copy-Checked($From,$To){
    Copy-Item -LiteralPath $From -Destination $To
    if((Get-PalmshiftDigest -LiteralPath $From).Hash -ne (Get-PalmshiftDigest -LiteralPath $To).Hash){throw "Verification failed $To"}
}
$plugin=Join-Path $Bin 'plugins/PalmshiftInventory.asi'
$pluginHash='749C139A5D7D8BCF3305E16773F91271569B2A45FA37F406112B3471BFB10D53'
$newPluginHash='@PLUGIN_HASH@'
$previousHashes=@($pluginHash,'4BA4FC4A2A17C41A63C7A0D0C81C4602FB1173419E030E4A0DA6BF829C991CCE','2C1A920232FF6C94F89950B98A2C2DE6FE07ACBF0272CFE7B468C25D7FE68A1F','65F1543B75E3294895D905DE18BF96CBD6C136F0635CD11CE37149A65C48435E')
if($Restore){
    $record=Join-Path $backRoot 'active.txt'
    $id=([IO.File]::ReadAllText($record)).Trim()
    if($id -notmatch '^[0-9-]+$'){throw 'Invalid backup'}
    $backup=Join-Path $backRoot $id
    if((Get-PalmshiftDigest -LiteralPath $dest).Hash -ne [IO.File]::ReadAllText("$backup/installed.sha256")){throw 'Installed script changed. Check the backup.'}
    if((Get-PalmshiftDigest $plugin).Hash -ne $newPluginHash){throw 'Installed plugin changed'}
    if((Test-Path "$backup/PalmshiftInventory.asi.bak") -and (Get-PalmshiftDigest "$backup/PalmshiftInventory.asi.bak").Hash -notin $previousHashes){throw 'Invalid plugin backup'}
    Move-Item -LiteralPath $plugin -Destination "$backup/disabled.asi.bak"
    if(Test-Path -LiteralPath "$backup/PalmshiftInventory.asi.bak"){
        if((Test-Path -LiteralPath $plugin) -or (Get-PalmshiftDigest "$backup/PalmshiftInventory.asi.bak").Hash -notin $previousHashes){throw 'Check previous plugin'}
        Copy-Checked "$backup/PalmshiftInventory.asi.bak" $plugin
    }
    if(Test-Path -LiteralPath "$backup/palmshift_rt.luau"){
        Copy-Checked "$backup/palmshift_rt.luau" $dest
    }else{
        Move-Item -LiteralPath $dest -Destination "$backup/disabled.luau.bak"
    }
    Write-Output 'Previous script restored or disabled. Data and images retained.'
    return
}
foreach($file in 'vise_core.dll','plugins/vise-luau.asi','scripts/lib/ui_kit_draw.luau','scripts/lib/ui_kit_font.luau','scripts/lib/ui_kit_atlas.png','scripts/lib/world_nav.luau','scripts/lib/vehicle_helpers.luau'){
    if(!(Test-Path -LiteralPath (Join-Path $Bin $file))){throw "Missing $file"}
}
$pluginSource="$PSScriptRoot/bin/plugins/PalmshiftInventory.asi"
if((Get-PalmshiftDigest $pluginSource).Hash -ne $newPluginHash){throw 'Invalid plugin package'}
if((Test-Path -LiteralPath $plugin) -and (Get-PalmshiftDigest $plugin).Hash -notin ($previousHashes + $newPluginHash)){throw 'Conflicting PalmshiftInventory.asi'}
$source=Join-Path $PSScriptRoot 'bin/scripts'
$body=[IO.File]::ReadAllText("$source/palmshift_rt.luau")
if(!$body.Contains('-- Palmshift @VERSION@ ')){throw 'Unexpected package'}
$code=(Get-UICulture).TwoLetterISOLanguageName
if($code -notin 'it','en','fr','de','es'){$code='en'}
$body=$body.Replace('local systemLanguage="en"',('local systemLanguage="'+$code+'"'))
$entries=@()
$legacyPath=Join-Path $data 'palmshift.json'
if(Test-Path -LiteralPath $legacyPath){
    $old=ConvertFrom-Json -InputObject ([IO.File]::ReadAllText($legacyPath))
    foreach($prop in $old.PSObject.Properties){
        if($prop.Name -cmatch '^garage_(n?[0-9]+)$'){
            $account=$Matches[1]
            $raw=[string]$prop.Value
            if($raw -cnotmatch '^[a-zA-Z0-9_]+:[a-zA-Z0-9_]+:[0-9]+:[0-9]+\z'){throw "Review the previous garage for account $account"}
            $entries+=('["'+$account+'"]="'+$raw+'"')
        }
    }
    if(!$old.legacy_owner -and $old.garage_v1 -cmatch '^\d+:([a-zA-Z0-9_]+):([a-zA-Z0-9_]+)\z'){
        $body=$body.Replace('local priorCars=nil',('local priorCars={"'+$Matches[1]+'","'+$Matches[2]+'"}'))
    }
}
$body=$body.Replace('local legacy={}',('local legacy={'+($entries -join ',')+'}'))
$fav=Join-Path $data 'palmshift-favorites.txt'
if(Test-Path -LiteralPath $fav){
    $ids=@([IO.File]::ReadAllLines($fav) | Where-Object {$_ -cmatch '^[a-zA-Z0-9_]+\z'})
    $body=$body.Replace('local legacyFavorites=""',('local legacyFavorites="'+($ids -join ',')+'"'))
}
if(Test-Path -LiteralPath $dest){
    $current=[IO.File]::ReadAllText($dest)
    if(($current -ceq $body) -and (Test-Path -LiteralPath $plugin) -and (Get-PalmshiftDigest $plugin).Hash -eq $newPluginHash){Write-Output 'Already installed';return}
    if(!$current.Contains('-- Palmshift 0.1.2-dev.5 ') -and !$current.Contains('-- Palmshift 0.1.2-dev.4 ') -and !$current.Contains('-- Palmshift 0.1.2-dev.3 ') -and !$current.Contains('-- Palmshift 0.1.2-dev.2 ') -and !$current.Contains('-- Palmshift 0.1.2-dev.1 ') -and !$current.Contains('-- Palmshift 0.1.1 ') -and !$current.Contains('Palmshift 2.0.0-') -and !$current.Contains('-- Palmshift @VERSION@ ')){throw 'Unrecognized existing script'}
}
$compatibleImages=@{
    'palmshift_photos/bikes_gtabase.png'=@('23b15f86bf8957a70be001d3de294cf13a1fe666abe386a6c697f36670f83b9a','d5c7c875e0273cff32df49e650110d05c4c2737234667ccaafe43b10bf5e25e8')
    'palmshift_photos/cars0.png'=@('4c9410ceaf9b95efab867d434c8130e03df1ab7647234f6dce62d13550b07df4','92c1bc857e91aeabeb69c01e293554b6bc0e7b70b293c307c9f7ed995a0cc494')
    'palmshift_photos/cars1.png'=@('876c5dfe39e4fabdd85c68ddf1faeca0a21daf5f62089a8d47cf552d7a06457b','ba163e32f46d2ed23a74ad664e6179b9b259e99ca3dc979912c2b125ca8814fa')
    'palmshift_photos/cars2.png'=@('971a210bc2aeb121d989159ecad62b2124bc6785c5a021da7488ff82e052a2c8','dd74eda6fad9113fcded7855bc20d5ecdf23214789aaac7ed3c741048241af88')
    'palmshift_photos/cars3.png'=@('14e85a7db51429c9c926db1522eed5654c4c94cd35d23aebca23667465575c06','acbcdaaa45455dbbad2f16da098e40d96767b6b764a13f05203c0b9bcb30f8bb')
    'palmshift_photos/cars4.png'=@('241b08a807d6b1eaa623a9b5a867f38945aad0c8322e3d078a94f93e576c7356','d8e6ae56ac0e9f98be0fdec80658525c0d0ae6a3601134ed25fdddabcc4735ea')
    'palmshift_photos/cars5.png'=@('34414e9590efcd4c4a9b8c543a6fef2edc8cb890693466351ccf3e4bfd857d88','578b087c85459f56f02527b4a447511ca2e72c54ae34cbfab0fb2666b6b6768e')
    'palmshift_photos/cars6.png'=@('0a90498a7d0a992b4de1fdecc8f939d0a063e4daeac643fc04cec3fb66d548fa','d9ed91e9a687e0c5041e3227f76e25057deab2cecf49e6a31c9b3b0157033205')
    'palmshift_rt.png'=@('2a1187ca89a73d152e84c20b81394a6b8f11d6e15fb441b5d45a564ad49880d2','ffeb9fa85e5d2587f00323d44b01df5294fe5ba7947fdf50136b9b75fd7f5fc0')
}
$files=@('palmshift_rt.png','palmshift_photos/bikes_gtabase.png')+@(0..6 | ForEach-Object {"palmshift_photos/cars$_.png"})
foreach($file in $files){
    $hash=(Get-PalmshiftDigest -LiteralPath "$source/$file").Hash
    if(Test-Path -LiteralPath "$scripts/$file"){
        $existing=(Get-PalmshiftDigest -LiteralPath "$scripts/$file").Hash
        if($existing -ne $hash -and $existing -notin $compatibleImages[$file]){throw "Conflicting local resource $file"}
    }
}
$id=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$backup=Join-Path $backRoot $id
New-Item -ItemType Directory -Force -Path $backup | Out-Null
if(Test-Path -LiteralPath $dest){Copy-Checked $dest "$backup/palmshift_rt.luau"}
foreach($name in 'palmshift.json','palmshift_rt.json','palmshift-favorites.txt'){
    if(Test-Path -LiteralPath "$data/$name"){Copy-Checked "$data/$name" "$backup/$name"}
}
[IO.File]::WriteAllText("$backup/release.luau.bak",$body,$utf8)
Assert-GameClosed
New-Item -ItemType Directory -Force -Path "$scripts/palmshift_photos" | Out-Null
foreach($file in $files){
    if(!(Test-Path -LiteralPath "$scripts/$file")){Copy-Checked "$source/$file" "$scripts/$file"}
}
$stage="$scripts/palmshift_rt.release-$id.tmp"
Copy-Checked "$backup/release.luau.bak" $stage
Assert-GameClosed
if(Test-Path -LiteralPath $plugin){
    if((Get-PalmshiftDigest $plugin).Hash -notin $previousHashes){throw 'Plugin changed'}
    Move-Item -LiteralPath $plugin -Destination "$backup/PalmshiftInventory.asi.bak"
}
try {
Copy-Checked $pluginSource $plugin
if(Test-Path -LiteralPath $dest){
    [IO.File]::Replace($stage,$dest,"$backup/replaced.bak")
}else{[IO.File]::Move($stage,$dest)}
} catch {
    if(Test-Path $plugin){Move-Item -LiteralPath $plugin -Destination "$backup/failed.asi.bak"}
    if(Test-Path -LiteralPath "$backup/PalmshiftInventory.asi.bak"){Copy-Checked "$backup/PalmshiftInventory.asi.bak" $plugin}
    throw
}
$hash=(Get-PalmshiftDigest -LiteralPath $dest).Hash
if($hash -ne (Get-PalmshiftDigest -LiteralPath "$backup/release.luau.bak").Hash){throw 'Final verification failed'}
[IO.File]::WriteAllText("$backup/installed.sha256",$hash,$utf8)
[IO.File]::WriteAllText("$backRoot/active.txt",$id,$utf8)
Write-Output "Installed @VERSION@ | $code | $hash | backup $backup"
