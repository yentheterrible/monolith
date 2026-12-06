# Release verification

This branch adds window close modes, a configurable mobile launcher, custom branding, live accent and material colors, command palette and notification manager. The standalone distributions are rebuilt from the same source.

## Build and test

Run these commands on Windows from the repository root with Node.js and the pinned native tools installed:

```powershell
node tools/bundle.mjs --check
powershell -NoProfile -ExecutionPolicy RemoteSigned -File tools/check-native.ps1 -StrictTypes
```

If the formatter reports differences, run StyLua on `src examples tests`, then rebuild with `node tools/bundle.mjs` and repeat the checks. The check script covers formatting, lint, Luau compilation, source/bundle runtime assertions, standard components, performance fixtures, native renderer captures and LSP. Review the generated screenshots in `.dev-tools/checks/`.

Before tagging a release, verify actual desktop and touch input, including close/minimize/maximize/restore, launch-icon modes and drag behavior, compact traffic-light controls, icon delivery, keyboard focus, color changes and popup cleanup. Offline captures and emulator fixtures do not prove real-device compatibility.

The initial public release also needs a project license, version and changelog. Advanced controls, comprehensive theme presets/foreground customization, full accessibility support, full light-theme coverage and additional advanced controls remain unfinished. Do not label this branch a completed v1.0 release until those requirements are either completed or explicitly deferred.

Centralized keybind dispatch (Press/Hold/Toggle), conflict reporting, opt-in live translations and five dark-oriented theme presets are implemented in source. Their native fixtures have not been executed yet.

Advanced controls now include progress, badges, paged searchable selection, multi-selection, a two-to-six-stop gradient editor, line/bar charts and modal dialogs. The source and bundled fixtures cover value validation, profile round-trips, popup/modal cleanup and destruction. Native execution remains pending.

Data display controls include paged list boxes, searchable/sortable tables, expandable trees, a text-only code viewer, asset-ID image gallery, animated loading indicator and empty states. The gallery does not guarantee Roblox asset availability, and the viewer does not execute code. Native tests are pending.
