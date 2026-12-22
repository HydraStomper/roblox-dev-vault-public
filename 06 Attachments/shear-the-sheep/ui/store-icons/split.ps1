# Splits each 3x3 AI sheet (ai/<name>_sheet.png) into ai/cells/<name>_01..09.png, reading order.
Add-Type -AssemblyName System.Drawing
$ai = Join-Path $PSScriptRoot 'ai'
$cells = Join-Path $ai 'cells'
New-Item -ItemType Directory -Force $cells | Out-Null
# px cut off a cell's bottom where the icon below pokes in (the helmet plume under the Revive heart)
$trimBottom = @{ 'products_04' = 14 }
foreach ($name in 'passes', 'products') {
  $img = [System.Drawing.Bitmap]::FromFile((Join-Path $ai "$($name)_sheet.png"))
  $cw = [int]($img.Width / 3); $ch = [int]($img.Height / 3)
  for ($r = 0; $r -lt 3; $r++) { for ($c = 0; $c -lt 3; $c++) {
    $id = '{0}_{1:D2}' -f $name, ($r * 3 + $c + 1)
    $h = $ch - [int]$trimBottom[$id]
    $rect = New-Object System.Drawing.Rectangle(($c * $cw), ($r * $ch), $cw, $h)
    $cell = $img.Clone($rect, $img.PixelFormat)
    $cell.Save((Join-Path $cells "$id.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $cell.Dispose()
  } }
  $img.Dispose()
}
