# Monolith architecture and development checklist

This document is the original planning draft. For the shipped constructor names and tested feature scope, see [the public API](../README.md) and [the native implementation audit](native-status.md).

## Research

The comparison covers documented interfaces and source organization. Performance, production reliability, and ease of use have not been benchmarked against these libraries.

| Library | Public surface and tradeoff | Decision for Monolith |
| --- | --- | --- |
| WindUI | Window and tab builders expose broad visual customization. The documented config manager registers named elements and saves files. | Keep the discoverable builders and named registration. Make an explicit storage adapter the boundary between state and persistence. [Window docs](https://footagesus.github.io/WindUI-Docs/docs/window) · [Config docs](https://footagesus.github.io/WindUI-Docs/docs/configs) |
| Fluent | The example uses tabs, element builders, and separate interface and save managers. Global option lookup is convenient for a single application but leaves ownership implicit at each use site. | Preserve optional managers and make lookup specific to an application window. [Repository and example](https://github.com/dawid-scripts/Fluent) · [InterfaceManager](https://github.com/dawid-scripts/Fluent/blob/master/Addons/InterfaceManager.lua) |
| LinoriaLib | Groupboxes, tabboxes, dependency boxes, and nested pickers make dense settings composition practical. Its examples mix direct callbacks and later subscriptions. | Make row attachments independent, typed handles with one deduplicated change event. Keep grouping separate from layout and subscription. [Public API example](https://github.com/violin-suzutsuki/LinoriaLib/blob/main/Example.lua) |
| Rayfield | A short `CreateWindow`-style entry point and documented component factories make initial setup approachable. Flags and configuration are part of the authoring model. | Keep the first-window path short and put persistent IDs and namespaces into the control contract. [Rayfield Gen2 documentation](https://github.com/SiriusSoftwareLtd/docs/blob/main/rayfield-gen2/index.mdx) |
| Iris | Immediate-mode widgets and reusable state are convenient for conditional tools. The calling code supplies the widget tree during the draw cycle. | Keep lightweight diagnostics and inspectable state. Persist actual control instances across updates in the settings UI. [Getting started](https://sirmallard.github.io/Iris/docs/getting_started) · [Widget API](https://sirmallard.github.io/Iris/api) |
| Fusion | Scoped cleanup joins state, instances, and connections. Reactive values and computed dependencies support targeted updates. | Make ownership explicit and derive values with a small internal state layer. Keep the public API independent of any UI or reactive framework. [Scopes](https://elttob.uk/Fusion/0.4/tutorials/fundamentals/scopes/) · [Fusion 0.4](https://elttob.uk/Fusion/0.4/) |

## Runtime structure

- `Core` owns scopes, signals, values, transactions, validation, and logging interfaces. It can run against a plain Luau test environment. Scopes close children first, disconnect input and signals, cancel tasks and tweens, then destroy instances. A second destroy has no effect. Deferred work checks the scope generation before writing.
- `Runtime` adapts Roblox services, owns one input router per application, maps focus and modal scopes, calculates the usable viewport, and positions overlays in screen space. It mounts inside a caller-provided `PlayerGui` or UI container. Layout follows Roblox screen insets. [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui)
- `Window`, `Navigation`, and `Layout` own window stack and geometry, page history and paths, and containers and row layout, respectively. They accept state and scoped dependencies from the application. Attachments are components with their own IDs and lifetimes, laid out by the row's control group.
- `Themes` resolves semantic tokens, parent themes, component overrides, and interaction state. A style binding patches changed properties on live Instances. A theme switch does not recreate input targets or reset focus.
- `Components` provide controls and value validation through typed handles. Optional advanced controls mount when first opened. Dropdown virtualization keeps only the visible option range and a small overscan rendered.
- `Managers` package optional profiles, search, keybinds, notifications, and localization. They read declared registrations through interfaces. Keep component creation and rendering independent of those managers so modules can ship independently.

## Public API draft

The example describes the proposed API contract for implementation. Use one `Create` operation per container type and distinct constructors for controls. Component IDs are unique per window and survive reorder and localization. Persistence keys include the application's namespace and the window ID. `CreateCategory` and `CreateTab` take separate IDs and labels, so navigation paths stay stable as the labels change.

```lua
local Monolith = require(ReplicatedStorage.Monolith)
local app = Monolith.mount(playerGui, { Namespace = "showcase" })
local window = app:CreateWindow({ Id = "preferences", Title = "Monolith", Theme = "Dark" })
local preferences = window:CreateCategory({ Id = "preferences", Title = "Preferences" })
local appearance = preferences:CreateTab({ Id = "appearance", Title = "Appearance" })
local theme = appearance:CreateSection({ Id = "theme", Title = "Theme" })
local row = theme:CreateRow({
    Id = "accent",
    Title = "Custom accent",
    Description = "Use a distinct color for active controls and selections.",
})
local enabled = row:Toggle({ Id = "appearance.customAccent", Default = false })
local accent = row:ColorPicker({ Id = "appearance.accent", Default = Color3.fromRGB(93, 170, 243) })
enabled:OnChanged(function(value)
    accent:SetDisabled(not value, "Enable Custom accent to edit this color.")
end)
accent:SetDisabled(not enabled:GetValue(), "Enable Custom accent to edit this color.")
```

| Contract | API or behavior |
| --- | --- |
| Values | `GetValue(): T`, `SetValue(value: T, options: SetOptions?): ()`, `Reset(options: SetOptions?): ()`. Set options can suppress the public event while still updating the view. Invalid input is rejected before mutation. An equivalent value skips the write. |
| Subscriptions | `OnChanged(listener: (T, ChangeMetadata) -> ()): Disconnect`. Dispatch after rendering state is coherent. Queue re-entrant changes until listeners for the current change finish. Report subscriber errors with component ID, operation, and original error. |
| Handles | `SetTitle`, `SetDescription`, `SetIcon`, `SetVisible`, `SetDisabled`, `SetLocked`, `SetStyle`, `Focus`, `Destroy`. Static rows expose layout helpers and have no value methods. `window:GetComponent(id)` returns an optional handle from that window only. |
| Transactions | `app:Batch(fn)` coalesces commits across related values. Compute derived values before notification. Repeated writes to one control announce the final effective value once. |
| Commands | Register typed callbacks with `window:RegisterCommand(spec)` and return an unsubscribe handle. Index only eligible visible targets. Broken or disabled destinations cannot execute. |
| Profiles | `LoadProfile` reads through an injected adapter. Validate the envelope and version, migrate, decode, and normalize values into a staged set. Commit silently and publish one completion event after success. Preserve the old state on migration, validation, or preflight failure. User callbacks run outside profile application. |

## Constraints to prove

- Client UI mounts through Roblox's normal runtime. A memory adapter is the default. Persistent player profiles need an experience-owned backend with authorized server-side writes. Configuration imports only decode data, bounded before validation.
- The color picker stores normalized HSV and alpha, derives RGB and hex, and commits through one state path. Live preview runs separately from public change notifications. An in-library eyedropper can sample declared token or control colors. Arbitrary screen pixels are outside that proposed contract.
- The gradient editor validates ordered stops and endpoints before creating a `ColorSequence` and a matching transparency sequence. Validate against Roblox's constructors before committing an imported preset. [ColorSequence](https://create.roblox.com/docs/reference/engine/datatypes/ColorSequence) · [UIGradient](https://create.roblox.com/docs/reference/engine/classes/UIGradient)
- A password control needs an explicit runtime check for masking, caret, editing, and touch behavior. It is a visual input control. Sensitive values must be excluded from profiles, search, and diagnostics.
- Native scroll, selection, gamepad focus, touch input capture, and safe areas require real Roblox testing. Offline renders validate visible composition. Plain Luau tests can prove business logic, serialization, and resource disposal against fakes.

## Checklist

| Stage | Status | Acceptance evidence |
| --- | --- | --- |
| 1. Research and foundations | Draft complete | Compare six libraries, define boundaries and API, document tokens, verify the first Appearance concept offline. |
| 2. Core framework | Pending | Typed module mounts twice independently. Lifecycle, duplicate IDs, batched state, callback errors and re-entrancy, ownership, and late task completion are tested. |
| 3. Visual foundation | Pending | Window, focus, resize, snapping, navigation, responsive rows, and localized layout verified across input types and viewport sizes. |
| 4. Standard controls | Pending | Buttons, toggles, checkboxes, sliders, inputs, dropdowns, and composite rows handle empty options, disabled state, and teardown while a menu is open. |
| 5. Advanced controls | Pending | Color synchronization, gradient round trips, tables, charts, and viewport features demonstrated in isolation. Large lists profiled without assuming performance from design. |
| 6. Optional managers | Pending | Malformed profiles, migrations, rollback, searches, keybind conflicts, duplicate notifications, localization fallback, and diagnostics tested. |
| 7. Release preparation | Pending | Validate actual Roblox rendering and input, document supported features and known limits, verify reproducible standalone bundle, and prepare the showcase and versioned docs. License selection remains open. |
