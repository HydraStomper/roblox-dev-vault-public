# Builds the screens and shoots each with headless Edge: renders\<Name>[-<Theme>].png (1920x1080) and .jpg (1280 wide, for phone review).
# .\render.ps1 [-Only Loadout,ShopCrates] [-Theme forged|stone|iron]   (no -Theme = the first "classic" look)
param([string[]]$Only, [string]$Theme = "classic")
$P = "C:\Users\PC\Documents\Roblox Dev Vault\06 Attachments\medieval-last-stand\ui"
$env:THEME = $Theme
node "$P\build_ui.js"
$page = if ($Theme -eq "classic") { "screens.html" } else { "screens_$Theme.html" }
$suffix = if ($Theme -eq "classic") { "" } else { "-$Theme" }
$edge = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
New-Item -ItemType Directory -Force "$P\renders" | Out-Null
Add-Type -AssemblyName System.Drawing
$names = Get-Content "$P\screens.json" | ConvertFrom-Json
if ($Only) { $names = $names | Where-Object { $Only -contains $_ } }
$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 82L
foreach ($n in $names) {
  $png = "$P\renders\$n$suffix.png"
  Remove-Item $png -ErrorAction SilentlyContinue
  $u = "file:///" + ("$P\$page" -replace '\\', '/' -replace ' ', '%20') + "#$n"
  & $edge --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --window-size=1920,1080 --virtual-time-budget=9000 --allow-file-access-from-files "--screenshot=$png" $u 2>$null | Out-Null
  for ($k = 0; $k -lt 40 -and -not (Test-Path $png); $k++) { Start-Sleep -Milliseconds 250 }
  Start-Sleep -Milliseconds 200
  $img = [System.Drawing.Image]::FromFile($png)
  $bmp = New-Object System.Drawing.Bitmap 1280, 720
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.DrawImage($img, 0, 0, 1280, 720)
  $bmp.Save("$P\renders\$n$suffix.jpg", $codec, $ep)
  $g.Dispose(); $bmp.Dispose(); $img.Dispose()
  Write-Output "$n$suffix ok"
}
