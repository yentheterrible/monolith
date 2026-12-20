param(
    [string]$Baseline = 'docs/previews',
    [string]$Actual = '.dev-tools/gallery',
    [switch]$Published,
    [ValidateSet('Windows','Linux','HistoricalLinux')]
    [string]$Renderer = $(if ($IsWindows) { 'Windows' } else { 'Linux' })
)
$ErrorActionPreference = 'Stop'
if ($IsWindows) {
    Add-Type -AssemblyName System.Drawing
} else {
    $magick = Get-Command magick -ErrorAction SilentlyContinue
    $decoder = if ($magick) { $magick.Source } else { (Get-Command convert).Source }
}
Add-Type -TypeDefinition @"
using System;
public static class GalleryDiff {
    // The two pinned renderers differ by up to two RGB levels. For the
    // five reviewed changes without Linux pins, check every channel, with
    // exact alpha and no allowance for missing pixels or shifted glyphs.
    public static void ComparePortable(byte[] a, byte[] b, int width, string id) {
        if (a.Length != b.Length) throw new Exception("Pixel size changed: " + id);
        for (int i = 0; i < a.Length; ++i)
            if (Math.Abs(a[i] - b[i]) > (i % 4 == 3 ? 0 : 2))
                throw new Exception(String.Format("{0}: renderer delta at ({1},{2}), channel {3}: {4} vs {5}",
                    id, i/4%width, i/4/width, i%4, a[i], b[i]));
    }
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
    if (!$IsWindows) {
        # Decode to the same straight-alpha BGRA bytes as Format32bppArgb.
        $file = (Resolve-Path -LiteralPath $Path).Path
        $size = & $decoder $file -format '%w %h' info:
        if ($LASTEXITCODE -or $size -notmatch '^(\d+) (\d+)$') { throw "Invalid dimensions in $Path" }
        $width, $height = [int]$Matches[1], [int]$Matches[2]
        $start = [Diagnostics.ProcessStartInfo]::new($decoder)
        $start.UseShellExecute = $false
        $start.RedirectStandardOutput = $true
        foreach ($arg in @($file,'-alpha','on','-depth','8','BGRA:-')) { $start.ArgumentList.Add($arg) }
        $process = [Diagnostics.Process]::Start($start)
        $buffer = [IO.MemoryStream]::new(4 * $width * $height)
        try {
            $process.StandardOutput.BaseStream.CopyTo($buffer)
            $process.WaitForExit()
            if ($process.ExitCode -or $buffer.Length -ne 4 * $width * $height) {
                throw "ImageMagick could not decode $Path"
            }
            return @{ Width=$width; Height=$height; Pixels=$buffer.GetBuffer() }
        } finally {
            $buffer.Dispose()
            $process.Dispose()
        }
    }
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

$public = Get-Content -Raw "$Baseline/manifest.json" | ConvertFrom-Json -AsHashtable
$expected = $public.files
# Published artwork and the historical Linux pin remain independently verifiable.
$reference = $null
$portable = @()
if (!$Published -and $Baseline -eq 'docs/previews') {
    $pin = Get-Content -Raw "$PSScriptRoot/../tests/gallery-reference.json" | ConvertFrom-Json -AsHashtable
    if ($public.source -eq $pin.publishedSource) {
        if (!$pin.files.Count -or (Compare-Object @($expected.Keys) @($pin.files.Keys))) { throw 'Review fixture list changed' }
        if ($Renderer -eq 'HistoricalLinux') {
            $reference = $pin.files
        } else {
            $reviewDir = Join-Path $PSScriptRoot '../tests/gallery-reviewed'
            $review = Get-Content -Raw "$reviewDir/manifest.json" | ConvertFrom-Json -AsHashtable
            if (Compare-Object @($expected.Keys) @($review.reviewedWindows.Keys)) { throw 'Incomplete Windows review' }
            $reference = $review.reviewedWindows
            if ($Renderer -eq 'Linux') {
                $portable = @($review.portable)
                $reference = $review.reviewedLinux
                if (Compare-Object @($expected.Keys) (@($reference.Keys) + $portable)) { throw 'Incomplete Linux review' }
            }
        }
        Write-Host "Checking $Renderer native review. Use -Published to compare with published artwork."
    }
}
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
    if ($id -in $portable) {
        $fixture = "$reviewDir/$id.png"
        if ((Get-FileHash $fixture).Hash -ne $review.reviewedWindows[$id]) { throw "Portable fixture hash mismatch for $id" }
        $reviewed = Read-GalleryPixels $fixture
        if ($reviewed.Width -ne $b.Width -or $reviewed.Height -ne $b.Height) { throw "Portable dimensions changed for $id" }
        [GalleryDiff]::ComparePortable($reviewed.Pixels,$b.Pixels,$b.Width,$id)
    } elseif ($reference) {
        if ($rendered[$id] -ne $reference[$id]) { throw "Native PNG differs from reviewed reference for $id" }
    } else {
        [GalleryDiff]::Compare($a.Pixels,$b.Pixels,$a.Width,$a.Height,$id)
    }
    Write-Host "Verified $id"
}
