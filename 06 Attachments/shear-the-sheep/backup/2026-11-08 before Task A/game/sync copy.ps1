# Copies the game source to export/game and writes a manifest, so Studio can install it from the Blender server.
$root = "C:\Users\PC\Documents\Roblox Dev Vault\06 Attachments\shear-the-sheep"
$src = "$root\game"; $dst = "$root\export\game"
if (Test-Path $dst) { Remove-Item $dst -Recurse -Force }
New-Item -ItemType Directory -Force -Path $dst | Out-Null
$list = @()
Get-ChildItem $src -Recurse -Filter *.luau | ForEach-Object {
    $rel = $_.FullName.Substring($src.Length + 1).Replace('\', '/')
    $flat = $rel.Replace('/', '__')
    Copy-Item $_.FullName "$dst\$flat.txt" -Force
    $list += [pscustomobject]@{ path = $rel; file = "game/$flat.txt" }
}
$list | ConvertTo-Json -Compress | Out-File "$dst\manifest.json" -Encoding ascii
"synced " + $list.Count
