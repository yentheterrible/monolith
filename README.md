# Monolith

Monolith is a native Luau UI library for Roblox experiences. It mounts into a player's `PlayerGui` or a developer-owned GUI container. The runtime uses Roblox Instances, input events, and Roblox image assets.

## Install and run

- Import [Monolith.rbxmx](dist/Monolith.rbxmx) into `ReplicatedStorage` as a ModuleScript, or place the contents of [Monolith.luau](dist/Monolith.luau) in one ModuleScript named `Monolith`.
- With Rojo, mount [src](src/) using [default.project.json](default.project.json).
- Open [Monolith-Showcase.rbxlx](dist/Monolith-Showcase.rbxlx) in Roblox Studio and press Play for the native showcase. The place contains its own bundled module and client entry point. [Showcase source](examples/Showcase.luau)

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Monolith = require(ReplicatedStorage:WaitForChild("Monolith"))
local window = Monolith.CreateWindow(Players.LocalPlayer:WaitForChild("PlayerGui"), {
    Title = "Preferences",
})

local tab = window:CreateTab({ Title = "Appearance", Icon = "lucide:palette" })
local section = tab:Section({ Title = "Theme", Description = "Adjust the accent and presentation." })
section:Toggle({ Id = "hints", Title = "Show hints", Default = true })
section:ColorPicker({
    Id = "accent",
    Title = "Accent color",
    Default = Color3.fromHex("72B4F1"),
    Callback = function(value)
        print(value.Color:ToHex(), value.Transparency)
    end,
})
```

## Public API

| Surface | Implemented methods and options |
| --- | --- |
| `Monolith` | `CreateWindow(parent, options?)`, `MemoryStorage()`, `Icons`, and the low-level `Components` builders. Window options are `Title`, `Subtitle`, `Storage`, `Icons`, `Material`, and `DisplayOrder` for PlayerGui mounts. |
| Window | `CreateTab({Title, Icon?})`, `SelectTab(tab)`, `MoveHistory(step)`, `SetVisible(visible)`, `GetComponent(id)`, `Destroy()`, and `Profiles`. |
| Tab and section | Both expose `Section({Title, Description?, Icon?, IconStyle?, Actions?})`. A section also exposes `Row`, `NavigationRow`, `Container(render?)`, `Statistic`, and `Destroy()`. Use `Row({Controls = {guiObjects}})` to compose custom inline controls. |
| Buttons | `Button({Title, Description?, Icon?, Text?, Width?, Callback?})`. Returns `Root` and `Destroy()`. |
| Values | `Toggle` takes a boolean. `Slider` takes `Min`, `Max`, and `Step`. `Dropdown` takes a list of string `Options` and an optional `Disabled` flag for user input. `Input` accepts `Placeholder`, `Width`, and `MaxLength`. `Keybind` takes a key name or keyboard chord such as `"Ctrl + K"` and an optional `OnPressed` callback. Chords support Ctrl, Alt, and Shift on the active tab. |
| Value handles | Each value constructor takes `Title` and optionally `Id`, `Default`, `Description`, `Icon`, `IconStyle`, and `Callback`. Handles implement `GetValue()`, `SetValue(value, silent?)`, `Reset(silent?)`, `OnChanged(listener)` returning an unsubscribe function, and `Destroy()`. |
| Color picker | `ColorPicker` accepts a `Color3` or `{Color, Transparency}` default. The handle returns `{Color, Transparency}`, with transparency between 0 and 1. It additionally exposes `Open()` and accepts `OnPreview`, up to six `Presets`, and an optional `Clipboard` adapter. |
| Profiles | `Save(name, description?)`, `Load(name)`, `List()`, `Delete(name)`, `Export()`, `Import(json)`, `Inspect(name)`, `Duplicate(source, destination)`, `Rename(source, destination)`, and `Reset()`. Default storage is scoped to the window. |

Color picker clipboard adapters expose optional functions `Read(): string?` and `Write(hex: string)`. The stock experience UI also supports system copy and paste inside the focused hex field. Preview callbacks follow the draft, and Cancel restores the committed value to preview listeners. Apply changes the committed value and adds it to the window's six recent colors. 

Click a slider's value to edit it. Valid edits use the same range, step, and callback as dragging. An out-of-range or invalid edit restores the committed value.

### Window materials

Pass `Material = { Opacity = 0.87, Lighting = true, Shadows = true }` to configure the shell, sidebar, settings groups, and popups together. Opacity is clamped to `0.80–1.00`. Popups transmit less of their surroundings than the main window. Set `Opaque = true` for solid fills, or set `Lighting = false, Shadows = false` for flat lighting. A host that lacks `UIShadow` uses the same surfaces and edges with the shadow omitted. Backdrops in the preview stories are mounted separately from the library. [Material verification](docs/native-visual-review.md#shared-material-system)

`SidebarOpacity` and `PopupOpacity` override the corresponding surface fill and clamp to `0.55–1.00` and `0.90–1.00` respectively. `Opaque` overrides both. Set `Borders = false` to omit the material rims or supply a `Tint` as a `Color3` for a subtle blend across material surfaces.

Profile JSON is versioned and validated before applying recognized IDs. Unknown IDs are ignored for compatibility. On import, Monolith paints the accepted values before emitting callbacks. Callback errors are reported separately from the import. Use a unique `Id` within a window for every persisted control.

Saved profiles may include `metadata` with a description and Unix timestamps. `Inspect` returns the decoded profile without applying it. Duplication and rename reject an existing destination, and `Reset` applies registered defaults without deleting saved profiles. Mutating operations return a success boolean and an optional error string. The optional storage adapter uses plain functions `Read(name)`, `Write(name, json)`, `List()`, and `Delete(name)`. Use an experience-owned adapter for cross-session persistence. Rename uses a write followed by a delete with compensating cleanup on failure. Concurrent writers need coordination at the adapter level.

Pass `ProfileNamespace` in window options to isolate windows sharing a storage adapter. The adapter receives keys in the form `namespace:name` and must list those full keys. Profile names reserve the colon for namespacing. Set `Persist = false` on a value control to exclude it from profile export, import, and profile-wide reset. Its own handle still supports `Reset()`.

## Source and verification

The [native development workflow](docs/native-development.md) runs the Roblox engine emulator, Roblox UI Renderer, Luau compiler, Luau LSP, StyLua, and Selene. It covers native runtime assertions and produces desktop and narrow-screen captures for visual review.

Run `node tools/bundle.mjs` to regenerate the standalone source, importable ModuleScript model, and showcase place. Node is involved only when rebuilding artifacts. The browser preview under `preview/` is a separate visual reference. [Implementation and verification status](docs/native-status.md) · [Catalog and icon API](docs/icons.md)
