# Flattens the rendered images to 24-bit PNG (no alpha: Google Play feature
# graphic and Apple screenshots/icon refuse transparency) and copies them into
# the store folders. Run from store-submission/ after:
#   cd mobile; flutter test test_store/store_screenshots_test.dart; flutter test test_store/store_frames_test.dart
Add-Type -AssemblyName System.Drawing
$root = Split-Path -Parent $PSScriptRoot
$raw = Join-Path $root '_raw'

function Save-Flat([string]$src, [string]$dst, [int]$w, [int]$h) {
    $img = [System.Drawing.Image]::FromFile($src)
    if ($img.Width -ne $w -or $img.Height -ne $h) { throw "$src is $($img.Width)x$($img.Height), expected ${w}x$h" }
    $bmp = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::White)
    $g.DrawImage($img, 0, 0, $w, $h)
    $g.Dispose(); $img.Dispose()
    New-Item -ItemType Directory -Force (Split-Path -Parent $dst) | Out-Null
    $bmp.Save($dst, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
}

$gp = Join-Path $root '01-Google-Play\GRAPHIC-ASSETS'
$ap = Join-Path $root '02-Apple-App-Store\GRAPHIC-ASSETS'
Save-Flat "$raw\icons\app-icon-512.png" "$gp\app-icon-512.png" 512 512
Save-Flat "$raw\feature-graphic-1024x500.png" "$gp\feature-graphic-1024x500.png" 1024 500
Save-Flat "$raw\icons\app-icon-1024.png" "$ap\app-icon\app-icon-1024.png" 1024 1024

$sets = @(
    @{ src = 'framed\{0}\google-play-phone'; dst = "$gp\screenshots\{0}"; w = 1080; h = 1920 },
    @{ src = 'screens\{0}\android-phone'; dst = "$gp\other-required-assets\unframed-phone-screenshots\{0}"; w = 1080; h = 1920 },
    @{ src = 'framed\{0}\iphone-6.9'; dst = "$ap\iphone-screenshots\6.9-inch-1320x2868\{0}"; w = 1320; h = 2868 },
    @{ src = 'framed\{0}\iphone-6.5'; dst = "$ap\iphone-screenshots\6.5-inch-1284x2778\{0}"; w = 1284; h = 2778 },
    @{ src = 'framed\{0}\ipad-13'; dst = "$ap\ipad-screenshots\13-inch-2048x2732\{0}"; w = 2048; h = 2732 },
    @{ src = 'screens\{0}\iphone-6.9'; dst = "$ap\other-required-assets\unframed-iphone-6.9\{0}"; w = 1320; h = 2868 }
)
$n = 0
foreach ($lang in 'ar', 'en') {
    foreach ($s in $sets) {
        $from = Join-Path $raw ($s.src -f $lang)
        foreach ($f in Get-ChildItem $from -Filter *.png) {
            Save-Flat $f.FullName (Join-Path ($s.dst -f $lang) $f.Name) $s.w $s.h; $n++
        }
    }
}
"flattened $($n + 3) images"
