param([switch]$StrictTypes)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $cache = '.dev-tools'
    $output = Join-Path $cache 'checks'
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    $source = @('src', 'examples', 'tests')

    Write-Host 'Distribution consistency'
    node tools/bundle.mjs --check
    if ($LASTEXITCODE) { throw 'Distribution artifacts are stale' }

    Write-Host 'StyLua formatting'
    & "$cache/stylua/stylua.exe" --check @source
    if ($LASTEXITCODE) { throw 'StyLua check failed' }

    Write-Host 'Selene lint'
    & "$cache/selene/selene.exe" @source
    if ($LASTEXITCODE) { throw 'Selene check failed' }

    Write-Host 'Luau bytecode compilation'
    $files = @(Get-ChildItem $source -Recurse -Filter '*.luau' | ForEach-Object FullName)
    & "$cache/luau/luau-compile.exe" --null @files dist/Monolith.luau
    if ($LASTEXITCODE) { throw 'Luau compilation failed' }

    Write-Host 'Roblox engine emulator runtime tests'
    $result = & "$cache/ree/ree.exe" run --offline --seconds 1 --rojo tests/runtime.project.json --mount ReplicatedStorage/RuntimeStory=tests/runtime.story.luau --harness tests/runtime.harness.luau
    $report = $result | ConvertFrom-Json
    if ($LASTEXITCODE -or $report.status -ne 'ok' -or $report.errors -ne 0 -or $result -notmatch 'SourceAndBundlePassed') {
        throw 'Engine emulator assertions failed'
    }

    foreach ($fixture in @(
        @{ File = 'standard-components'; Marker = 'StandardComponentsPassed'; Seconds = 2 },
        @{ File = 'performance'; Marker = 'PerformancePassed'; Seconds = 5 }
    )) {
        $fixtureResult = & "$cache/ree/ree.exe" run --offline --seconds $fixture.Seconds --rojo tests/runtime.project.json --harness "tests/$($fixture.File).harness.luau"
        $fixtureReport = $fixtureResult | ConvertFrom-Json
        if ($LASTEXITCODE -or $fixtureReport.status -ne 'ok' -or $fixtureReport.errors -ne 0 -or $fixtureResult -notmatch $fixture.Marker) {
            throw "Runtime fixture failed: $($fixture.File)"
        }
        $fixtureResult | Set-Content -Encoding UTF8 (Join-Path $output "$($fixture.File).json")
    }

    Write-Host 'Roblox UI renderer captures'
    foreach ($capture in @(
        @{ Story = 'NativeFoundation'; Size = '1120x760' },
        @{ Story = 'NativeShowcase'; Size = '1440x900' },
        @{ Story = 'NativeColorEditor'; Size = '1440x900' },
        @{ Story = 'NativeColorEditor'; Size = '480x720' },
        @{ Story = 'CommandPalette'; Size = '1120x760' },
        @{ Story = 'CommandPalette'; Size = '480x720' },
        @{ Story = 'Notifications'; Size = '1120x760' },
        @{ Story = 'Notifications'; Size = '480x720' },
        @{ Story = 'MobileLauncher'; Size = '480x720' },
        @{ Story = 'WindowManagement'; Size = '1120x760' },
        @{ Story = 'AdvancedControls'; Size = '1120x760' },
        @{ Story = 'DataControls'; Size = '1120x760' },
        @{ Story = 'DataControls'; Size = '480x720' },
        @{ Story = 'AdvancedControls'; Size = '480x720' },
        @{ Story = 'WindowManagement'; Size = '480x720' },
        @{ Story = 'ChartDetails'; Size = '1120x760' },
        @{ Story = 'ChartDetails'; Size = '480x720' },
        @{ Story = 'DropdownOpen'; Size = '480x720' },
        @{ Story = 'MobileOverlays'; Size = '480x720' },
        @{ Story = 'NativeColorEditor'; Size = '320x568' },
        @{ Story = 'CommandPalette'; Size = '844x390' },
        @{ Story = 'DataControls'; Size = '320x568' }
    )) {
        $destination = Join-Path $output "$($capture.Story)-$($capture.Size)"
        & tools/roblox-ui-renderer/rur-native.exe render --offline --rojo showcase.project.json --story "examples/$($capture.Story).story.luau" --dir $destination --viewport $capture.Size --scale 1
        if ($LASTEXITCODE -or !(Test-Path (Join-Path $destination 'render.png'))) { throw "Render failed for $destination" }
    }

    Write-Host 'Luau LSP Roblox-aware type analysis'
    $map = Join-Path $output 'sourcemap.json'
    & "$cache/rojo/rojo.exe" sourcemap showcase.project.json --output $map
    if ($LASTEXITCODE) { throw 'Rojo sourcemap generation failed' }
    $diagnostics = Join-Path $output 'luau-lsp.log'
    $lsp = (Resolve-Path "$cache/luau-lsp/luau-lsp.exe").Path
    $analysis = Start-Process -FilePath $lsp -ArgumentList @('analyze', '--formatter', 'gnu', '--definitions', "@roblox=$cache/roblox.d.luau", '--sourcemap', $map, 'src', 'examples') -WindowStyle Hidden -RedirectStandardError $diagnostics -RedirectStandardOutput (Join-Path $output 'luau-lsp.stdout.log') -Wait -PassThru
    if ($analysis.ExitCode) {
        if ($StrictTypes) { throw "Luau LSP reported diagnostics. See $diagnostics" }
        Write-Warning "Luau LSP reported diagnostics. See $diagnostics"
    }
}
finally {
    Pop-Location
}
