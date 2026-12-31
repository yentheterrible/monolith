# Monolith

A Luau UI library for Roblox clients, with resizable windows, reusable controls, themes and responsive navigation.

[Documentation](https://monolith.yentheterrible.workers.dev/docs/) · [Gallery](https://monolith.yentheterrible.workers.dev/docs/gallery/) · [Changelog](CHANGELOG.md)

![Monolith Hub](docs/previews/Monolith-Hub.png)

**Status:** `0.1.0-dev`. The API may change, and real-device testing is incomplete.

## Getting started

### Initialize

Load [init.luau](init.luau), the standalone entry point. This loads the current `main` build. Pin a reviewed commit for reproducible versions. Host compatibility has not been verified.

```lua
local Monolith = loadstring(game:HttpGet("https://raw.githubusercontent.com/yentheterrible/monolith/main/init.luau"))()
```

### Create a window

```lua
local Players = game:GetService("Players")
local Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local Window = Monolith.CreateWindow(Parent, {
    Title = "Preferences",
    ThemePreset = "Graphite",
})

local Tab = Window:CreateTab({
    Title = "General",
    Icon = "lucide:settings",
})

local Section = Tab:Section({ Title = "Preferences" })

Section:Toggle({
    Id = "hints",
    Title = "Keyboard hints",
    Default = true,
    Callback = function(Value)
        print("Keyboard hints:", Value)
    end,
})
```

See the [installation guide](https://monolith.yentheterrible.workers.dev/docs/installation/), [quick start](https://monolith.yentheterrible.workers.dev/docs/quick-start/), [component reference](https://monolith.yentheterrible.workers.dev/docs/controls/) and [window reference](https://monolith.yentheterrible.workers.dev/docs/windows/) for more examples and API details.

## Examples

![Encore](docs/previews/Encore.png)

- [App showcases](examples/Applications.story.luau)
- [Window management](examples/WindowManagement.story.luau)
- [Standard components](examples/StandardComponents.story.luau)
- [Advanced controls](examples/AdvancedControls.story.luau)
- [Data controls](examples/DataControls.story.luau)
- [Mobile launcher](examples/MobileLauncher.story.luau)

More screenshots are in the [showcase gallery](docs/showcase.md).

## Development

The source is in `src/`. Generate and verify both standalone builds (`init.luau` and `dist/Monolith.luau`):

```sh
node tools/bundle.mjs
node tools/bundle.mjs --check
```

The Studio and Rojo fixtures are used for development and testing.

See the [Windows](docs/native-development.md) and [Linux](docs/cloud-development.md) setup guides for the native renderer and runtime checks.

- [Controls and overlays](docs/controls-and-overlays.md)
- [Navigation and appearance](docs/navigation-and-appearance.md)
- [Icons and custom catalogs](docs/icons.md)
- [Benchmarks](docs/benchmarks.md)
- [Release verification](docs/release-verification.md)

Offline runtime and native visual checks have passed for the development build. Roblox client performance, touch behavior and asset delivery still need further testing.

## Credits

Design references: macOS and [Raycast](https://www.raycast.com/).

Icon mappings from [Footagesus/Icons](https://github.com/Footagesus/Icons), with artwork from Lucide, 480 Design, Gravity UI and Eusha. See [third-party notices](licenses/) for details.

The library's own release license has not been finalized.
