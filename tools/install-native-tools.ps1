$ErrorActionPreference = 'Stop'
$directory = Join-Path (Split-Path $PSScriptRoot -Parent) '.dev-tools'
$rendererDirectory = Join-Path $PSScriptRoot 'roblox-ui-renderer'
$releases = @(
    @{ Name = 'luau'; Url = 'https://github.com/luau-lang/luau/releases/download/0.749/luau-windows.zip'; Exe = 'luau-compile.exe' }
    @{ Name = 'luau-lsp'; Url = 'https://github.com/JohnnyMorganz/luau-lsp/releases/download/1.70.1/luau-lsp-win64.zip'; Exe = 'luau-lsp.exe' }
    @{ Name = 'stylua'; Url = 'https://github.com/JohnnyMorganz/StyLua/releases/download/v2.6.0/stylua-windows-x86_64.zip'; Exe = 'stylua.exe' }
    @{ Name = 'selene'; Url = 'https://github.com/Kampfkarren/selene/releases/download/0.33.0/selene-0.33.0-windows.zip'; Exe = 'selene.exe' }
    @{ Name = 'ree'; Url = 'https://github.com/Anime-Vanguards/roblox-engine-emulator/releases/download/v0.21.0/ree-0.21.0-windows-x86_64.zip'; Exe = 'ree.exe' }
    @{ Name = 'rojo'; Url = 'https://github.com/rojo-rbx/rojo/releases/download/v7.6.1/rojo-7.6.1-windows-x86_64.zip'; Exe = 'rojo.exe' }
)

foreach ($release in $releases) {
    $destination = Join-Path $directory $release.Name
    if (Test-Path (Join-Path $destination $release.Exe)) { continue }
    New-Item -ItemType Directory -Force -Path $destination | Out-Null
    $archive = Join-Path $destination 'release.zip'
    Invoke-WebRequest -UseBasicParsing -Uri $release.Url -OutFile $archive
    Expand-Archive -LiteralPath $archive -DestinationPath $destination -Force
    Remove-Item -LiteralPath $archive
}

$definitions = Join-Path $directory 'roblox.d.luau'
if (!(Test-Path $definitions)) {
    Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.70.1/scripts/globalTypes.d.luau' -OutFile $definitions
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
