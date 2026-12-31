# Monolith

A standalone Luau UI library for Roblox client environments, inspired by macOS and Raycast. It has reusable controls, resizable windows, themes and responsive navigation.

[Documentation](https://monolith.yentheterrible.workers.dev/docs/) · [Gallery](https://monolith.yentheterrible.workers.dev/docs/gallery/) · [Changelog](CHANGELOG.md)

![Monolith Hub](docs/previews/Monolith-Hub.png)

Monolith is still in development (`0.1.0-dev`). The API may change, and testing on real devices is incomplete.

## Getting started

Monolith's public entry point is the [standalone bundle](dist/Monolith.luau). It targets standalone, executor-hosted Luau clients that provide `loadstring` and the Roblox client APIs. Compatibility with individual hosts has not been verified. The Studio/Rojo project is a development fixture, not the public installation method.

Pass the reviewed contents of `dist/Monolith.luau` as `bundleSource` in your existing host. Use a pinned revision rather than automatically executing a changing remote file. See the [installation guide](https://monolith.yentheterrible.workers.dev/docs/installation/).

```lua
local Players = game:GetService("Players")
local Monolith = assert(loadstring(bundleSource))()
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

The [quick start](https://monolith.yentheterrible.workers.dev/docs/quick-start/) and [component reference](https://monolith.yentheterrible.workers.dev/docs/controls/) cover the rest of the API.

## Component library

See the [component reference](https://monolith.yentheterrible.workers.dev/docs/controls/) for controls, selectors, charts and data views, and the [window reference](https://monolith.yentheterrible.workers.dev/docs/windows/) for lifecycle and geometry.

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

The implementation is in `src/`. The standalone build is generated from that source. The Rojo project and Studio fixtures are retained for development and client testing.

```sh
node tools/bundle.mjs
node tools/bundle.mjs --check
```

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
