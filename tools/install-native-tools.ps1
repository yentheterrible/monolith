$ErrorActionPreference = 'Stop'
$directory = Join-Path (Split-Path $PSScriptRoot -Parent) '.dev-tools'
$rendererDirectory = Join-Path $PSScriptRoot 'roblox-ui-renderer'
$releases = @(
    @{ Name = 'luau'; Url = 'https://github.com/luau-lang/luau/releases/download/0.749/luau-windows.zip'; Hash = '69801e99955eb93a9cb01c74d6deb6ab289f80d61fe53a46c2d09abb75a17327'; Binary = 'luau-compile.exe' }
    @{ Name = 'luau-lsp'; Url = 'https://github.com/JohnnyMorganz/luau-lsp/releases/download/1.70.1/luau-lsp-win64.zip'; Hash = '64225b9738102a30de6ee09fb28e5a3827edc402ecf2a6364af570312468159f'; Binary = 'luau-lsp.exe' }
    @{ Name = 'stylua'; Url = 'https://github.com/JohnnyMorganz/StyLua/releases/download/v2.6.0/stylua-windows-x86_64.zip'; Hash = 'fd13b4014e3b779c244bbc03f2c282e357f15bc526de6a6fa5ecbc447538313c'; Binary = 'stylua.exe' }
    @{ Name = 'selene'; Url = 'https://github.com/Kampfkarren/selene/releases/download/0.33.0/selene-0.33.0-windows.zip'; Hash = '6f8f04a0958bc2a68ba7c2498db38395f31621c871d9a39a34d3d864e6b12795'; Binary = 'selene.exe' }
    @{ Name = 'ree'; Url = 'https://github.com/Anime-Vanguards/roblox-engine-emulator/releases/download/v0.21.0/ree-0.21.0-windows-x86_64.zip'; Hash = '22e87b0873b6d8dc1d24670021eddbc2f3740ca399caeec6252a77e77fedd102'; Binary = 'ree.exe' }
    @{ Name = 'rojo'; Url = 'https://github.com/rojo-rbx/rojo/releases/download/v7.6.1/rojo-7.6.1-windows-x86_64.zip'; Hash = 'e1c9a78193c609720f3afb38057d3909ed483ecbf5e9e3541313ba0dcbc4f1f8'; Binary = 'rojo.exe' }
)

foreach ($release in $releases) {
    $destination = Join-Path $directory $release.Name
    $binary = Join-Path $destination $release.Binary
    $stamp = Join-Path $destination '.windows-release'
    if ((Test-Path $binary) -and (Test-Path $stamp) -and
        (Get-Content $stamp -Raw).Trim() -eq "$($release.Hash) $((Get-FileHash $binary).Hash)") { continue }
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    $archive = Join-Path $destination 'release.zip'
    Invoke-WebRequest -UseBasicParsing -Uri $release.Url -OutFile $archive
    if ((Get-FileHash $archive).Hash -ne $release.Hash) { throw "Archive checksum mismatch for $($release.Name)" }
    Expand-Archive -LiteralPath $archive -DestinationPath $destination -Force
    "$($release.Hash) $((Get-FileHash $binary).Hash)" | Set-Content $stamp
    Remove-Item -LiteralPath $archive
}

$definitions = Join-Path $directory 'roblox.d.luau'
$definitionsHash = '2857efa8245485f8c25c19c018ee1ef9b46afab4efd2ea70fc3257cd3faf7080'
if (!(Test-Path $definitions) -or (Get-FileHash $definitions).Hash -ne $definitionsHash) {
    Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.70.1/scripts/globalTypes.d.luau' -OutFile $definitions
    if ((Get-FileHash $definitions).Hash -ne $definitionsHash) { throw 'Roblox definitions checksum mismatch' }
}

$renderer = Join-Path $rendererDirectory 'rur-native.exe'
$rendererHash = 'A0A69D5F884502E34FC532F296B2C80DB78D0FAE58F9B3ECAA38380836C1E88C'
if (!(Test-Path $renderer) -or (Get-FileHash -LiteralPath $renderer).Hash -ne $rendererHash) {
    $archive = Join-Path $directory 'rur-0.21.0.zip'
    $expanded = Join-Path $directory 'rur-0.21.0'
    Invoke-WebRequest -UseBasicParsing -Uri 'https://github.com/Anime-Vanguards/roblox-ui-renderer/releases/download/v0.21.0/rur-native-0.21.0-windows-x86_64.zip' -OutFile $archive
    if ((Get-FileHash -LiteralPath $archive).Hash -ne '9D65C15CE3137D898AE8FD436EBC9D3451BBE31C02345EFF84C61B5C6F083AAE') {
        throw 'Roblox UI renderer archive checksum mismatch'
    }
    Expand-Archive -LiteralPath $archive -DestinationPath $expanded -Force
    $binary = Join-Path $expanded 'rur-native.exe'
    if ((Get-FileHash -LiteralPath $binary).Hash -ne $rendererHash) {
        throw 'Roblox UI renderer executable checksum mismatch'
    }
    Copy-Item -LiteralPath $binary -Destination $renderer -Force
    Remove-Item -LiteralPath $archive
}
