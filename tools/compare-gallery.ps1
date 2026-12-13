param([string]$Baseline = 'docs/previews', [string]$Actual = '.dev-tools/gallery')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @"
using System;
public static class GalleryDiff {
    // BGRA. Allow small antialiasing changes but catch isolated missing glyphs.
    public static void Compare(byte[] a, byte[] b, int width, int height, string id) {
        int total = 0, max = 0, left = 0, top = 0;
        for (int y = 0; y < height; y += 32)
        for (int x = 0; x < width; x += 32) {
            int changed = 0;
            for (int j = y; j < Math.Min(y+32,height); ++j)
            for (int i = x; i < Math.Min(x+32,width); ++i) {
                int p = 4 * (j*width+i);
                for (int c = p; c < p+4; ++c)
                    if (Math.Abs(a[c]-b[c]) > 20) { ++changed; break; }
            }
            total += changed;
            if (changed > max) { max = changed; left = x; top = y; }
        }
        if (total > width*height*0.003 || max > 100)
            throw new Exception(String.Format("{0}: {1} changed pixels, peak {2} at ({3},{4})",id,total,max,left,top));
    }
}
"@

function Read-GalleryPixels([string]$Path) {
    $bitmap = [Drawing.Bitmap]::new((Resolve-Path -LiteralPath $Path).Path)
    try {
        $rect = [Drawing.Rectangle]::new(0,0,$bitmap.Width,$bitmap.Height)
        $data = $bitmap.LockBits($rect,'ReadOnly','Format32bppArgb')
        try {
            if ($data.Stride -ne 4 * $bitmap.Width) { throw "Unexpected stride in $Path" }
            $pixels = [byte[]]::new($data.Stride * $bitmap.Height)
            [Runtime.InteropServices.Marshal]::Copy($data.Scan0,$pixels,0,$pixels.Length)
            return @{ Width=$bitmap.Width; Height=$bitmap.Height; Pixels=$pixels }
        } finally { $bitmap.UnlockBits($data) }
    } finally { $bitmap.Dispose() }
}

$expected = (Get-Content -Raw "$Baseline/manifest.json" | ConvertFrom-Json -AsHashtable).files
$rendered = (Get-Content -Raw "$Actual/review.json" | ConvertFrom-Json -AsHashtable).files
if (!$expected.Count -or (Compare-Object @($expected.Keys) @($rendered.Keys))) { throw 'Gallery fixture list changed' }
foreach ($id in $expected.Keys) {
    $path = "$Baseline/$id.png"
    if ((Get-FileHash $path).Hash -ne $expected[$id]) { throw "Baseline hash mismatch for $id" }
    $a = Read-GalleryPixels $path
    $capture = "$Actual/$id/render.png"
    if ((Get-FileHash $capture).Hash -ne $rendered[$id]) { throw "Capture hash mismatch for $id" }
    $b = Read-GalleryPixels $capture
    if ($a.Width -ne $b.Width -or $a.Height -ne $b.Height) { throw "Dimensions changed for $id" }
    [GalleryDiff]::Compare($a.Pixels,$b.Pixels,$a.Width,$a.Height,$id)
    Write-Host "Verified $id"
}
