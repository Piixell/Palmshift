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
