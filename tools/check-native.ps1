param([switch]$StrictTypes, [switch]$SceneOnly)

$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $cache = '.dev-tools'
    $suffix = if ($IsLinux) { '' } else { '.exe' }
    $renderer = if ($IsLinux) { "$cache/rur/rur-native" } else { 'tools/roblox-ui-renderer/rur-native.exe' }
    $definitions = if ($IsLinux) { "$cache/roblox-1.70.1.d.luau" } else { "$cache/roblox.d.luau" }
    $output = Join-Path $cache 'checks'
    New-Item -ItemType Directory -Path $output -Force | Out-Null
    $source = @('src', 'examples', 'tests')

    Write-Host 'Distribution consistency'
    node tools/bundle.mjs --check
    if ($LASTEXITCODE) { throw 'Distribution artifacts are stale' }

    Write-Host 'StyLua formatting'
    & "$cache/stylua/stylua$suffix" --check @source
    if ($LASTEXITCODE) { throw 'StyLua check failed' }

    Write-Host 'Selene lint'
    & "$cache/selene/selene$suffix" @source
    if ($LASTEXITCODE) { throw 'Selene check failed' }

    Write-Host 'Luau bytecode compilation'
    $files = @(Get-ChildItem $source -Recurse -Filter '*.luau' | ForEach-Object FullName)
    & "$cache/luau/luau-compile$suffix" --null @files dist/Monolith.luau
    if ($LASTEXITCODE) { throw 'Luau compilation failed' }

    Write-Host 'Roblox engine emulator runtime tests'
    $result = & "$cache/ree/ree$suffix" run --offline --seconds 1 --rojo tests/runtime.project.json --mount ReplicatedStorage/RuntimeStory=tests/runtime.story.luau --harness tests/runtime.harness.luau
    $report = $result | ConvertFrom-Json
    if ($LASTEXITCODE -or $report.status -ne 'ok' -or $report.errors -ne 0 -or $result -notmatch 'SourceAndBundlePassed') {
        throw 'Engine emulator assertions failed'
    }

    foreach ($fixture in @(
        @{ File = 'standard-components'; Marker = 'StandardComponentsPassed'; Seconds = 3 },
        @{ File = 'performance'; Marker = 'PerformancePassed'; Seconds = 5 }
    )) {
        $fixtureResult = & "$cache/ree/ree$suffix" run --offline --seconds $fixture.Seconds --rojo tests/runtime.project.json --harness "tests/$($fixture.File).harness.luau"
        $fixtureReport = $fixtureResult | ConvertFrom-Json
        if ($LASTEXITCODE -or $fixtureReport.status -ne 'ok' -or $fixtureReport.errors -ne 0 -or $fixtureResult -notmatch $fixture.Marker) {
            throw "Runtime fixture failed: $($fixture.File)"
        }
        $fixtureResult | Set-Content -Encoding UTF8 (Join-Path $output "$($fixture.File).json")
    }

    Write-Host 'Roblox UI renderer captures'
    $captures = @(
        @{ Story = 'NativeFoundation'; Size = '1120x760' },
        @{ Story = 'NativeFoundation'; Size = '1024x768' },
        @{ Story = 'NativeShowcase'; Size = '1440x900' },
        @{ Story = 'NativeColorEditor'; Size = '1440x900' },
        @{ Story = 'NativeColorEditor'; Size = '480x720' },
        @{ Story = 'CommandPalette'; Size = '1120x760' },
        @{ Story = 'CommandPalette'; Size = '480x720' },
        @{ Story = 'Notifications'; Size = '1120x760' },
        @{ Story = 'Notifications'; Size = '480x720' },
        @{ Story = 'MobileLauncher'; Size = '480x720' },
        @{ Story = 'MobileLauncher'; Size = '390x844' },
        @{ Story = 'WindowManagement'; Size = '1120x760' },
        @{ Story = 'AdvancedControls'; Size = '1120x760' },
        @{ Story = 'DataControls'; Size = '1120x760' },
        @{ Story = 'DataControls'; Size = '480x720' },
        @{ Story = 'StandardComponents'; Size = '1120x760' },
        @{ Story = 'StandardComponents'; Size = '390x844' },
        @{ Story = 'ContentControls'; Size = '1120x760' },
        @{ Story = 'ContentControls'; Size = '390x844' },
        @{ Story = 'Configuration'; Size = '1120x760' },
        @{ Story = 'Configuration'; Size = '390x844' },
        @{ Story = 'Viewport'; Size = '1120x760'; Name = 'Viewport-Default'; Camera = 'Save' },
        @{ Story = 'Viewport'; Size = '1120x760'; Name = 'Viewport-Orbit'; Camera = 'Changed'; Actions = 'tests/viewport.actions.json' },
        @{ Story = 'AdvancedControls'; Size = '480x720' },
        @{ Story = 'WindowManagement'; Size = '480x720' },
        @{ Story = 'ChartDetails'; Size = '1120x760' },
        @{ Story = 'ChartDetails'; Size = '480x720' },
        @{ Story = 'DropdownOpen'; Size = '480x720' },
        @{ Story = 'LargeDropdown'; Size = '1440x900' },
        @{ Story = 'LargeDropdown'; Size = '390x844' },
        @{ Story = 'LargeDropdown'; Size = '1120x760'; Actions = 'tests/large-dropdown.actions.json'; Selected = 'Project 0987' },
        @{ Story = 'Tooltip'; Size = '1120x760' },
        @{ Story = 'Tooltip'; Size = '320x568' },
        @{ Story = 'ContextMenu'; Size = '1120x760' },
        @{ Story = 'ContextMenu'; Size = '390x844'; Actions = 'tests/context-menu.actions.json'; Selected = 'Duplicate selected' },
        @{ Story = 'SliderInteraction'; Size = '1120x760'; Actions = 'tests/slider.actions.json'; Selected = 'Text size 80' },
        @{ Story = 'SliderInteraction'; Size = '390x844'; Device = 'touch'; Actions = 'tests/slider.actions.json'; Selected = 'Text size 80' },
        @{ Story = 'MobileOverlays'; Size = '480x720' },
        @{ Story = 'NativeColorEditor'; Size = '320x568' },
        @{ Story = 'CommandPalette'; Size = '844x390'; Contained = 'CommandPalette' },
        @{ Story = 'DataControls'; Size = '320x568' }
    )
    foreach ($preset in @('Graphite', 'Midnight', 'Slate', 'OLED', 'HighContrastDark')) {
        $captures += @{ Story = 'ThemePresets'; Size = '1120x760'; Name = "Theme-$preset"; Preset = $preset }
    }
    foreach ($capture in $captures) {
        $name = if ($capture.Name) { $capture.Name } else { "$($capture.Story)-$($capture.Size)" }
        $destination = Join-Path $output $name
        $artifact = if ($SceneOnly) { 'scene.json' } else { 'render.png' }
        $artifactPath = Join-Path $destination $artifact
        if (Test-Path -LiteralPath $artifactPath) { Remove-Item -LiteralPath $artifactPath }
        $renderArgs = @('render', '--offline', '--rojo', 'showcase.project.json', '--story', "examples/$($capture.Story).story.luau", '--dir', $destination, '--viewport', $capture.Size, '--scale', '1')
        if ($SceneOnly) { $renderArgs += '--no-png' }
        if ($capture.Actions) { $renderArgs += @('--actions', $capture.Actions) }
        if ($capture.Device) { $renderArgs += @('--device', $capture.Device) }
        if ($capture.Preset) {
            $controls = Join-Path $output "$name.json"
            [IO.File]::WriteAllText((Join-Path $PWD $controls), (@{ Preset = $capture.Preset } | ConvertTo-Json))
            $renderArgs += @('--controls', $controls)
        }
        $report = & $renderer @renderArgs
        $renderStatus = $LASTEXITCODE
        if ($renderStatus -or !(Test-Path -LiteralPath $artifactPath)) { throw "Render failed for $destination" }
        $report | Set-Content -Encoding UTF8 (Join-Path $destination 'check-output.json')
        if ($capture.Selected -or $capture.Contained -or $capture.Preset -or $capture.Camera) {
            $scene = Get-Content -Raw (Join-Path $destination 'scene.json') | ConvertFrom-Json
        }
        if ($capture.Selected) {
            $open = $scene.nodes | Where-Object { $_.name -eq 'PopupShield' -and $_.visible }
            $selected = $scene.nodes | Where-Object { $_.class -eq 'TextLabel' -and $_.props.text -eq $capture.Selected -and $_.visible }
            if ($open -or !$selected) { throw "Native input replay failed for $destination" }
        }
        if ($capture.Contained) {
            $panel = $scene.nodes | Where-Object { $_.name -eq $capture.Contained -and $_.visible } | Select-Object -First 1
            if (!$panel -or $panel.rect[1] -lt 11.5 -or ($panel.rect[1] + $panel.rect[3]) -gt ($scene.viewport.height - 11.5)) {
                throw "Overlay extends beyond the viewport margins in $destination"
            }
        }
        if ($capture.Preset -and !($scene.nodes | Where-Object { $_.props.text -eq $capture.Preset -and $_.visible })) {
            throw "Incorrect theme rendered for $destination"
        }
        if ($capture.Camera) {
            $viewport = $scene.nodes | Where-Object { $_.name -eq 'ModelViewport' -and $_.visible } | Select-Object -First 1
            $camera = $viewport.viewport.camera.components -join ','
            if (!$camera) { throw "Viewport camera is missing from $destination" }
            if ($capture.Camera -eq 'Save') { $defaultCamera = $camera }
            elseif ($camera -eq $defaultCamera) { throw 'Native viewport orbit and zoom left the camera unchanged' }
        }
    }

    Write-Host 'Luau LSP Roblox-aware type analysis'
    $map = Join-Path $output 'sourcemap.json'
    & "$cache/rojo/rojo$suffix" sourcemap showcase.project.json --output $map
    if ($LASTEXITCODE) { throw 'Rojo sourcemap generation failed' }
    $diagnostics = Join-Path $output 'luau-lsp.log'
    $lsp = (Resolve-Path "$cache/luau-lsp/luau-lsp$suffix").Path
    $analysis = Start-Process -FilePath $lsp -ArgumentList @('analyze', '--formatter', 'gnu', '--definitions', "@roblox=$definitions", '--sourcemap', $map, 'src', 'examples') -RedirectStandardError $diagnostics -RedirectStandardOutput (Join-Path $output 'luau-lsp.stdout.log') -Wait -PassThru
    if ($analysis.ExitCode) {
        if ($StrictTypes) { throw "Luau LSP reported diagnostics. See $diagnostics" }
        Write-Warning "Luau LSP reported diagnostics. See $diagnostics"
    }
}
finally {
    Pop-Location
}
