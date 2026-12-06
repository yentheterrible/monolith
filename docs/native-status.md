# Native implementation audit

## State at the start of this pass

The native package exported the icon registry and five layout builders: Section, Row, NavigationRow, Container, and Statistic. Its Lua stories showed static Windows-style layouts and a small composition fixture. The interactive switches, color dialog, slider, dropdown, shortcut recording, saved profiles, and searchable catalog were browser implementations. The browser used a native HTML color input. The workspace did not yet have a one-file Luau release or a playable showcase place.

## Reference review

WindUI organizes view helpers, element constructors, themes, and configuration into separate modules. Its example builds a window, tabs, and sections through public constructors, and configuration entries use explicitly registered keys or flags. Its Darklua build bundles path-based requires. Monolith follows the modular-source, generated-bundle, and constructor approach, with caller-supplied GUI mounting, local modules, and a storage interface for Roblox experiences. [WindUI source](https://github.com/Footagesus/WindUI) · [Client example](https://github.com/Footagesus/WindUI/blob/main/main.client.lua) · [Bundle configuration](https://github.com/Footagesus/WindUI/blob/main/build/darklua.config.json) · [Configuration API](https://footagesus.github.io/WindUI-Docs/docs/configs)

WindUI's color picker composes an HSV surface, gradients, channel fields, and an apply action. The desktop editor reference uses the same separation of a visual color field from exact numeric input. Monolith uses a compact anchored editor with its own draft state and native Roblox Instances. [WindUI color picker](https://github.com/Footagesus/WindUI/blob/main/src/elements/Colorpicker.lua) · [Photoshop color editor](https://helpx.adobe.com/photoshop/using/choosing-colors.html)

## Current implementation

| Capability | Native Luau | Browser reference or limit |
| --- | --- | --- |
| Window and navigation | Window, sidebar, selected fill, minimize/restore, fit-to-viewport and maximize, tabs, navigation history, nested sections and optional section actions. | The browser uses its own responsive flow. Native small viewports scale the desktop composition down. |
| Composition | Row, NavigationRow, Container, Statistic, optional leading icons, title/description, and inline Roblox GUI controls. | Browser visual states remain independent CSS. |
| Controls | Button, Toggle, Slider, Dropdown, Input, Keybind, and ColorPicker. Forms use Roblox GUI objects and scoped connections. | The browser has its own HTML controls and dialog. Browser behavior is not used at runtime. |
| Color picker | Saturation/brightness field, hue slider, checkerboard transparency slider, RGB/HSV/hex editing, previous and draft previews, presets, recent colors, preview/apply/cancel, pointer capture and viewport-clamped popup. | The old browser color dialog is a visual prototype. The native editor's focused hex field uses platform clipboard shortcuts unless an adapter is provided. |
| Configuration | Versioned JSON, validated import, in-memory named profiles and an adapter contract. The showcase provides save/load/delete and copyable export/import fields. | Browser localStorage profiles and browser file downloads only exist in the visual reference. Roblox cross-session persistence depends on the experience adapter. |
| Icons | Namespace resolution, custom packs, sprites, native layered ImageLabels, and a paged searchable catalog in the showcase. | Browser artwork is independent. Live Studio loading of the published Roblox textures still needs verification. Geist availability remains as documented in [the icon catalog](icons.md). |
| Notifications | Application callbacks can update native status labels. | The browser toast stack remains browser-only. A native toast subsystem is not part of this release. |
| Distribution | Modular source, single ModuleScript source, importable Roblox model, and self-contained showcase place. | The browser and local server are optional references. |

The native interface keeps the blue-gray rail and compact window controls. It uses Builder Sans regular for labels, moderate size changes for titles, quiet group surfaces, a one-pixel scrollbar, a native slider track and thumb, and a single shortcut button surface. The existing browser reference remains available for visual comparison.

## Evidence and remaining runtime checks

- The renderer successfully loads the modular source and the generated bundle through independent ModuleScripts. [Runtime fixture](../tests/runtime.story.luau) checks typed values, duplicate IDs, callback deduplication and reentry, malformed import preflight, profile round trips, atlas cropping, alias resolution, and destroying a window with its popup open.
- Native scene captures show the [showcase](previews/NativeShowcase.png) and [floating color editor](previews/NativeColorEditor.png). These are renders using a Roblox engine emulator.
- A real Studio client still needs a pass for Roblox image delivery, touch and gamepad navigation, focus behavior against other game UI, and platform clipboard behavior. No online DataStore or other persistent adapter was tested.

The release implements the controls documented in [the public API](../README.md). Additional catalog features drafted in the original architecture, including range sliders, gradient editing, virtualized multi-select, and localization, remain future work.
