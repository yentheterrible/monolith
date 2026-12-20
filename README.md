<div align="center">

# Monolith

**A Luau UI library.**

Inspired by macOS and Raycast. Built for small settings panels and larger applications.

[![Version](https://img.shields.io/badge/version-0.1.0--dev-313640?style=flat-square&labelColor=17191e)](CHANGELOG.md)
[![Language](https://img.shields.io/badge/language-Luau-313640?style=flat-square&labelColor=17191e)](src)
[![Distribution](https://img.shields.io/badge/distribution-standalone-313640?style=flat-square&labelColor=17191e)](dist/Monolith.luau)
[![Status](https://img.shields.io/badge/status-in%20development-313640?style=flat-square&labelColor=17191e)](docs/release-verification.md)

**[Documentation ↗](https://monolith.yentheterrible.workers.dev/docs/)** · [Getting started](#getting-started) · [Components](#component-library) · [Gallery](https://monolith.yentheterrible.workers.dev/docs/gallery/) · [Changelog](CHANGELOG.md)

<br>

<img src="docs/previews/Monolith-Hub.png" alt="Monolith Hub with session and game settings" width="900">

<sub><a href="docs/showcase.md">Showcase gallery</a> · <a href="docs/previews/Horizon.png">Mobile landscape</a> · <a href="docs/previews/Axiom.png">Light theme</a> · <a href="docs/previews/Obsidian.png">OLED theme</a></sub>

<details>
<summary>All native previews · desktop, mobile, overlays and six themes</summary>

[Monolith · Session and display settings](docs/previews/Monolith-Hub.png) · [Encore · Audio, camera and profile actions](docs/previews/Encore.png) · [Axiom · Party loadout and keybinds](docs/previews/Axiom.png) · [Obsidian · Loadouts, gear tree and inventory](docs/previews/Obsidian.png) · [Nexus · Matchmaking and player colors](docs/previews/Nexus.png) · [Solstice · Session profiles](docs/previews/Solstice.png) · [Drift · Lap times and top speed](docs/previews/Drift.png) · [Vanta · Search, grouped settings and tabs](docs/previews/Vanta.png) · [Compact Hub · Horizontal navigation](docs/previews/Compact-Hub.png) · [Summit · Region selection](docs/previews/Summit.png) · [Color editor · Channels, transparency and presets](docs/previews/Color-Editor.png) · [Command palette · Commands and settings](docs/previews/Command-Palette.png) · [Notifications · Session update](docs/previews/Notifications.png) · [Dialog · Server details](docs/previews/Dialog.png) · [Horizon · Touch controls and launcher](docs/previews/Horizon.png) · [Landscape · Two-column color editor](docs/previews/Landscape-Color.png) · [Landscape · Compact tabs](docs/previews/Mobile-Horizontal.png) · [Graphite](docs/previews/Theme-Graphite.png) · [Midnight](docs/previews/Theme-Midnight.png) · [Slate](docs/previews/Theme-Slate.png) · [OLED](docs/previews/Theme-OLED.png) · [HighContrastDark](docs/previews/Theme-HighContrastDark.png) · [Light](docs/previews/Theme-Light.png)

</details>

</div>

---

## Overview

Monolith is a standalone Luau UI library with reusable components, window management, themes, profiles and overlays. The goal is to keep the API consistent without sacrificing control over how the interface looks and behaves.

| Interface | Application |
| :--- | :--- |
| Resizable, draggable windows | Searchable command palette |
| Responsive navigation and mobile launcher | Configuration profiles and storage adapters |
| Layered materials and live theme updates | Notifications, dialogs and keyboard shortcuts |
| Standard and advanced components | Localization and reactive value handles |
| Built-in icon catalogs | Paged collections and data visualization |

> [!NOTE]
> Monolith is currently in active development. The current version is `0.1.0-dev`. APIs may evolve, and real-device compatibility and performance measurements are not yet complete.

## Getting started

[Installation](https://monolith.yentheterrible.workers.dev/docs/installation/) · [Quick start](https://monolith.yentheterrible.workers.dev/docs/quick-start/)

Monolith is distributed as a standalone Luau library. To get started, load the library and initialize your first window using the example below.

### 01 · Load the library

```lua
local Monolith = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/yentheterrible/monolith/main/dist/Monolith.luau"
))()
```

The loading example requires an environment that provides HTTP retrieval and `loadstring`. The [standalone distribution](dist/Monolith.luau) contains the bundled library; individual source modules are not required separately.

### 02 · Create an interface

```lua
local Players = game:GetService("Players")
local Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local Window = Monolith.CreateWindow(Parent, {
    Title = "Monolith",
    Subtitle = "Preferences",
    CloseBehavior = "Hide",
    ThemePreset = "Graphite",
    Launcher = {
        Desktop = { Keybind = "K" },
        Mobile = { Style = "Topbar", Fallback = "Floating" },
    },
})

local Tab = Window:CreateTab({
    Title = "General",
    Icon = "lucide:settings",
})

local Section = Tab:Section({
    Title = "Preferences",
    Description = "Customize your application.",
})

Section:Toggle({
    Id = "hints",
    Title = "Keyboard hints",
    Default = true,
    Callback = function(Value)
        print("Keyboard hints:", Value)
    end,
})

Section:Slider({
    Id = "size",
    Title = "Text size",
    Min = 12,
    Max = 24,
    Step = 1,
    Default = 16,
})

Section:Button({
    Title = "Apply preferences",
    Text = "Apply",
    Callback = function()
        Window:Notify({
            Title = "Preferences applied",
            Kind = "Success",
            Duration = 3,
        })
    end,
})
```

### 03 · Understand the structure

```text
Monolith
└── Window
    ├── Category / Tab
    │   ├── Subtab
    │   └── Section
    │       ├── Control
    │       ├── Nested section
    │       ├── Group
    │       └── Tab box
    ├── Command palette
    ├── Notifications
    ├── Keybind manager
    └── Profiles
```

A window owns its navigation, controls and runtime resources. Sections organize related components, while value handles provide a consistent way to read, update and observe settings.

## Component library

Monolith includes **39 standard, advanced and data-display constructors**, alongside layout primitives and the `TextInput` alias.

**Standard · 20 components**

`Button` · `Toggle` · `Slider` · `Dropdown` · `Input` · `SearchField` · `Keybind` · `ColorPicker` · `Checkbox` · `TriStateCheckbox` · `RadioGroup` · `SegmentedControl` · `NumberInput` · `Stepper` · `RangeSlider` · `MultilineInput` · `Label` · `Heading` · `Paragraph` · `RichText`

**Advanced · 7 components**

`Progress` · `Badge` · `SearchableDropdown` · `MultiSelect` · `GradientEditor` · `LineChart` · `BarChart`

**Data & content · 12 components**

`ListBox` · `DataTable` · `TreeView` · `CodeViewer` · `ImageGallery` · `Spinner` · `EmptyState` · `ErrorState` · `Image` · `IconButton` · `Console` · `Viewport`

[Browse the complete component reference ↗](https://monolith.yentheterrible.workers.dev/docs/controls/)

<details>
<summary><b>Standard controls</b> · View examples</summary>

<br>

```lua
local Quality = Section:Dropdown({
    Title = "Quality",
    Options = { "Draft", "Standard", "High" },
    Default = "Standard",
})

Quality:SetOptions({ "Standard", "High", "Ultra" })

Section:SearchField({
    Title = "Filter projects",
    Placeholder = "Search projects",
    Callback = function(Query)
        print("Filter:", Query)
    end,
})

Section:Input({
    Title = "Workspace name",
    Placeholder = "Enter a name",
    MaxLength = 64,
})

Section:Keybind({
    Title = "Open preferences",
    Default = "Ctrl + K",
    Mode = "Press",
    Global = true,
    OnPressed = function()
        Window:RestoreWindow()
    end,
})
```

</details>

See [selection and overlay APIs](docs/controls-and-overlays.md) for option replacement, tooltips, context menus and native examples.

<details>
<summary><b>Advanced controls</b> · View examples</summary>

<br>

```lua
Section:Progress({
    Title = "Progress",
    Default = 0.64,
})

Section:Badge({
    Title = "Connection",
    Default = "Connected",
})

Section:MultiSelect({
    Title = "Categories",
    Options = { "Display", "Keyboard", "Profiles" },
    Default = { "Display", "Profiles" },
})

Section:GradientEditor({
    Title = "Gradient",
    Default = {
        Rotation = 0,
        Stops = {
            { Position = 0, Color = "#72B4F1" },
            { Position = 1, Color = "#A99BEB" },
        },
    },
})

Section:LineChart({
    Title = "Activity",
    Default = { 1, 4, 3, 7, 5, 8 },
})
```

[Advanced controls example](examples/AdvancedControls.story.luau) · [Chart example](examples/ChartDetails.story.luau)

</details>

<details>
<summary><b>Data and content</b> · View examples</summary>

<br>

```lua
local Table = Section:DataTable({
    Title = "Statistics",
    Columns = {
        { Id = "name", Title = "Name" },
        { Id = "count", Title = "Count" },
    },
    Rows = {
        { name = "Profiles", count = 12 },
        { name = "Themes", count = 6 },
        { name = "Controls", count = 24 },
    },
})

Table:SetQuery("Profiles")

Section:TreeView({
    Title = "Files",
    Nodes = {
        {
            Id = "src",
            Title = "Source",
            Children = {
                { Id = "ui", Title = "Interface" },
            },
        },
    },
}):SetExpanded("src", true)

Section:CodeViewer({
    Title = "Example",
    Default = "local value = 1",
})
```

[Data controls example](examples/DataControls.story.luau)

</details>

<details>
<summary><b>Layout primitives</b> · Organize larger interfaces</summary>

<br>

Use `Section`, `Group`, `TabBox`, `Row`, `NavigationRow`, `Statistic` and `Container` to build structured layouts. Categories and subtabs organize navigation, and sections can be collapsible or dependent on a control value.

```lua
local Automatic = Section:Toggle({
    Title = "Automatic",
    Default = true,
})

local Group = Section:Group({
    Title = "Display settings",
    Columns = 2,
    MinColumnWidth = 215,
})

Group:Section({ Title = "Contrast" }):Toggle({
    Title = "Emphasize separators",
    Default = true,
})

local Extras = Tab:Section({ Title = "More settings" })
Extras:DependsOn(Automatic)
```

[Window and layout example](examples/WindowManagement.story.luau)

</details>

## Appearance

<div align="center">
<img src="docs/previews/Color-Editor.png" alt="Monolith color editor showing color, transparency and preset controls" width="720">
<br>
<sub>Color editor · RGB, HSV, HEX and transparency</sub>
</div>

Monolith's appearance is built around layered graphite materials, restrained accents and subtle lighting. Themes can be changed without recreating a window.

### Wallpapers

[Wallpaper options and host support](docs/navigation-and-appearance.md#wallpaper) cover image sources, crop position, zoom, automatic colors and optional host-provided blur. Use `Target = "Sidebar"` to keep the main content area clear.

### Themes and materials

| Preset | Description |
| :--- | :--- |
| `Graphite` | The default graphite appearance |
| `Midnight` | Cooler, blue-toned surfaces |
| `Slate` | Neutral slate surfaces and a soft cyan accent |
| `OLED` | Black window base and near-black controls |
| `HighContrastDark` | High Contrast Dark uses stronger outlines and hides the wallpaper |
| `Light` | Pale layered surfaces and dark text |

```lua
Window:UseTheme("Midnight")

Window:SetTheme({
    Accent = Color3.fromHex("A99BEB"),
    Window = Color3.fromHex("181819"),
    Sidebar = Color3.fromHex("252437"),
    Group = Color3.fromHex("262629"),
    Popup = Color3.fromHex("242630"),
})
```

Use `GetTheme()`, `GetThemePresets()` and `ResetTheme()` to inspect or restore appearance. `RegisterTheme(name, colors)` adds a preset for one window. `ExportTheme()` returns versioned JSON, and `ImportTheme(json)` validates and applies it. Store the JSON through your application's storage adapter to restore it across sessions. `Text` and `Muted` style row and section text, `Input` and `Placeholder` style standard inputs and search fields, and `Focus` styles the standard dropdown outline. The `Material` constructor option supports independent window, sidebar, group, and popup opacity, plus tint, lighting, shadows, and borders. See [material roles](docs/visual-system.md#materials) and [motion timing and overrides](docs/visual-system.md#motion).

<details>
<summary><b>Live color customization</b></summary>

<br>

```lua
Section:ColorPicker({
    Title = "Accent color",
    Default = Window:GetTheme().Accent,
    Presets = {
        "#72B4F1",
        "#A99BEB",
        "#78CDB3",
        "#E9EBF1",
    },
    Callback = function(Value)
        Window:SetTheme({ Accent = Value.Color })
    end,
})
```

The color editor supports an editable hex value, RGB and HSV channels, transparency, presets and recent colors. The gradient editor accepts two to six color stops.

</details>

## Icon system

Over **10,800 published icon mappings**, drawn from four built-in catalogs, plus named SF-style substitutes.

| Namespace | Mappings | Example |
| :--- | ---: | :--- |
| Lucide | 1,715 | `lucide:settings` |
| Solar | 7,330 | `solar:…` |
| Gravity UI | 781 | `gravity:…` |
| Craft | 998 | `craft:…` |
| SF-style aliases | 16 | `sf:house.fill` |

```lua
Window:SetLogo("lucide:layers")

local Icons = Monolith.Icons.new("lucide")
local Matches = Icons:List("search", "lucide")
local Descriptor = Icons:Resolve("settings")
```

The registry supports custom namespaces, numeric Roblox image IDs, sprite atlases and layered icons. Catalogs are loaded on demand. Mapping counts refer to the pinned catalog snapshot, not a guarantee of asset availability in every client.

[Icon reference, custom registration and attribution](docs/icons.md)

## Native application showcases

The Studio showcase opens **Monolith Hub**, with local display settings, a server roster, keybinds, and session-only presets. The application story also includes **Compact Hub** with horizontal tabs, **Minimal Window** with one custom control, **Mobile Hub** with touch layouts, and **Component Showcase** with seven component pages. [Run the examples](docs/navigation-and-appearance.md)

## Application features

<details>
<summary><b>Window management and mobile</b></summary>

<br>

```lua
Window:Minimize()
Window:RestoreWindow()
Window:SetMaximized(true)
Window:SetMaximized(false)

Window:SetVisibilityKeybind("Ctrl+K")
```

Windows support drag, resize, snapping, maximize, minimize, focus and geometry configuration. Automatic navigation keeps the sidebar for branded mobile windows. In compact landscape, hiding the mark, title and subtitle moves tabs into the title bar unless you use sidebar search or a sidebar wallpaper. Touch windows and launchers stay available in portrait and landscape. Rotation preserves the open or minimized state and each orientation keeps its own window size. Set `Navigation.Mode = "Horizontal"` to opt into tabs across the top.

On touch devices, drag the lower-right grip sideways to change the width or vertically to change the height. The window remembers its landscape size across rotation. If you supply `GeometryStorage`, that size is saved alongside desktop geometry. In short landscape windows, the sidebar reserves space for up to five tabs where the safe area permits. Swipe the sidebar to reach additional tabs.

Desktop windows toggle with `K` by default. Touch devices get a logo-only launcher in the Roblox topbar, with a floating restore button when the topbar is unavailable. Use `SetLauncher` to update launcher settings and `SetVisibilityKeybind` to change or disable the shortcut. Closing can hide or destroy a window, or delegate to a callback.

[Window example](examples/WindowManagement.story.luau) · [Native topbar example](examples/TopbarLauncher.story.luau)

[Navigation groups and appearance](docs/navigation-and-appearance.md) · [Complete application showcases](examples/Applications.story.luau)

</details>

<details>
<summary><b>Command palette and notifications</b></summary>

<br>

Pass `CommandPalette = true` to `CreateWindow` to enable the optional palette.

```lua
Window.CommandPalette:Register({
    Id = "refresh",
    Title = "Refresh",
    Category = "Actions",
    Callback = function()
        Window:Notify({
            Title = "Refreshed",
            Kind = "Success",
            Duration = 3,
        })
    end,
})

Window.CommandPalette:Open()
```

The palette searches registered commands and eligible value controls by name, description and keywords, with support for favorites, recent-use ordering and keyboard selection.

For settings panels like [Session settings](examples/Refinement.story.luau), pass `Material = { Lighting = true, SurfaceLighting = true }` when creating a window. This adds directional shading to group and section backgrounds. The default leaves these surfaces flat. A custom surface color supplies the middle gradient stop.

The command palette preserves the ending of long command names. Use the three-dot button or F1 for the full text. Back returns to the same page.

Notifications support duration, progress, an optional action, manual dismissal and a bounded queue. A duration of zero makes a notification persistent until dismissed. Pass a `GuiObject` as `Avoid` to help the stack steer clear of an important control. When a popup or dialog opens, notifications hide and their timers pause. Closing the overlay restores the queue with its remaining time. A +N indicator counts pending notices. For a progress notice without an action, call `notice:Complete("Saved")` to show success in the same slot. This clears the progress and description and keeps the original expiry. Dismiss a persistent notice explicitly.

```lua
Window:Dialog({
    Title = "Confirmation",
    Description = "Apply these changes?",
    Actions = {
        { Id = "ok", Title = "Continue" },
    },
})
```

[Command palette example](examples/CommandPalette.story.luau) · [Notification example](examples/Notifications.story.luau)

</details>

<details>
<summary><b>Profiles and configuration</b></summary>

<br>

Assign stable, unique IDs to value controls to make them available to configuration profiles. Set `Persist = false` for values that should not be saved.

```lua
Window.Profiles:Save("Default")
Window.Profiles:Load("Default")

local JSON = Window.Profiles:Export()
Window.Profiles:Import(JSON)
```

The profile manager includes save, load, inspect, preview, duplicate, rename, delete, recovery, reset, schema migrations and autosave. Supply a storage adapter through `Storage` for persistence beyond the default in-memory implementation. The default storage does not survive a new session.

</details>

<details>
<summary><b>Values, callbacks and cleanup</b></summary>

<br>

```lua
local Toggle = Section:Toggle({
    Id = "enabled",
    Title = "Enabled",
    Default = false,
})

local Disconnect = Toggle:OnChanged(function(Value)
    print(Value)
end)

Toggle:SetValue(true)
print(Toggle:GetValue())
Toggle:Reset()

Disconnect()
```

Value handles expose `GetValue`, `SetValue`, `Reset`, `OnChanged` and `Destroy`. The optional second argument to `SetValue` suppresses change callbacks when true. Action-only and display-only components have their own interfaces.

```lua
Window:Destroy()
```

Destroy the window when its lifecycle ends to release owned instances, connections and runtime resources.

</details>

<details>
<summary><b>Localization and keyboard input</b></summary>

<br>

Configure `Localization = { Language = "en", Dictionaries = { en = { title = "Settings" } } }` when creating a window. Use `TitleKey` and `DescriptionKey` on supported components and `Window:SetLanguage(language)` to update bound labels.

Keybinds support Press, Hold and Toggle modes and optional global activation. `Window.Keybinds:List()` exposes registered bindings and conflicts. Shortcuts conflict when their chords match on the same tab or one binding is global. Bindings on separate tabs can share a shortcut. Set `AllowClear = true` to let users press Backspace during capture or call `:Clear()` on the control. An empty string represents an unbound shortcut. Escape cancels capture and keeps the previous binding.

</details>

## Performance and reliability

Monolith is designed to avoid unnecessary work while an interface is idle.

- Event-driven controls and scoped connection cleanup.
- Lazy icon catalog resolution and bounded visible slots for large collections.
- Explicit value validation and guarded callbacks.
- Reduced-motion option for the loading indicator.
- Reproducible bundling and automated source/bundle runtime checks.

The development build passed offline runtime and native visual verification. The benchmark reports GUI instance counts and whole-process emulator timings. Client FPS, memory, startup latency, touch behavior, and asset delivery still require further testing.

[Benchmark methodology and results](docs/benchmarks.md) · [Runtime tests](tests/runtime.harness.luau) · [Verification notes](docs/release-verification.md)

## Examples

[Explore the visual gallery ↗](https://monolith.yentheterrible.workers.dev/docs/gallery/)

<div align="center">
<img src="docs/previews/Encore.png" alt="Encore audio settings with a range slider, mixed checkbox and profile actions" width="720">
<br>
<sub>Advanced controls · Status, selection and gradients</sub>
</div>

| Example | Explore |
| :--- | :--- |
| [Showcase](examples/Showcase.luau) | Controls, profiles and icon browsing |
| [Window management](examples/WindowManagement.story.luau) | Layout, navigation and multiple windows |
| [Advanced controls](examples/AdvancedControls.story.luau) | Selection, status and gradients |
| [Data controls](examples/DataControls.story.luau) | Tables, trees and content |
| [Chart details](examples/ChartDetails.story.luau) | Line and bar charts |
| [Dropdown](examples/DropdownOpen.story.luau) | Searchable selections |
| [Large dropdown](examples/LargeDropdown.story.luau) | A 1,000-option menu with pooled rows |
| [Context menu](examples/ContextMenu.story.luau) | Anchored actions, disabled states and an optional `Selected = true` checkmark |
| [3D viewport](examples/Viewport.story.luau) | Model preview, orbit and zoom |
| [Command palette](examples/CommandPalette.story.luau) | Commands and searchable settings |
| [Notifications](examples/Notifications.story.luau) | Persistent notices, status symbols and progress |
| [Mobile launcher](examples/MobileLauncher.story.luau) | Compact navigation and restoration |
| [Mobile overlays](examples/MobileOverlays.story.luau) | Notifications and launcher layout |

## Development

```text
src/             Modular Luau implementation
dist/            Standalone distribution
examples/        Component and application examples
docs/            Reference material and visual previews
tests/           Runtime and performance fixtures
tools/           Build and verification utilities
licenses/        Third-party notices
```

Build and verify the standalone distribution with Node.js:

```sh
node tools/bundle.mjs
node tools/bundle.mjs --check
```

For the native toolchain and verification commands, follow [Linux and Codex Cloud](docs/cloud-development.md) or [Windows](docs/native-development.md). See the [changelog](CHANGELOG.md) for development progress and the [verification notes](docs/release-verification.md) for remaining release checks.

Issues, reproducible bug reports and constructive API feedback are welcome via [GitHub Issues](https://github.com/yentheterrible/monolith/issues).

## Credits and licensing

- [Raycast](https://www.raycast.com/) and macOS for design inspiration.
- [Footagesus](https://github.com/Footagesus/Icons) for the icon mapping snapshot.
- Lucide contributors, 480 Design, Gravity UI and Eusha for their respective icon artwork.

Refer to the [icon reference](docs/icons.md) and [third-party notices](licenses/) for attribution and terms. The project's own release license has not yet been finalized.

---

<div align="center">

**Monolith**

<sub>Luau interface framework · in development</sub>

[Documentation](https://monolith.yentheterrible.workers.dev/docs/) · [Source](src) · [Distribution](dist/Monolith.luau) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/yentheterrible/monolith/issues)

</div>
