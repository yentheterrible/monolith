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

Responsive rows stack when the label and controls cannot fit. Collection widgets and charts use full-width rows. Searchable dropdowns share the standard dropdown visual treatment. Essential Lucide interface marks use shared 64 px masks (32 px for the check and chevron). If editable images are unavailable the catalog renderer uses a local fallback while loading. See [icons](icons.md). Notifications limit compact stacks, resize when progress is added or cleared, and pause their timers while hidden by the stack limit. The first visible notice counts waiting and overflow items as queued. Open dialogs follow theme changes. Long dialog descriptions scroll independently of the action buttons.

## Native gallery checks

Run `node tools/gallery.mjs check` after the strict suite. Use PowerShell 7 with System.Drawing on Windows or ImageMagick on Linux. The renderer checks text bounds, overlay placement and the eight Hub icon textures. The comparison checks fixture membership, both sets of file hashes and dimensions.

**Reviewed regression checks.** While the public artwork is unchanged, `node tools/gallery.mjs check` uses the [platform manifest](../tests/gallery-reviewed/manifest.json). Every Windows PNG must match its reviewed SHA-256. Linux captures use 18 exact hashes from the reviewed c462e81 artifact. The remaining five views changed since then. Obsidian enlarged sorting indicators, Nexus and Summit retain bold selected radio text, the desktop editor lost duplicate instructions, and landscape uses larger input targets.

For these five Linux views only, compare every pixel against the corresponding hash-verified Windows fixture. Require equal dimensions, identical alpha and at most two levels per RGB channel. This is the largest observed RGB difference between the two pinned renderers across the unchanged 18 scenes. The local Debian VM passed all 23 captures with the reviewed manifest unchanged. A hosted Ubuntu run remains separate. If CI fails, inspect actual changes before accepting any Linux hashes. Never generate a reference automatically in CI. The Windows job downloading Linux PNGs must pass `-Renderer Linux`.

The [historical Linux pin](../tests/gallery-reference.json) is preserved. To verify the original 16238f7 artifact use `pwsh -NoProfile -File tools/compare-gallery.ps1 -Renderer HistoricalLinux -Actual <extracted-directory>`. All modes check the public files and capture hashes.

For a publication check, run `pwsh -NoProfile -File tools/compare-gallery.ps1 -Published` after rendering. This compares directly against the existing public artwork. A channel difference above 20 counts as a changed pixel. More than 0.3% of the image or 100 pixels in a 32 × 32 tile fails. The existing artwork still differs. A successful regression check does not authorize gallery publication or docs sync. Once a new public source fingerprint is published, the comparison automatically returns to the public pixel test. Remove the transitional reference at that point.

For intentional changes, run `node tools/gallery.mjs render` and inspect every staged PNG under `.dev-tools/gallery`. Review differences against the committed images before running `node tools/gallery.mjs publish-reviewed`. Run the check again, then `node tools/gallery.mjs sync-docs ../monolith-docs` with the actual website checkout path. Commit both manifests with their PNGs. CI never updates the references.


## Previous local verification at efa300f

On Windows, the strict native check passed for the current source and generated bundle, including lint, formatting, bytecode compilation, Roblox-aware analysis, eight runtime harnesses and 111 native render cases. The 23 gallery PNGs passed their exact Windows hashes and scene inspection.

In an isolated x86-64 Debian 13 VM, the pinned Linux REE and RUR 0.21.0 binaries ran all eight harnesses and generated 111 scene-only cases and 23 full PNGs. The host evaluated the returned scenes with the repository assertions and ran the Linux gallery comparator. All passed, with 18 exact historical matches and five portable comparisons. The largest Windows-to-Linux RGB difference across the gallery was two levels per channel. Alpha matched exactly. This did not run hosted Actions or repeat Windows static analysis under Linux.

Touch play-mode coverage includes a simulated 58 px top bar, portrait mounting at 320 × 568 and 390 × 844, a launcher tap from minimized state, landscape resizing, overflowing tabs and dialog scrolling. The stability harness checks selection handoff, disabled row exclusion, directional neighbors and focus restoration on context menus across themes. Simulated inputs do not establish physical gamepad operation. Test controller A/B and D-pad navigation, cutouts, gesture insets, keyboard appearance, live orientation changes, multi-touch and performance in a Roblox client before release.


## Visual refinement verification

The visual pass supersedes the capture results above. On Windows the strict suite passed formatting, lint, compilation, bundle consistency, Roblox-aware analysis, eight harnesses and 114 native cases. The added seek case clicks the waveform at 75% and requires the corresponding timecode. The portrait harness checks input height and resize clearance. Signal Desk also checks full row visibility for Source at 320 × 568 and Mute output after a simulated drag at 390 × 844.

The local Debian VM ran eight harnesses and 114 scene-only cases. Host assertions passed. Both platforms rendered all 23 full gallery images and passed scene inspection. An independent comparison of the fresh Windows and Linux exports found identical dimensions, exact alpha and maximum per-channel RGB differences of two.

**The historical visual gate still fails.** The checks in `tools/compare-gallery.ps1` reject the new Monolith Hub on both platforms. Every Windows fixture differs from the pre-refinement manifest. The updates deliberately change shared surfaces, chrome, type and controls. The previous review pins and publication artwork remain unchanged. Review the supplied pairs before making a separate decision about reference adoption. Studio, live clients, hardware input and hosted Ubuntu CI remain open.

## Native review follow-up on b07c4c0

The local follow-up restores traffic lights and circular handles. The stability harness checks both chrome styles and thumb geometry. The touch suite now checks all six numeric fields and their spacing in seven editor layouts from 320 × 568 through 844 × 390, including 568 × 320. Windows strict verification and Debian VM runs each passed 8 runtime suites and 120 native cases. Linux used scene-only cases with host assertions. Both platforms rendered and inspected the 23 gallery fixtures. All current pairs agree within two RGB levels with matching alpha.

The existing reviewed-image comparison still stops at Monolith Hub on each platform. No reference hashes, approved PNGs or published assets changed. Review the new comparisons separately. The native renderer and emulator cannot validate a physical touchscreen, gamepad, keyboard insets or Studio client rendering.

## Original geometry comparison

The local fidelity pass compared 113 shared scenes with the pre-overhaul captures. In the OLED NativeFoundation story at 970 × 630 and 2× scale, the 124 × 60 pixel region at (1632, 148) matched the original in eight states. The replay covered entry, disabled hover, tab switch, hover, mouse down, Back, Forward hover and Forward. The stability harness checks both arrow bounds, the pill and button radii, the divider and the default section radius. Touch checks also cover hue and transparency targets.

The latest Windows and Debian runs repeated the counts above. The older approved-image comparison continues to fail on both systems. See the local Monolith-Fidelity.zip report for original, previous and corrected exports.
