$root=Split-Path $PSScriptRoot -Parent
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$ids=([regex]::Match((Get-Content "$root/src/app/Catalog.cs" -Raw),'(?s)ids\s*=\s*\{(.*?)\};')).Groups[1].Value
$ids=ConvertFrom-Json "[$ids]"
if($ids.Count -ne 155){throw "Unexpected catalog size"}
$out=New-Item -Type Directory -Force "$root/build/palmshift_photos"
for($j=0;$j -lt $ids.Count;$j+=25){
 $canvas=[Drawing.Bitmap]::new(1920,1080)
 $g=[Drawing.Graphics]::FromImage($canvas)
 $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
 for($n=0;$n -lt 25 -and ($j+$n) -lt $ids.Count;$n++){
  $path="$root/assets/photos/$($ids[$j+$n])"
  $photo=[Drawing.Image]::FromFile($(if(Test-Path "$path.jpg"){"$path.jpg"}else{"$path.png"}))
  $g.DrawImage($photo,[Drawing.Rectangle]::new(($n%5)*384,[math]::Floor($n/5)*216,384,216))
  $photo.Dispose()
 }
 $g.Dispose()
 $canvas.Save("$($out.FullName)/cars$($j/25).png",[Drawing.Imaging.ImageFormat]::Png)
 $canvas.Dispose()
}
# Keep the original car sheets stable across upgrades. Bikes have their own 3x3 sheet.
$models=Get-Content "$root/src/app/Motorcycles.json" -Raw -Encoding UTF8 | ConvertFrom-Json
if($models.Count -ne 9){throw "Unexpected motorcycle count"}
$canvas=[Drawing.Bitmap]::new(1536,864)
$g=[Drawing.Graphics]::FromImage($canvas)
try {
 $g.InterpolationMode=[Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
 for($i=0;$i -lt 9;$i++){
  $model=$models[$i][4]
  $photo=[Drawing.Image]::FromFile("$root/assets/photos/$model.jpg")
  try {
   if($photo.Width*9 -ne $photo.Height*16){throw "Unexpected aspect ratio for $model"}
   $g.DrawImage($photo,[Drawing.Rectangle]::new(($i%3)*512,[math]::Floor($i/3)*288,512,288))
  } finally {$photo.Dispose()}
 }
 $canvas.Save("$($out.FullName)/bikes_gtabase.png",[Drawing.Imaging.ImageFormat]::Png)
} finally {$g.Dispose();$canvas.Dispose()}
