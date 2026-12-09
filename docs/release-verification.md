# Release verification

## Implemented in the development branch

- Close, hide, minimize, restore and maximize; responsive navigation and configurable mobile launcher.
- Branding, live accent, material, row text and standard input colors, five dark presets, custom window themes, and theme JSON import and export.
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

Native desktop and touch interactions must be verified: window controls, launcher modes and dragging, keyboard focus/capture and hold release, translated labels, popup/modal cleanup, theme contrast, and icon delivery. Offline rendering and emulation are not proof of real-device behavior.

The local Studio playtest rendered the Components and Configuration screens and showed navigation between them. This smoke check preceded the final viewport and profile example changes. The latest full branch is covered by the offline runtime and native capture suite.

## Outstanding

- Full light theme and comprehensive foreground/control-color/typography coverage; full accessibility including gamepad verification and text scaling.
- Broader viewport asset delivery and input-device coverage, password input, and expanded icon browsing and diagnostics.
- Rich option icons and dynamic option replacement, additional gradient/color favorites and palettes, persistent command favorites, more extensive public type declarations and documentation website.
- Choose a project license explicitly before the public release. Existing third-party notices remain intact.
- Validate production asset delivery, complete component state coverage, and performance on desktop and mobile devices. See the [offline comparison](benchmarks.md).

Version 0.1.0-dev is a development identifier, not a published release or a claim that runtime tests pass. Do not tag v1.0 while these requirements remain unverified or unresolved.

## Visual refinement

Responsive rows stack when the label and controls cannot fit. Collection widgets and charts use full-width rows. Searchable dropdowns share the standard dropdown visual treatment. Built-in missing navigation marks have native paths; other interface image icons show a neutral placeholder until assets load. The command palette provides an explicit close button and compact instructions; notifications limit compact stacks and reserve space around the launcher. These changes require another strict build and refreshed desktop/compact captures before acceptance.
