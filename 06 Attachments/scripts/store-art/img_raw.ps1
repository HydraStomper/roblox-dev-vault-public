# Raw pixels for tile_stitch.py (Windows PowerShell 5.1, System.Drawing).
#   img_raw.ps1 toraw <image.jpg|png> <out.bgr>          -> prints "W H"
#   img_raw.ps1 topng <in.bgr> <W> <H> <out.png>
# .bgr = 24-bit BGR, top row first, no row padding (System.Drawing pads each row to 4 bytes; copied row by row).
param([string]$Mode, [string]$A, [string]$B, [string]$C, [string]$D)
Add-Type -AssemblyName System.Drawing
$fmt = [System.Drawing.Imaging.PixelFormat]::Format24bppRgb
if ($Mode -eq "toraw") {
	$img = [System.Drawing.Bitmap]::FromFile($A)
	$bmp = New-Object System.Drawing.Bitmap($img.Width, $img.Height, $fmt)
	$g = [System.Drawing.Graphics]::FromImage($bmp); $g.DrawImage($img, 0, 0, $img.Width, $img.Height); $g.Dispose()
	$w = $bmp.Width; $h = $bmp.Height; $row = $w * 3
	$rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
	$data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, $fmt)
	$bytes = New-Object byte[] ($row * $h)
	for ($y = 0; $y -lt $h; $y++) {
		[System.Runtime.InteropServices.Marshal]::Copy([IntPtr]($data.Scan0.ToInt64() + $y * $data.Stride), $bytes, $y * $row, $row)
	}
	$bmp.UnlockBits($data)
	[System.IO.File]::WriteAllBytes($B, $bytes)
	"$w $h"
	$bmp.Dispose(); $img.Dispose()
} elseif ($Mode -eq "topng") {
	$w = [int]$B; $h = [int]$C; $row = $w * 3
	$bytes = [System.IO.File]::ReadAllBytes($A)
	$bmp = New-Object System.Drawing.Bitmap($w, $h, $fmt)
	$rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
	$data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, $fmt)
	for ($y = 0; $y -lt $h; $y++) {
		[System.Runtime.InteropServices.Marshal]::Copy($bytes, $y * $row, [IntPtr]($data.Scan0.ToInt64() + $y * $data.Stride), $row)
	}
	$bmp.UnlockBits($data)
	$bmp.Save($D, [System.Drawing.Imaging.ImageFormat]::Png)
	"saved $D"
	$bmp.Dispose()
}
