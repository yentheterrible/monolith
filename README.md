<div align="center">

# Monolith

A modern Luau UI library inspired by Raycast and macOS.

![Preview](docs/previews/NativePlainWindow.png)

</div>

## Getting started

Monolith is distributed as a standalone Luau script. No Roblox Studio model import is required. In a compatible, authorized client environment with HTTP loading and `loadstring` support, load and initialize the library as follows:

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

The standalone entry point is [`dist/Monolith.luau`](dist/Monolith.luau). Build or verify it with `node tools/bundle.mjs` or `node tools/bundle.mjs --check`. Optional local Studio testing artifacts are generated only with `--studio` and are not distributed on main.

## Status

Currently in development. Compatibility and features may change.

## Credits

- Raycast and macOS for design inspiration.
- [Footagesus](https://github.com/Footagesus/Icons) for icon mappings.
- The respective icon pack authors.

Third-party notices are available in [licenses](licenses/).

## Command palette and notifications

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

Registered value controls with IDs are searchable by default. Set `Searchable = false` to exclude one. `SearchKeywords` adds optional search terms. The palette supports programmatic favorites, recent-use ordering, keyboard selection and navigation to settings. Notifications support a three-item stack, a bounded queue, manual dismissal, progress, one optional action and in-memory history. Set `Duration = 0` for a persistent notification. These APIs are under development and require native runtime verification. The standalone Luau bundle has been rebuilt from all source modules. Render `examples/CommandPalette.story.luau` and `examples/Notifications.story.luau` using the native development tools.

## Window customization

```lua
local window = Monolith.CreateWindow(parent, {
    Title = "Preferences",
    Logo = "lucide:settings",
    CloseBehavior = "Hide",
    MobileLauncher = {
        Mode = "Auto",
        Size = 48,
        ShowWhenOpen = true
    }
})
```

The launcher supports `Auto` (touch-preferred input), `On` and `Off`, configurable position and anchor, optional dragging (`Draggable = true`), and its own icon and tint. It inherits the window logo unless overridden. The ordinary restore control remains available if the launcher is disabled. `window:SetMobileLauncherMode(mode)` changes the mode at runtime. `SetLogo(identifier, color?)` accepts a catalog icon or numeric Roblox image ID; `SetLogo(nil)` restores the built-in mark.

`Minimize()` hides the window and closes overlays; `RestoreWindow()` restores it. `SetMaximized(true/false)` updates geometry. `RequestClose()` honors `CloseBehavior` (`Destroy`, `Hide` or `Callback`); an `OnClose` callback returning false vetoes the close. These changes need native input and rendering verification.

### Custom colors

Pass `Theme = { Accent = Color3.fromHex("A99BEB"), Sidebar = Color3.fromHex("252437") }` when creating a window. Use `window:SetTheme({ Accent = color, Window = color, Sidebar = color, Group = color, Popup = color })` to update supplied colors. `GetTheme()` returns a copy; `ResetTheme()` restores defaults. The supported control accents and role-based surfaces update without replacing the window. Full foreground, typography, theme presets and accessibility theming are still in development.

```lua
Section:ColorPicker({
    Title = "Accent color",
    Default = Window:GetTheme().Accent,
    Callback = function(value)
        Window:SetTheme({ Accent = value.Color })
    end
})
```

### Additional APIs

`Window:UseTheme("Midnight")` selects a preset; `Window:GetThemePresets()` lists available presets. Supply `Localization = { Language = "en", Dictionaries = { en = { title = "Settings" } } }` and use `TitleKey` / `DescriptionKey` on controls. `SetLanguage` updates bound labels. Keybinds accept `Mode = "Press" | "Hold" | "Toggle"` and `Global = true` for window-wide activation; `Window.Keybinds:List()` reports conflicts.

Advanced constructors: `Progress`, `Badge`, `SearchableDropdown`, `MultiSelect`, `GradientEditor`, `LineChart`, `BarChart`. Each has the standard value API. `Window:Dialog({ Title = "Confirm", Description = "Continue?", Actions = { { Id = "ok", Title = "OK" } } })` opens a scoped modal. These additions are pending native regression testing.

Data display constructors: `ListBox`, `DataTable`, `TreeView`, `CodeViewer`, `ImageGallery`, `Spinner` and `EmptyState`. Tables support `SetRows`, `SetQuery` and `Sort`; trees support `SetNodes` and `SetExpanded`. See `examples/DataControls.story.luau` for examples.

Use `ReducedMotion = true` or `Window:SetReducedMotion(true)` to stop loading indicator animation while retaining the indicator. Additional constructors include `Image`, `IconButton` (with `ButtonIcon`) and `ErrorState`. Current version: `Monolith.Version` (0.1.0-dev).
