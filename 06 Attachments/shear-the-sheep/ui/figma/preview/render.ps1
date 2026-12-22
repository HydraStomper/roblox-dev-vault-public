param([string[]]$Only)
# Draws the frames from plugin/code.js with preview.js, then shoots each page with headless Edge.
$P = "C:\Users\PC\Documents\Roblox Dev Vault\06 Attachments\shear-the-sheep\ui\figma\preview"
$old = Get-Location
Set-Location $P
node preview.js
Set-Location $old
$names = Get-Content "$P\html\frames.txt"
if ($Only) { $names = $names | Where-Object { $Only -contains $_ } }
$edge = "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
New-Item -ItemType Directory -Force -Path "$P\png" | Out-Null
foreach ($n in $names) {
    $u = "file:///" + ("$P\html\$n.html" -replace '\\', '/' -replace ' ', '%20')
    & $edge --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 --window-size=1920,1080 --virtual-time-budget=5000 --allow-file-access-from-files "--screenshot=$P\png\$n.png" $u 2>$null | Out-Null
    Start-Sleep -Milliseconds 700
}
"drew " + ($names.Count)
