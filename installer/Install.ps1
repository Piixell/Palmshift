param([string]$Bin="$env:USERPROFILE\Desktop\Larp\bin",[switch]$Restore)
$ErrorActionPreference='Stop'
function Get-PalmshiftDigest([string]$LiteralPath) {
    $stream=[IO.File]::OpenRead($LiteralPath)
    $sha=[Security.Cryptography.SHA256]::Create()
    try { return @{Hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')} }
    finally { $sha.Dispose(); $stream.Dispose() }
}
function Assert-GameClosed {
    if(Get-Process -Name larp,larp-avx2,larp-v3,game_scarlett_master -ErrorAction SilentlyContinue){throw 'Close GTA and LARP first.'}
}
Assert-GameClosed
$Bin=(Resolve-Path -LiteralPath $Bin).Path
$scripts=Join-Path $Bin 'scripts'
$dest=Join-Path $scripts 'palmshift_rt.luau'
$backRoot=Join-Path (Split-Path $Bin -Parent) 'Backup-Palmshift-RT-Public'
$data=Join-Path $scripts '.data'
$utf8=New-Object System.Text.UTF8Encoding($false)
function Copy-Checked($From,$To){
    Copy-Item -LiteralPath $From -Destination $To
    if((Get-PalmshiftDigest -LiteralPath $From).Hash -ne (Get-PalmshiftDigest -LiteralPath $To).Hash){throw "Verification failed $To"}
}
if($Restore){
    $record=Join-Path $backRoot 'active.txt'
    $id=([IO.File]::ReadAllText($record)).Trim()
    if($id -notmatch '^[0-9-]+$'){throw 'Invalid backup'}
    $backup=Join-Path $backRoot $id
    if((Get-PalmshiftDigest -LiteralPath $dest).Hash -ne [IO.File]::ReadAllText("$backup/installed.sha256")){throw 'Installed script changed. Check the backup.'}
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
    if($current -ceq $body){Write-Output 'Already installed';return}
    if(!$current.Contains('Palmshift 2.0.0-') -and !$current.Contains('-- Palmshift @VERSION@ ')){throw 'Unrecognized existing script'}
}
$files=@('palmshift_rt.png')+@(0..6 | ForEach-Object {"palmshift_photos/cars$_.png"})
foreach($file in $files){
    $hash=(Get-PalmshiftDigest -LiteralPath "$source/$file").Hash
    if((Test-Path -LiteralPath "$scripts/$file") -and (Get-PalmshiftDigest -LiteralPath "$scripts/$file").Hash -ne $hash){throw "Conflicting local resource $file"}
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
if(Test-Path -LiteralPath $dest){
    [IO.File]::Replace($stage,$dest,"$backup/replaced.bak")
}else{[IO.File]::Move($stage,$dest)}
$hash=(Get-PalmshiftDigest -LiteralPath $dest).Hash
if($hash -ne (Get-PalmshiftDigest -LiteralPath "$backup/release.luau.bak").Hash){throw 'Final verification failed'}
[IO.File]::WriteAllText("$backup/installed.sha256",$hash,$utf8)
[IO.File]::WriteAllText("$backRoot/active.txt",$id,$utf8)
Write-Output "Installed @VERSION@ | $code | $hash | backup $backup"
