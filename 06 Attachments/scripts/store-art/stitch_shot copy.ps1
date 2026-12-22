# Stitch one tiled shot into a full-size PNG (see tile_stitch.py).
#   stitch_shot.ps1 <shot.json (planned)> <out.png> <tile1.jpg> <tile2.jpg> ...   (tiles in plan order)
# Raw files go next to the json; Blender's Python (numpy) does the stitching.
param([string]$Shot, [string]$Out, [Parameter(ValueFromRemainingArguments = $true)][string[]]$Tiles)
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$py = "C:\Program Files\Blender Foundation\Blender 5.1\5.1\python\bin\python.exe"
$dir = Split-Path -Parent $Shot
$name = [IO.Path]::GetFileNameWithoutExtension($Shot)
$raws = @()
for ($i = 0; $i -lt $Tiles.Count; $i++) {
	$raw = Join-Path $dir ("{0}-t{1}.bgr" -f $name, ($i + 1))
	& (Join-Path $here "img_raw.ps1") toraw $Tiles[$i] $raw | Out-Null
	$raws += $raw
}
$spec = Get-Content $Shot -Raw | ConvertFrom-Json
$outRaw = Join-Path $dir ("{0}-out.bgr" -f $name)
& $py -I (Join-Path $here "tile_stitch.py") stitch $Shot $outRaw @raws
& (Join-Path $here "img_raw.ps1") topng $outRaw $spec.w $spec.h $Out
