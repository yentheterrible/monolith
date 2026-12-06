<div align="center">

# Monolith

A modern Luau UI library inspired by Raycast and macOS.

![Preview](docs/previews/NativePlainWindow.png)

</div>

## Getting started

For compatible client environments with HTTP loading and `loadstring` support:

```lua
local Monolith = loadstring(game:HttpGet("https://raw.githubusercontent.com/yentheterrible/monolith/main/dist/Monolith.luau"))()

local Window = Monolith.CreateWindow(
    game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"),
    {
        Title = "Monolith",
        Subtitle = "Preferences"
    }
)

local Tab = Window:CreateTab({
    Title = "General",
    Icon = "lucide:settings"
})

local Section = Tab:Section({
    Title = "Settings"
})

Section:Toggle({
    Title = "Enable",
    Default = false,
    Callback = function(Value)
        print(Value)
    end
})
```

## Features

- Customizable windows and materials
- Nested tabs and sections
- Interactive controls
- RGB, HSV and HEX color picker
- Configuration profiles
- Custom icon packs
- Standalone Luau distribution

## Icons

Monolith includes mappings for Lucide, Solar, Gravity UI and Craft, alongside SF-style aliases.

See [icon support](docs/icons.md) for more information and attribution.

## Documentation

Coming soon.

## Status

Currently in development. Compatibility and features may change.

## Credits

- Raycast and macOS for design inspiration.
- [Footagesus](https://github.com/Footagesus/Icons) for icon mappings.
- The respective icon pack authors.

Third-party notices are available in [licenses](licenses/).

## Development branch: command palette and notifications

```lua
Window.CommandPalette:Register({
    Id = "refresh",
    Title = "Refresh",
    Callback = function()
        print("Refreshed")
    end
})
Window.CommandPalette:Open()
Window:Notify({ Title = "Ready", Kind = "Success", Duration = 4 })
```

Registered value controls with IDs are searchable by default. Set `Searchable = false` to exclude one. `SearchKeywords` adds optional search terms. The palette supports programmatic favorites, recent-use ordering, keyboard selection and navigation to settings. Notifications support a three-item stack, a bounded queue, manual dismissal, progress, one optional action and in-memory history. Set `Duration = 0` for a persistent notification. These APIs are under development and require native runtime verification. The bundled artifacts have been rebuilt from all source modules. Render `examples/CommandPalette.story.luau` and `examples/Notifications.story.luau` using the native development tools.
