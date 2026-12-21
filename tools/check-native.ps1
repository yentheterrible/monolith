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
    $result = & "$cache/ree/ree$suffix" run --offline --seconds 3 --rojo tests/runtime.project.json --mount ReplicatedStorage/RuntimeStory=tests/runtime.story.luau --harness tests/runtime.harness.luau
    $report = $result | ConvertFrom-Json
    if ($LASTEXITCODE -or $report.status -ne 'ok' -or $report.errors -ne 0 -or $result -notmatch 'SourceAndBundlePassed') {
        throw 'Engine emulator assertions failed'
    }

    foreach ($fixture in @(
        @{ File = 'standard-components'; Marker = 'StandardComponentsPassed'; Seconds = 3 },
        @{ File = 'core-experience'; Marker = 'CoreExperiencePassed'; Seconds = 3 },
        @{ File = 'wallpaper'; Marker = 'WallpaperPassed'; Seconds = 2 },
        @{ File = 'navigation-groups'; Marker = 'NavigationGroupsPassed'; Seconds = 2 },
        @{ File = 'framework'; Marker = 'FrameworkPassed'; Seconds = 4 },
        @{ File = 'stability'; Marker = 'StabilityPassed'; Seconds = 63 },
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
        @{ Story = 'SignalDesk'; Name = 'SignalDesk-Portrait'; Size = '320x568'; Device = 'touch'; Play = $true; Strip = 'Source' },
        @{ Story = 'SignalDesk'; Name = 'SignalDesk-Scrolled'; Size = '390x844'; Device = 'touch'; Play = $true; Strip = 'Mute output'; Time = '1.55'; Actions = 'tests/signal-scroll.actions.json' },
        @{ Story = 'SignalDesk'; Name = 'SignalDesk-Seek'; Size = '1000x640'; Selected = '02:15.000'; Time = '1.0'; Actions = 'tests/signal-seek.actions.json' },
        @{ Test = $true; Story = 'FrameworkAudit'; Name = 'Audit-Wide'; Size = '1080x580' },
        @{ Test = $true; Story = 'FrameworkAudit'; Name = 'Audit-Stack'; Size = '820x820'; Controls = @{ Narrow = $true; Bundle = $true } },
        @{ Test = $true; Story = 'FrameworkAudit'; Name = 'Audit-OLED'; Size = '640x420'; Controls = @{ Small = $true; Bundle = $true } },
        @{ Story = 'NativeFoundation'; Size = '1120x760' },
        @{ Story = 'NativeFoundation'; Size = '1024x768' },
        @{ Story = 'NativeFoundation'; Size = '1280x720' },
        @{ Story = 'NativeFoundation'; Size = '1920x1080' },
        @{ Story = 'NativeFoundation'; Size = '2560x1440' },
        @{ Story = 'NotificationResize'; Size = '1280x720'; Selected = 'Profile ready'; Time = '1.05' },
        @{ Story = 'LongDialog'; Size = '1280x720'; Contained = 'Dialog'; Time = '0.5' },
        @{ Story = 'LongDialog'; Size = '844x390'; Name = 'Landscape-Long-Dialog'; Contained = 'Dialog'; DialogScrolled = $true; Time = '1.6'; Play = $true; Device = 'touch'; Actions = 'tests/long-dialog-scroll.actions.json' },
        @{ Story = 'NativeFoundation'; Size = '956x440'; Name = 'iPhone-18-Pro-Max-Appearance'; Device = 'touch'; Play = $true; LandscapeFit = $true },
        @{ Story = 'Applications'; Size = '956x440'; Name = 'iPhone-18-Pro-Max-Hub'; Controls = @{ Application = 'Hub'; NativeClient = $true }; Device = 'touch'; Play = $true; LandscapeFit = $true },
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
        @{ Story = 'DropdownClearance'; Size = '320x568'; Test = $true; Device = 'touch'; Play = $true; Time = '1.1' },
        @{ Story = 'LargeDropdown'; Size = '1440x900' },
        @{ Story = 'LargeDropdown'; Size = '390x844' },
        @{ Story = 'LargeDropdown'; Size = '1120x760'; Actions = 'tests/large-dropdown.actions.json'; Selected = 'Project 0987' },
        @{ Story = 'Tooltip'; Size = '1120x760' },
        @{ Story = 'Tooltip'; Size = '320x568' },
        @{ Story = 'ContextMenu'; Size = '1120x760' },
        @{ Story = 'ContextMenu'; Size = '390x844'; Actions = 'tests/context-menu.actions.json'; Selected = 'Duplicate selected' },
        @{ Story = 'SliderInteraction'; Size = '1120x760'; Actions = 'tests/slider.actions.json'; Selected = 'Text size 80' },
        @{ Story = 'MobileOverlays'; Size = '480x720' },
        @{ Story = 'NativeColorEditor'; Size = '320x568' },
        @{ Story = 'CommandPalette'; Size = '844x390'; Contained = 'CommandPalette' },
        @{ Story = 'DataControls'; Size = '320x568' }
    )
    foreach ($variant in @('Source', 'Bundle')) {
        $captures += @{
            Story = 'ModalRestore'; Size = '1120x760'; Name = "ModalRestore-$variant"; Test = $true
            Controls = @{ Bundle = $variant -eq 'Bundle' }; Actions = 'tests/modal-restore.actions.json'; Selected = 'Shortcut restored'
        }
        $captures += @{
            Story = 'GradientPrecision'; Size = '900x620'; Name = "GradientPrecision-$variant"; Test = $true; Time = '1.2'
            Controls = @{ Bundle = $variant -eq 'Bundle' }; Actions = 'tests/gradient-precision.actions.json'; Selected = 'Exact values retained'
        }
        $captures += @{
            Story = 'NotificationFlow'; Size = '960x640'; Name = "NotificationFlow-$variant"; Test = $true; Time = '1.4'
            Controls = @{ Bundle = $variant -eq 'Bundle' }; Selected = 'Sync complete'
        }
        $captures += @{
            Story = 'MaterialMotion'; Size = '960x640'; Name = "MaterialMotion-$variant"; Test = $true
            Controls = @{ Bundle = $variant -eq 'Bundle' }; Actions = 'tests/material-motion.actions.json'; Selected = 'Focus retained'
        }
        $captures += @{
            Story = 'PressRelease'; Size = '960x640'; Name = "PressRelease-$variant"; Test = $true; Time = '2.1'
            Controls = @{ Bundle = $variant -eq 'Bundle' }; Actions = 'tests/press-release.actions.json'; Selected = 'Release verified'
        }
        $captures += @{
            Story = 'NotificationPress'; Size = '844x390'; Name = "NotificationPress-$variant"; Test = $true
            Controls = @{ Bundle = $variant -eq 'Bundle' }; Device = 'touch'; Play = $true; Time = '2.1'
            Actions = 'tests/notification-press.actions.json'; Selected = 'Release verified'
        }
        foreach ($size in @('844x390', '1366x966')) {
            $captures += @{
                Story = 'TouchOverflow'; Size = $size; Name = "TouchOverflow-$variant-$size"; Test = $true
                Controls = @{ Bundle = $variant -eq 'Bundle' }; Device = 'touch'; Play = $true; Time = '1.4'; Selected = 'Overflow verified'
            }
        }
    }
    foreach ($viewport in @('667x375', '844x390', '852x393', '932x430', '1024x768')) {
        $captures += @{
            Story = 'TopbarLauncher'; Size = $viewport; Device = 'touch'; Launcher = $true
            ExpectSidebar = $true
        }
    }
    foreach ($viewport in @('390x844', '320x568')) {
        $captures += @{ Story = 'TopbarLauncher'; Size = $viewport; Device = 'touch'; Play = $true; Portrait = $true; Name = "Portrait-$viewport" }
    }
    $captures += @{
        Story = 'TopbarLauncher'; Size = '320x568'; Device = 'touch'; Play = $true; Portrait = $true
        Name = 'Portrait-Restore'; Controls = @{ Minimized = $true }; Time = '1.3'
        Actions = 'tests/portrait-restore.actions.json'
    }
    foreach ($viewport in @('844x390')) {
        $captures += @{
            Story = 'TopbarLauncher'; Size = $viewport; Device = 'touch'; Launcher = $true
            ExpectSidebar = $viewport -eq '844x390'; Resize = 'Baseline'; Name = "Resize-Baseline-$viewport"
        }
    }
    $captures += @(
        @{ Story = 'TopbarLauncher'; Size = '844x390'; Device = 'touch'; Launcher = $true; ExpectSidebar = $true; Resize = 'Width'; Name = 'Resize-Landscape-Width'; Actions = 'tests/mobile-resize-width.actions.json' },
        @{ Story = 'TopbarLauncher'; Size = '844x390'; Device = 'touch'; Launcher = $true; ExpectSidebar = $true; Resize = 'Height'; Name = 'Resize-Landscape-Height'; Actions = 'tests/mobile-resize-height.actions.json' },
        @{ Story = 'TopbarLauncher'; Size = '844x390'; Device = 'touch'; Launcher = $true; ExpectSidebar = $true; Resize = 'Limits'; Name = 'Resize-Landscape-Limits'; Actions = 'tests/mobile-resize-limits.actions.json' }
    )
    $captures += @(
        @{ Story = 'CoreExperience'; Size = '667x375'; Device = 'touch'; Tabs = 'Fit'; ActiveTab = 'About'; Name = 'Tabs-Fit-667x375'; Actions = 'tests/mobile-tabs-fit.actions.json' },
        @{ Story = 'CoreExperience'; Size = '844x390'; Device = 'touch'; Tabs = 'Fit'; ActiveTab = 'About'; Name = 'Tabs-Fit-844x390'; Actions = 'tests/mobile-tabs-fit.actions.json' },
        @{ Story = 'CoreExperience'; Size = '844x390'; Device = 'touch'; Tabs = 'Scroll'; ActiveTab = 'Advanced'; Name = 'Tabs-Overflow-844x390'; Actions = 'tests/mobile-tabs-scroll.actions.json' }
    )

    $captures += @(
        @{ Story = 'Applications'; Size = '1440x900'; Name = 'Monolith-Hub'; Controls = @{ Application = 'Hub' }; AppNode = 'Session'; Grouped = $true },
        @{ Story = 'Applications'; Size = '1120x760'; Name = 'Compact-Hub'; Controls = @{ Application = 'Compact' }; AppNode = 'HorizontalNavigation' },
        @{ Story = 'Applications'; Size = '1120x760'; Name = 'Minimal-Window'; Controls = @{ Application = 'Minimal' }; AppNode = 'ShowHints' },
        @{ Story = 'Applications'; Size = '844x390'; Name = 'Mobile-Hub-Landscape'; Controls = @{ Application = 'Mobile'; NativeClient = $true }; Device = 'touch'; Play = $true; AppNode = 'Display' },
        @{ Story = 'Applications'; Size = '844x390'; Name = 'Mobile-Dense-Landscape'; Controls = @{ Application = 'Mobile'; Page = 'Settings'; NativeClient = $true }; Device = 'touch'; Play = $true; AppNode = 'Settings'; PageSelected = $true; ScrollTarget = 'Accent color'; Actions = 'tests/showcase-content-scroll.actions.json' },
        @{ Story = 'Applications'; Size = '844x390'; Name = 'Landscape-Color'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '667x375'; Name = 'Color-667x375'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '568x320'; Name = 'Color-568x320'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '740x360'; Name = 'Color-740x360'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '430x932'; Name = 'Color-430x932'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '320x568'; Name = 'Color-320x568'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '390x844'; Name = 'Color-390x844'; Controls = @{ Application = 'Mobile'; Overlay = 'Color'; NativeClient = $true }; Device = 'touch'; Play = $true; Contained = 'ColorEditor' },
        @{ Story = 'Applications'; Size = '667x375'; Name = 'Mobile-Horizontal'; Controls = @{ Application = 'Compact'; NativeClient = $true }; Device = 'touch'; Play = $true; AppNode = 'HorizontalNavigation' },
        @{ Story = 'Applications'; Size = '844x390'; Name = 'Hub-Landscape-Scroll'; Controls = @{ Application = 'Hub'; NativeClient = $true }; Device = 'touch'; Play = $true; AppNode = 'Settings'; PageSelected = $true; ScrollTarget = 'Hide window'; Actions = 'tests/showcase-landscape-scroll.actions.json' },
        @{ Story = 'Applications'; Size = '1120x760'; Name = 'Hub-Dialog'; Controls = @{ Application = 'Hub'; Overlay = 'Dialog' }; AppNode = 'Dialog' },
        @{ Story = 'Applications'; Size = '1120x760'; Name = 'Hub-Notification'; Controls = @{ Application = 'Hub'; Overlay = 'Notification' }; AppNode = 'MonolithNotification' },
        @{ Story = 'Applications'; Size = '1440x900'; Name = 'Hub-Configurations'; Controls = @{ Application = 'Hub' }; AppNode = 'MonolithNotification'; Actions = 'tests/showcase-profile.actions.json' }
    )
    foreach ($page in @('Controls', 'Inputs', 'Selection', 'Data', 'Media', 'Feedback', 'Layout')) {
        $captures += @{ Story = 'Applications'; Size = '1200x860'; Name = "Component-$page"; Controls = @{ Application = 'Components'; Page = $page }; AppNode = $page; PageSelected = $true }
    }
    foreach ($pack in @('Lucide', 'Solar', 'Gravity', 'Craft', 'Aliases')) {
        $captures += @{ Story = 'IconProviders'; Size = '1040x720'; Name = "Icons-$pack"; Controls = @{ Pack = $pack }; AppNode = 'Interface symbols'; Pack = $pack }
    }
    $resizeBaselines = @{}
    foreach ($preset in @('Graphite', 'Midnight', 'Slate', 'OLED', 'HighContrastDark', 'Light')) {
        $captures += @{ Story = 'NativeFoundation'; Size = '1120x760'; Name = "Theme-$preset"; Preset = $preset }
    }
    foreach ($capture in $captures) {
        $name = if ($capture.Name) { $capture.Name } else { "$($capture.Story)-$($capture.Size)" }
        $destination = Join-Path $output $name
        $project = if ($capture.Test) { 'tests/runtime.project.json' } else { 'showcase.project.json' }
        $folder = if ($capture.Test) { 'tests' } else { 'examples' }
        $renderArgs = @('render', '--offline', '--rojo', $project, '--story', "$folder/$($capture.Story).story.luau", '--dir', $destination, '--viewport', $capture.Size, '--scale', '1')
        if ($SceneOnly) { $renderArgs += '--no-png' }
        if ($capture.Actions) { $renderArgs += @('--actions', $capture.Actions) }
        if ($capture.ScrollTarget) { $renderArgs += @('--time', '4.5') }
        if ($capture.Time) { $renderArgs += @('--time', $capture.Time) }
        if ($capture.Device) { $renderArgs += @('--device', $capture.Device) }
        if ($capture.Launcher) {
            $controls = Join-Path $output 'landscape-launcher-controls.json'
            $preview = if ($capture.Resize) { '{"PreviewDropdown":false}' } else { '{"PreviewDropdown":true}' }
            [IO.File]::WriteAllText((Join-Path $PWD $controls), $preview)
            $renderArgs += @('--mode', 'play', '--topbar-inset', '58', '--all-layers', '1', '--controls', $controls)
        }
        if ($capture.Tabs) {
            $controls = Join-Path $output "$name.json"
            [IO.File]::WriteAllText((Join-Path $PWD $controls), (@{
                NativeClient = $true; ExtraTabs = $capture.Tabs -eq 'Scroll'
            } | ConvertTo-Json))
            $renderArgs += @('--mode', 'play', '--topbar-inset', '58', '--all-layers', '1', '--controls', $controls)
        }
        if ($capture.Play) { $renderArgs += @('--mode', 'play', '--topbar-inset', '58', '--all-layers', '1') }
        if ($capture.Controls) {
            $controls = Join-Path $output "$name.json"
            [IO.File]::WriteAllText((Join-Path $PWD $controls), ($capture.Controls | ConvertTo-Json))
            $renderArgs += @('--controls', $controls)
        }
        if ($capture.Preset) {
            $controls = Join-Path $output "$name.json"
            [IO.File]::WriteAllText((Join-Path $PWD $controls), (@{ Preset = $capture.Preset } | ConvertTo-Json))
            $renderArgs += @('--controls', $controls)
        }
        $report = & $renderer @renderArgs
        $renderStatus = $LASTEXITCODE
        $artifact = if ($SceneOnly) { 'scene.json' } else { 'render.png' }
        if (Test-Path $destination) {
            $report | Set-Content -Encoding UTF8 (Join-Path $destination 'check-output.json')
        }
        $summary = $report | ConvertFrom-Json
        $scenePath = Join-Path $destination 'scene.json'
        $scene = if (Test-Path $scenePath) { Get-Content -Raw $scenePath | ConvertFrom-Json }
        if ($scene.diagnostics.unavailableFonts.Count) {
            $missing = $scene.diagnostics.unavailableFonts -join ', '
            throw "Missing Studio fonts in $destination ($missing). Run ./tools/install-render-assets.ps1 in this PowerShell session."
        }
        if ($renderStatus -or $summary.status -ne 'ok' -or $summary.renderErrors.Count -or !$scene -or !(Test-Path (Join-Path $destination $artifact))) {
            throw "Render failed for $destination. See renderer output and check-output.json. $($summary.renderErrors -join ', ')"
        }
        if ($capture.Story -eq 'FrameworkAudit') {
            $frame = $scene.nodes | Where-Object { $_.name -eq 'MonolithWindow' -and $_.visible } | Select-Object -First 1
            if (!$frame) { throw "Missing window in $destination" }
            if ($capture.Controls.Small) {
                if ($frame.rect[2] -ne 432) { throw "Unexpected compact width in $destination" }
            } else {
                $panes = @($scene.nodes | Where-Object { $_.name -eq 'CustomContent' -and $_.visible })
                if ($panes.Count -ne 2) { throw "Missing group panes in $destination" }
                $a, $b = $panes[0].rect, $panes[1].rect
                if ($capture.Controls.Narrow) {
                    if ($b[1] -lt ($a[1]+$a[3]) -or $a[2] -ne $b[2]) { throw 'Narrow columns did not stack' }
                } elseif ($a[1] -ne $b[1] -or [math]::Abs($a[2]-2*$b[2]) -gt 2 -or $b[0] -lt ($a[0]+$a[2])) {
                    throw 'Weighted group wrapped or overlapped'
                }
            }
        }
        if ($capture.Story -eq 'ChartDetails') {
            $rail = $scene.nodes | Where-Object { $_.visible -and $_.name -eq 'WindowSidebar' }
            $plots = @($scene.nodes | Where-Object { $_.visible -and $_.name -eq 'ChartDrawing' })
            if ($rail -or $plots.Count -ne 2) { throw "Expected two charts without a sidebar in $destination" }
        }
        if ($capture.LandscapeFit) {
            $window = $scene.nodes | Where-Object { $_.name -eq 'MonolithWindow' -and $_.visible } | Select-Object -First 1
            $sidebar = $scene.nodes | Where-Object { $_.name -eq 'WindowSidebar' -and $_.visible } | Select-Object -First 1
            $rect = $window.rect
            if (!$window -or !$sidebar -or $rect[1] -lt 70 -or $rect[3] -lt 330 -or ($rect[1] + $rect[3]) -gt ($scene.viewport.height - 12)) {
                throw "Expected a taller landscape window below the top bar with a visible sidebar in $destination"
            }
            if ([math]::Abs($sidebar.rect[0] - $rect[0] - 8) -gt 1 -or [math]::Abs($sidebar.rect[1] - $rect[1] - 8) -gt 1) {
                throw "Expected the original sidebar inset in $destination"
            }
        }
        if ($capture.Strip) {
            $page = $scene.nodes | Where-Object { $_.visible -and $_.class -eq 'ScrollingFrame' -and $_.name -eq 'Signal desk' }
            $row = $scene.nodes | Where-Object { $_.visible -and $_.name -eq $capture.Strip -and $_.class -eq 'Frame' } | Select-Object -First 1
            if (!$page -or !$row -or $row.rect[1] -lt $page.rect[1] -or
                $row.rect[1] + $row.rect[3] -gt $page.rect[1] + $page.rect[3] + 1) {
                throw "Signal Desk row $($capture.Strip) clipped in $destination"
            }
        }
        if ($capture.Portrait) {
            $dimensions = $capture.Size -split 'x'
            foreach ($id in @('MonolithWindow', 'MonolithLauncher', 'ToggleNavigation', 'Workspace name')) {
                $item = $scene.nodes | Where-Object { $_.visible -and ($_.name -eq $id -or $_.props.text -eq $id) } | Select-Object -First 1
                if (!$item) { throw "Missing $id in $destination" }
                $x, $y, $w, $h = $item.rect
                $top = if ($id -eq 'MonolithLauncher') { 0 } else { 58 }
                $bottom = if ($id -eq 'MonolithLauncher') { 58 } else { [int]$dimensions[1] }
                if ($w -le 0 -or $h -le 0 -or $x -lt 0 -or $y -lt $top -or
                    $x + $w -gt [int]$dimensions[0] -or $y + $h -gt $bottom) {
                    throw "$id outside usable bounds in $destination"
                }
                if ($id -in @('ToggleNavigation','MonolithLauncher') -and ($w -lt 44 -or $h -lt 44)) {
                    throw "Small portrait touch target for $id in $destination"
                }
            }
        }
        if ($capture.DialogScrolled) {
            $body = $scene.nodes | Where-Object { $_.name -eq 'DialogDescriptionScroll' -and $_.visible }
            if (!$body) { throw "Missing scrolling dialog description in $destination" }
            $offset = $body.scroll.canvasPosition[1]
            $end = $body.scroll.canvas[3] - $body.scroll.window[3]
            Write-Host "Landscape dialog scroll offset $offset of $end px"
            if ($offset -le 0 -or [math]::Abs($end - $offset) -gt 1) {
                throw "Touch scrolling did not reach the end of the dialog body in $destination"
            }
            $dialog = $scene.nodes | Where-Object { $_.name -eq 'Dialog' -and $_.visible }
            foreach ($action in @('Cancel', 'Apply')) {
                $button = $scene.nodes | Where-Object { $_.path -like "*.Dialog.$action" -and $_.class -eq 'TextButton' -and $_.visible }
                if (!$button -or $button.rect[2] -le 0 -or $button.rect[3] -le 0 -or
                    $button.rect[1] -lt ($body.rect[1] + $body.rect[3]) -or
                    $button.rect[0] -lt $dialog.rect[0] -or
                    ($button.rect[0] + $button.rect[2]) -gt ($dialog.rect[0] + $dialog.rect[2]) -or
                    ($button.rect[1] + $button.rect[3]) -gt ($dialog.rect[1] + $dialog.rect[3])) {
                    throw "Dialog action $action is missing or clipped in $destination"
                }
            }
        }
        if ($capture.Launcher) {
            $sidebar = $scene.nodes | Where-Object { $_.name -eq 'WindowSidebar' -and $_.visible }
            $window = $scene.nodes | Where-Object { $_.name -eq 'MonolithWindow' -and $_.visible } | Select-Object -First 1
            $launcher = $scene.nodes | Where-Object { $_.name -eq 'MonolithLauncher' -and $_.visible } | Select-Object -First 1
            $stone = $scene.nodes | Where-Object { $_.name -eq 'LauncherStone' -and $_.visible } | Select-Object -First 1
            if (!$window -or !$launcher -or !$stone -or [bool]$sidebar -ne $capture.ExpectSidebar) {
                throw "Incorrect navigation or launcher for $destination"
            }
            $button, $icon = $launcher.rect, $stone.rect
            if ($launcher.props.text -or [math]::Abs(($button[0] + $button[2] / 2) - ($icon[0] + $icon[2] / 2)) -gt 1 -or
                [math]::Abs(($button[1] + $button[3] / 2) - ($icon[1] + $icon[3] / 2)) -gt 1) {
                throw "Expected one centered logo and no launcher text in $destination"
            }
        }
        if ($capture.Resize) {
            $grip = $scene.nodes | Where-Object { $_.name -eq 'WindowResizeGrip' -and $_.visible } | Select-Object -First 1
            if (!$grip -or $grip.rect[2] -lt 43 -or $grip.rect[3] -lt 43) {
                throw "Expected a visible touch resize grip in $destination"
            }
            $rect = $window.rect
            if ($capture.Resize -eq 'Baseline') {
                $resizeBaselines[$capture.Size] = $rect
                if ($rect[2] -gt $scene.viewport.width * 0.89 -or $rect[3] -gt ($scene.viewport.height - 58) * 0.81) {
                    throw "Expected a compact mobile default in $destination"
                }
            } else {
                $original = $resizeBaselines[$capture.Size]
                $widthChange = $rect[2] - $original[2]
                $heightChange = $rect[3] - $original[3]
                if ([math]::Abs($rect[0] - $original[0]) -gt 1 -or [math]::Abs($rect[1] - $original[1]) -gt 1) {
                    throw "The resize moved the window's top-left corner in $destination"
                }
                if (($capture.Resize -eq 'Width' -and ([math]::Abs($widthChange + 80) -gt 1 -or [math]::Abs($heightChange) -gt 1)) -or
                    ($capture.Resize -eq 'Height' -and ([math]::Abs($heightChange + 48) -gt 1 -or [math]::Abs($widthChange) -gt 1)) -or
                    ($capture.Resize -eq 'Limits' -and ([math]::Abs($rect[2] - 560) -gt 1 -or [math]::Abs($rect[3] - 245) -gt 1))) {
                    throw "Touch resize dimensions did not match the replay in $destination"
                }
            }
        }
        if ($capture.Tabs) {
            $nav = $scene.nodes | Where-Object { $_.name -eq 'SidebarNavigation' -and $_.visible } | Select-Object -First 1
            $active = $scene.nodes | Where-Object { $_.name -eq $capture.ActiveTab -and $_.visible -and $_.class -eq 'ScrollingFrame' }
            if (!$nav -or !$active) { throw "Expected selectable sidebar tabs in $destination" }
            $buttons = @($scene.nodes | Where-Object {
                $_.path -like '*.SidebarNavigation.*' -and $_.visible -and $_.class -eq 'TextButton'
            })
            $required = if ($capture.Tabs -eq 'Fit') { $buttons } else { $buttons | Where-Object name -eq $capture.ActiveTab }
            if (($capture.Tabs -eq 'Fit' -and $buttons.Count -ne 5) -or !$required) {
                throw "Expected all requested tabs in $destination"
            }
            foreach ($tab in $required) {
                if ($tab.rect[1] -lt $nav.rect[1] - 1 -or ($tab.rect[1] + $tab.rect[3]) -gt ($nav.rect[1] + $nav.rect[3] + 1)) {
                    throw "Sidebar tab $($tab.name) is clipped in $destination"
                }
            }
        }
        if ($capture.AppNode) {
            if (!($scene.nodes | Where-Object { $_.name -eq $capture.AppNode -and $_.visible -and (!$capture.PageSelected -or $_.class -eq 'ScrollingFrame') })) {
                throw "Missing showcase content $($capture.AppNode) in $destination"
            }
            if ($capture.Grouped -and !($scene.nodes | Where-Object { $_.name -eq 'Game Group' -and $_.visible })) {
                throw "Expected grouped navigation in $destination"
            }
            if ($capture.ScrollTarget) {
                $page = $scene.nodes | Where-Object { $_.name -eq $capture.AppNode -and $_.visible -and $_.class -eq 'ScrollingFrame' } | Select-Object -First 1
                $row = $scene.nodes | Where-Object { $_.name -eq $capture.ScrollTarget -and $_.visible -and $_.class -eq 'Frame' } | Select-Object -First 1
                if (!$row -or $row.rect[1] -lt $page.rect[1] - 1 -or ($row.rect[1] + $row.rect[3]) -gt ($page.rect[1] + $page.rect[3] + 1)) {
                    throw "Did not scroll the last row into view in $destination"
                }
            }
            if ($capture.Pack) {
                $assetNodes = @($scene.nodes | Where-Object { $_.class -eq 'ImageLabel' -and $_.path -like '*Interface symbols*' -and $_.image.uri -like 'rbxassetid://*' })
                if ($assetNodes.Count -lt 3 -or ($capture.Pack -eq 'Craft' -and !($assetNodes | Where-Object { $_.image.rectSize[0] -gt 0 }))) {
                    throw "Expected catalog mappings and atlas metadata in $destination"
                }
            }
        }
        if ($capture.Selected) {
            $open = $scene.nodes | Where-Object { $_.name -eq 'PopupShield' -and $_.visible }
            $selected = $scene.nodes | Where-Object { $_.class -eq 'TextLabel' -and $_.props.text -eq $capture.Selected -and $_.visible }
            if ($open -or !$selected) { throw "Native input replay failed for $destination" }
        }
        if ($capture.Contained) {
            $panel = $scene.nodes | Where-Object { $_.name -eq $capture.Contained -and $_.visible } | Select-Object -First 1
            $margin = if ($capture.Contained -eq 'ColorEditor') { 7.5 } else { 11.5 }
            $top = if ($capture.Play) { 58 + $margin } else { $margin }
            if (!$panel -or $panel.rect[0] -lt $margin -or
                ($panel.rect[0] + $panel.rect[2]) -gt ($scene.viewport.width - $margin) -or
                $panel.rect[1] -lt $top -or ($panel.rect[1] + $panel.rect[3]) -gt ($scene.viewport.height - $margin)) {
                throw "Overlay extends beyond the viewport margins in $destination"
            }
        }
        if ($capture.Contained -eq 'ColorEditor' -and $capture.Play) {
            foreach ($track in @('HueTrack', 'TransparencyTrack')) {
                $bar = $scene.nodes | Where-Object { $_.name -eq $track -and $_.visible } | Select-Object -First 1
                if (!$bar -or $bar.rect[3] -lt 43.99 -or ($scene.viewport.width -eq 320 -and $bar.rect[2] -lt 279.99)) {
                    throw "Short or missing $track in $destination"
                }
            }
            $channels = @($scene.nodes | Where-Object { $_.visible -and $_.class -eq 'TextBox' -and $_.name -cin @('R','G','B','H','S','V') } | Sort-Object { $_.rect[0] })
            if ($channels.Count -ne 6) { throw "Missing color channels in $destination" }
            $well = $scene.nodes | Where-Object { $_.visible -and $_.name -eq 'SaturationAndBrightness' } | Select-Object -First 1
            if ($capture.Size -eq '568x320' -and (!$well -or $well.rect[2] -lt 174 -or $well.rect[3] -lt 72)) {
                throw "Compact landscape color well is too small in $destination"
            }
            $cursor = $scene.nodes | Where-Object { $_.visible -and $_.name -eq 'ColorCursor' } | Select-Object -First 1
            if (!$cursor -or !$well -or $cursor.rect[0] -lt $well.rect[0] -or $cursor.rect[1] -lt $well.rect[1] -or
                ($cursor.rect[0] + $cursor.rect[2]) -gt ($well.rect[0] + $well.rect[2]) -or
                ($cursor.rect[1] + $cursor.rect[3]) -gt ($well.rect[1] + $well.rect[3])) {
                throw "Color cursor missing or outside the color well in $destination"
            }
            $caption = $scene.nodes | Where-Object { $_.visible -and $_.props.text -eq 'Presets' -and $_.path -like '*ColorEditor*' } | Select-Object -First 1
            $edge = $panel.rect[0]
            foreach ($channel in $channels) {
                if (!$caption -or $caption.rect[1] -lt $channel.rect[1] + $channel.rect[3] + 3.99) {
                    throw "Presets caption crowds the channel inputs in $destination"
                }
                if ($channel.rect[2] -lt 43.99 -or $channel.rect[3] -lt 43.99 -or $channel.rect[0] -lt $edge + 3.99) {
                    throw "Undersized or crowded color channels in $destination"
                }
                $edge = $channel.rect[0] + $channel.rect[2]
            }
            if ($edge -gt $panel.rect[0] + $panel.rect[2]) { throw "Color channels overflow in $destination" }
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
    # Film stories have their own Rojo mounts. Extend only the analysis map, so
    # the public gallery doesn't ship FilmKit or depend on generated icon masks.
    $analysisMap = Get-Content -Raw $map | ConvertFrom-Json
    $storage = $analysisMap.children | Where-Object name -eq 'ReplicatedStorage'
    $package = $storage.children | Where-Object name -eq 'Monolith'
    $icons = $package.children | Where-Object name -eq 'Icons'
    $storage.children += @(
        @{ name = 'FilmKit'; className = 'ModuleScript'; filePaths = @('examples/film/Kit.luau') }
        @{ name = 'FilmIcons'; className = 'Folder'; children = @($icons.children | Where-Object { $_.name -in 'Raster', 'Masks' }) }
    )
    $analysisMap | ConvertTo-Json -Depth 64 -Compress | Set-Content -Encoding utf8 $map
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
