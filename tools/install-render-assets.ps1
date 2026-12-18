# The offline renderer ships no Roblox fonts. Fetch only pinned Studio
# packages and keep the extracted render assets out of the distribution.
$ErrorActionPreference = 'Stop'
$root = Join-Path (Split-Path $PSScriptRoot -Parent) '.dev-tools/studio/version-1c723b482cbb4ba4'
New-Item -ItemType Directory -Force -Path $root | Out-Null

function Install-RenderPackage($name, $digest, $directory, $pattern) {
    $archive = Join-Path $root "$name.zip"
    $version = Split-Path $root -Leaf
    if (!(Test-Path $archive) -or (Get-FileHash $archive).Hash -ne $digest) {
        Invoke-WebRequest "https://setup.rbxcdn.com/$version-$name.zip" -OutFile $archive
    }
    if ((Get-FileHash $archive).Hash -ne $digest) { throw "Unexpected Studio package hash for $name" }
    $zip = [IO.Compression.ZipFile]::OpenRead($archive)
    try {
        foreach ($entry in $zip.Entries) {
            $relative = $entry.FullName.Replace('\','/')
            if ($relative -notmatch $pattern) { continue }
            $path = Join-Path $root $directory $relative
            if ((Test-Path -LiteralPath $path) -and (Get-Item -LiteralPath $path).Length -eq $entry.Length) {
                $stream = $entry.Open()
                try {
                    if ((Get-FileHash -InputStream $stream).Hash -eq (Get-FileHash -LiteralPath $path).Hash) { continue }
                } finally { $stream.Dispose() }
            }
            New-Item -ItemType Directory -Force -Path (Split-Path $path) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $path, $true)
        }
    } finally { $zip.Dispose() }
}

Install-RenderPackage content-fonts 21f2759a5148c427118911ae402be2a2def56f29bedbd33ace3ed2ed714422fb 'content/fonts' '^(families/)?[\w.-]+\.(json|ttf|otf)$'
Install-RenderPackage content-textures2 9ee8b87863cdf22aa83cbb7410b5762720faf24afac78be37fc72f52a335bdff 'content/textures' '^ui/(Scroll|TopBar)/[\w.@-]+\.png$'
Install-RenderPackage extracontent-luapackages b87aaf09c549bd35ec7d49e3771fbd4c89a6ff00286d2713870d39df1f17e75b 'ExtraContent/LuaPackages' '^Packages/_Index/BuilderIcons/BuilderIcons/(Font/)?[\w.-]+\.(json|ttf)$'

$env:RUR_ROBLOX_CONTENT = Join-Path $root 'content'
if ($env:GITHUB_ENV) { "RUR_ROBLOX_CONTENT=$env:RUR_ROBLOX_CONTENT" >> $env:GITHUB_ENV }
