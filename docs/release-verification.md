# Release verification

## Implemented in the development branch

- Close, hide, minimize, restore and maximize; responsive navigation and configurable mobile launcher.
- Branding, live accent, material, row text and standard input colors, five dark presets, a Light preset, custom window themes, and theme JSON import and export.
- Centralized keybind dispatch (Press, Hold, Toggle), conflict reporting, and opt-in localization for control titles/descriptions, tab titles and existing section labels.
- Command palette, notification manager and modal dialogs.
- Progress, badges, searchable single selection, multi-selection, a two-to-six-stop gradient editor, line and bar charts, paged list boxes, sortable/filterable tables, expandable trees, code viewer, image gallery, image, icon button, spinner, empty/error states.
- Reduced-motion support for the loading indicator, standard component handles and configuration persistence where applicable.
- Pooled dropdowns, live search fields, tooltips, and keyboard-aware context menus.

## Build and test

Run from the repository root on Windows, with Node.js and the pinned native tools installed:

```powershell
node tools/bundle.mjs --check
powershell -NoProfile -ExecutionPolicy RemoteSigned -File tools/check-native.ps1 -StrictTypes
```

The check script covers formatting, lint, Luau compilation, source/bundle runtime assertions, standard components, performance fixtures, native renderer captures and LSP. If formatting fails, run StyLua on `src examples tests`, rebuild with `node tools/bundle.mjs`, and repeat. Inspect the captures in `.dev-tools/checks/`.

The offline suite verifies window controls, launcher layout and fallback, resize and scroll behavior, processed input, appearance inheritance, and popup cleanup. Use the actual client for Roblox topbar coexistence and safe areas, physical touch and gamepad input, keyboard focus with the mobile keyboard open, authenticated asset loading, and client memory and frame timing.

The local Studio playtest rendered the Components and Configuration screens and showed navigation between them. This smoke check preceded the final viewport and profile example changes. The latest full branch is covered by the offline runtime and native capture suite.

## Outstanding

- Complete foreground, control-color, and typography coverage across override combinations. Verify gamepad navigation and text scaling in the client.
- Broader viewport asset delivery and input-device coverage, password input, and expanded icon browsing and diagnostics.
- Rich option icons, additional gradient and color favorites, persistent command favorites, and more extensive public type declarations.
- Choose a project license explicitly before the public release. Existing third-party notices remain intact.
- Validate production asset delivery, complete component state coverage, and performance on desktop and mobile devices. See the [offline comparison](benchmarks.md).

Version 0.1.0-dev is a development identifier, not a published release or a claim that runtime tests pass. Do not tag v1.0 while these requirements remain unverified or unresolved.

## Visual refinement

Responsive rows stack when the label and controls cannot fit. Collection widgets and charts use full-width rows. Searchable dropdowns share the standard dropdown visual treatment. Built-in navigation glyphs have native paths where available. Other interface image icons show a neutral placeholder until assets load. Notifications limit compact stacks, resize when progress is added or cleared, and pause their timers while hidden by the stack limit or touch portrait. Open dialogs follow theme changes. Long dialog descriptions scroll independently of the action buttons.
