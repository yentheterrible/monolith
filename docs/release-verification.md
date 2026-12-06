# Release verification

## Implemented in the development branch

- Close, hide, minimize, restore and maximize; responsive navigation and configurable mobile launcher.
- Branding, live accent and material colors, five dark-oriented presets.
- Centralized keybind dispatch (Press, Hold, Toggle), conflict reporting, and opt-in localization for control titles/descriptions, tab titles and existing section labels.
- Command palette, notification manager and modal dialogs.
- Progress, badges, searchable single selection, multi-selection, a two-to-six-stop gradient editor, line and bar charts, paged list boxes, sortable/filterable tables, expandable trees, code viewer, image gallery, image, icon button, spinner, empty/error states.
- Reduced-motion support for the loading indicator, standard component handles and configuration persistence where applicable.

## Build and test

Run from the repository root on Windows, with Node.js and the pinned native tools installed:

```powershell
node tools/bundle.mjs --check
powershell -NoProfile -ExecutionPolicy RemoteSigned -File tools/check-native.ps1 -StrictTypes
```

The check script covers formatting, lint, Luau compilation, source/bundle runtime assertions, standard components, performance fixtures, native renderer captures and LSP. If formatting fails, run StyLua on `src examples tests`, rebuild with `node tools/bundle.mjs`, and repeat. Inspect the captures in `.dev-tools/checks/`.

Native desktop and touch interactions must be verified: window controls, launcher modes and dragging, keyboard focus/capture and hold release, translated labels, popup/modal cleanup, theme contrast, and icon delivery. Offline rendering and emulation are not proof of real-device behavior.

## Outstanding

- Full light theme and comprehensive foreground/control-color/typography coverage; full accessibility including gamepad verification and text scaling.
- 3D viewport, password input (no native secure masking contract established), tooltip/context-menu APIs, and expanded icon browsing/diagnostics.
- Rich option icons and dynamic option replacement, additional gradient/color favorites and palettes, persistent command favorites, more extensive public type declarations and documentation website.
- Choose a project license explicitly before the public release. Existing third-party notices remain intact.
- Execute native fixtures, formatting, compilation, lint, type checking, visual comparisons and actual client tests.

Version 0.1.0-dev is a development identifier, not a published release or a claim that runtime tests pass. Do not tag v1.0 while these requirements remain unverified or unresolved.

## Visual refinement

Responsive rows stack when the label and controls cannot fit. Collection widgets and charts use full-width rows. Searchable dropdowns share the standard dropdown visual treatment. Built-in missing navigation marks have native paths; other interface image icons show a neutral placeholder until assets load. The command palette provides an explicit close button and compact instructions; notifications limit compact stacks and reserve space around the launcher. These changes require another strict build and refreshed desktop/compact captures before acceptance.
