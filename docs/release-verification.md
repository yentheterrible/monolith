# Release verification

## Implemented on main

- Close, hide, minimize, restore and maximize; responsive navigation and configurable mobile launcher.
- Branding, live accent, material, row text and standard input colors, five dark presets, a Light preset, custom window themes, and theme JSON import and export.
- Centralized keybind dispatch (Press, Hold, Toggle), conflict reporting, and opt-in localization for control titles/descriptions, tab titles and existing section labels.
- Command palette, notification manager and modal dialogs.
- Progress, badges, searchable single selection, multi-selection, a two-to-six-stop gradient editor, line and bar charts, paged list boxes, sortable/filterable tables, expandable trees, code viewer, image gallery, image, icon button, spinner, empty/error states.
- Reduced-motion support for the loading indicator, standard component handles and configuration persistence where applicable.
- Pooled dropdowns, live search fields, tooltips, and keyboard-aware context menus.

## Build and test

See the [development handoff](../PROGRESS.md) for the tested commits, results and client checks still required. Run in one PowerShell 7 session from the repository root on Windows with Node.js 24. See [native development](native-development.md) for tool and asset requirements.

```powershell
./tools/install-native-tools.ps1
./tools/install-render-assets.ps1
node tools/bundle.mjs --check
./tools/check-native.ps1 -StrictTypes
node tools/gallery.mjs check
```

The check script covers formatting, lint, Luau compilation, source/bundle runtime assertions, standard components, performance fixtures, native renderer captures and LSP. If formatting fails, run StyLua on `src examples tests`, rebuild with `node tools/bundle.mjs`, and repeat. Inspect the captures in `.dev-tools/checks/`.

The offline suite verifies window controls, launcher layout and fallback, resize and scroll behavior, processed input, appearance inheritance, and popup cleanup. Use the actual client for Roblox topbar coexistence and safe areas, physical touch and gamepad input, keyboard focus with the mobile keyboard open, authenticated asset loading, and client memory and frame timing.

An earlier local Studio playtest rendered the Components and Configuration screens and showed navigation between them. This smoke check preceded the final viewport and profile example changes. Repeat this playtest on the release candidate. Offline rendering cannot verify the Roblox client.

## Component checks

The stability harness mounts the Components example against source and bundle. All 39 constructors share the same preset cycle and profile round trip. It checks GUI counts and cleanup, including hidden pages. Individual assertions and captures cover complementary cases.

| Area | Constructors | Review focus |
| --- | --- | --- |
| Actions | Button, IconButton, Toggle, Checkbox, TriStateCheckbox | Primary, destructive, disabled, mixed and icon-only states |
| Values | Slider, RangeSlider, NumberInput, Stepper, Keybind | Alignment, value bounds, reset and callback behavior |
| Text | Input, MultilineInput, SearchField, Label, Heading, Paragraph, RichText | Placeholder contrast, wrapping, available width and hierarchy |
| Selection | Dropdown, SearchableDropdown, MultiSelect, RadioGroup, SegmentedControl | Selection state, pooled rows, scrolling, keyboard and focus |
| Color | ColorPicker, GradientEditor | Editor positions, channel fields and presets |
| Collections | ListBox, DataTable, TreeView, LineChart, BarChart | Paging, filter visibility, tree disclosure and plot width |
| Media | CodeViewer, Console, Image, ImageGallery, Viewport | Ownership and teardown. Check delivered assets and orbit input in Roblox. |
| Feedback | Badge, Progress, Spinner, EmptyState, ErrorState | State changes, reduced motion and lifecycle |

The catalog modules total about 704 KB of the 1.19 MB bundle. Removing them would break arbitrary icon names and fallback behavior. Keep lazy catalog loading and one full build. Console already shares CodeViewer, and specialized controls allocate their widgets on use. The browser sandbox remains useful for icon lookup and browser profile experiments. Only Luau renders supply the public gallery.

## Outstanding

- Complete foreground, control-color, and typography coverage across override combinations. Verify gamepad navigation and text scaling in the client.
- Broader viewport asset delivery and input-device coverage, password input, and expanded icon browsing and diagnostics.
- Rich option icons, additional gradient and color favorites, persistent command favorites, and more extensive public type declarations.
- Choose a project license explicitly before the public release. Existing third-party notices remain intact.
- Validate production asset delivery, complete component state coverage, and performance on desktop and mobile devices. See the [offline comparison](benchmarks.md).

Version 0.1.0-dev is a development identifier, not a published release or a claim that runtime tests pass. Do not tag v1.0 while these requirements remain unverified or unresolved.

## Visual refinement

Responsive rows stack when the label and controls cannot fit. Collection widgets and charts use full-width rows. Searchable dropdowns share the standard dropdown visual treatment. Essential Lucide interface marks use shared 64 px masks (32 px for the check and chevron). If editable images are unavailable the catalog renderer uses a local fallback while loading. See [icons](icons.md). Notifications limit compact stacks, resize when progress is added or cleared, and pause their timers while hidden by the stack limit or touch portrait. Open dialogs follow theme changes. Long dialog descriptions scroll independently of the action buttons.

## Native gallery checks

Run `node tools/gallery.mjs check` after the strict suite. Use PowerShell 7 with System.Drawing on Windows or ImageMagick on Linux. The renderer checks text bounds, overlay placement and the eight Hub icon textures. The comparison checks fixture membership, both sets of file hashes and dimensions.

**Two different checkpoints.** The committed public artwork predates changes to navigation, labels and materials. While that version of the public manifest is in use, the default regression check requires exact SHA-256 matches to the 23 reviewed native PNGs from unmodified main at `16238f7`, pinned in [the regression manifest](../tests/gallery-reference.json). This check is sensitive to renderer, encoder and driver changes. Reproduce the reference with `node tools/gallery.mjs render` at that revision using the pinned Linux renderer with software Vulkan. Never generate the reference from a failing candidate.

For a publication check, run `pwsh -NoProfile -File tools/compare-gallery.ps1 -Published` after rendering. This compares directly against the existing public artwork. A channel difference above 20 counts as a changed pixel. More than 0.3% of the image or 100 pixels in a 32 × 32 tile fails. The existing artwork still differs. A successful regression check does not authorize gallery publication or docs sync. Once a new public source fingerprint is published, the comparison automatically returns to the public pixel test. Remove the transitional reference at that point.

For intentional changes, run `node tools/gallery.mjs render` and inspect every staged PNG under `.dev-tools/gallery`. Review differences against the committed images before running `node tools/gallery.mjs publish-reviewed`. Run the check again, then `node tools/gallery.mjs sync-docs ../monolith-docs` with the actual website checkout path. Commit both manifests with their PNGs. CI never updates the references.
