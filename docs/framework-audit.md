# Framework audit before showcase production

**Decision.** Proceed with composing and reviewing new offline scenes. Hold final artwork approval until each composition, its real assets and its interaction sequence have been checked. Client compatibility and real-device performance still need separate evidence.

## Why the windows looked alike

The strongest constraint was the choice of layouts in the collection. At `16238f7`, [the catalog](../tools/collection/catalog.py) assigned 27 of 40 desktop views to Sidebar and 13 to Horizontal. [The story](../examples/film/Collection.story.luau) set Compact density throughout, picked between two sidebar widths, left the 664-pixel content cap and 680 × 360 minimum in place, and reused an equal-column split. A requested 640-pixel desktop width could become 680. A larger frame could gain margins while the central workspace stayed the same width. The archive manifest documents broad component coverage, which doesn't measure layout diversity.

I compared the existing collection overview and landscape examples by shape, then checked the public gallery against fresh native renders. Removing color makes repeated outer frames, shared row rhythm and equally weighted panes particularly apparent. Drift's uninterrupted plots and the compact horizontal controls already demonstrate different structures. The practical test for future scenes is to identify the task and first action without the accent or app name. Use the [design gate](../DESIGN.md) and [reference inventory](competitors.md) for hierarchy, contrast, density, focus and distinctiveness. No reference implementation or promotional assets were imported.

The original product work from PR #1 is represented in main. The Linux work in #2 and #3 at `cad4794` provided historical context. No historical branch was merged. Compared with the older per-role lighting profiles, `27b0788` separated light response from palette choice and `5d7fa28` refined wallpaper and touch behavior. The older public images have stronger gradients on some nested surfaces. The current separation keeps text and charts easier to scan, and the current color editor has better clearance. Reinstating those profiles globally would also reintroduce shading on neutral surfaces.

## Composition and adoption

Start with the package in `src` or the standalone ModuleScript in `dist/Monolith.luau`. Require it once, call `CreateWindow(parent, options)`, then create tabs, sections and controls. The entry module is frozen. The bundle generator resolves the same 45 modules. See [working layout examples](navigation-and-appearance.md#building-a-narrower-panel-or-a-wider-workspace).

| Need | Available path and limits |
| --- | --- |
| Utility or inspector | Use None, Compact or Horizontal with explicit size bounds. A single tab works without a rail. None still has a title row. Choose a restore path before removing controls. |
| Complex navigation | Auto, explicit Sidebar, search, categories, dividers, groups, nested tabs and horizontal scrolling cover most cases. Sidebar width accepts 148–300. The Custom renderer receives a 44-pixel-high host, window and cleanup scope. Icon-only controls can go there. There is no dedicated narrow vertical icon-rail preset. IconLayout controls glyph placement. |
| Wide or dense pages | Set MaxContentWidth explicitly, budget for padding, and allocate widths by relative importance. LabelFraction, FullWidth, selected control Width options and automatic row stacking address different needs. Comfortable and Compact density, typography, gap, padding and radius remain configurable. Very long labels still need localized review. |
| Identity | Configure branding mark, title, subtitle, catalog or custom icons, title actions, optional history and window controls. Use TrafficLights, Minimal, Windows, Custom or None. Geometry and appearance overrides have distinct scopes. A row radius does not replace the entire frame silhouette. |
| Extension | Prefer public section constructors, groups, TabBox, Row, NavigationRow and Statistic. Use Tab:Content for owned bespoke content and Section:Container for a framed extension. Keep registrations scoped and close a window with Destroy. |
| State and integration | Give persistent controls unique IDs. Use GetValue, SetValue, OnChanged and profiles rather than reading widget text. Silent updates can avoid callback loops. Invalid construction can raise, while several runtime setters return a failure and reason. Public option typing remains partial. Test both paths when adding API examples. |

## Changes and tradeoffs

- `9b4e14f` updated Layout, Navigation, Window and Components. A failing emulator assertion reproduced a dropdown remaining over another nested page. Changing an active, visible nested page now releases its focused input, closes the popup and cancels key capture and held bindings like a main tab switch. Invalid and repeated selections leave the menu alone. The nested strip uses creation order and the existing scroll reveal logic. Failed container callbacks, invalid nested styles and invalid tab groups release temporary wrappers or avoid ownership entirely. `2f66f33` keeps the protected void callback valid under strict analysis.
- `76c2c59` updated Controls, Theme, Material, Window and Components. The Light fixture showed black text on a dark blue primary action when the window accent was pale. The button now derives foreground and interaction colors from its actual fill. Explicit state colors still win. Section was an accepted but unused pigment. It now follows the regular Surface recipe, inherits through groups, and can be overridden locally. Rows and statistics respect inherited colors. Containers follow the control fill unless given a custom background.
- `e2f1ca0` updated Geometry and Layout. Optional ColumnWeights enables master/detail layouts. The smallest column determines the stacking breakpoint. A native render exposed fractional offsets truncating a gap and wrapping a pane early. Rounding gap deductions up corrected the wrap. In the 929-pixel fixture, panes measure roughly 612 and 306 pixels with a 10-pixel gap. At 669 pixels they stack. Small desktop panels can explicitly opt into a 360 × 240 floor in three navigation modes. No global density reduction.
- `bb221af` updated AdvancedControls. A repeating stop position overflowed into the next field and a fractional angle escaped its box. The editor now shortens unfocused numbers, exposes precision on focus, and keeps unchanged values on Apply. Very close stops can look identical until focused.
- `1dd022a` bounded Window history. Two tabs and 300 switches retained 301 visits, including the initial one. Windows now keep the latest 128 including the active visit. This is a deliberate limit on older Back destinations. Hiding the buttons still permits programmatic navigation. Tests cover branching, removal and both directions.
- All runtime changes include a regenerated distribution. The regression harness, layout and gradient stories, input replay and suite registrations live in [tests](../tests) and [check-native.ps1](../tools/check-native.ps1). No collection, example, public PNG or third-party source changes.

## Visual and interaction review

The six presets retain their distinct roles. Graphite keeps neutral layering, Midnight cool depth, Slate a muted rail, Light dark text and bright surfaces, HighContrastDark a stronger outline and OLED an untinted black foundation. The 112-degree Foundation light, Glass overlays and sidebar, quiet Surface layers, and more opaque Elevated dialogs remain distinct. Untinted black suppresses foundation transmission. Neutral rails stay neutral. Tint and wallpaper opt into different compositing. Local color overrides change pigment without replacing edge lighting, strokes or shadows. Verify explicit colors together, since a local fill cannot guarantee readable caller-supplied text.

Reviewed the [39-constructor inventory](release-verification.md#component-checks) against Controls, StandardControls, AdvancedControls and DataControls. The stability fixture cycles all component pages, presets and profile save/load for source and bundle. Visual checks sampled populated states and isolated editors. This is not an exhaustive cross-product of states, input devices and themes.

| Area | What was checked |
| --- | --- |
| Buttons, toggles and selection | Checked primary fill contrast before and after, disabled actions, check and mixed marks, segmented selection, radio stacking, press release and input focus across a theme switch. Native icon masks and missing icon fallback are asserted separately. |
| Numeric and text input | Reviewed range endpoints, single slider replay, keybind cancellation, number and stepper alignment, input placeholder and multiline wrapping, label and heading hierarchy. The compact monitor mix exposes five scrollable nested tabs. |
| Search and collections | Checked filtered selection, menu positioning, selected mark on Project 0985, recycled 1,000-option menu, tree disclosure, list selection, table filters, chart labels and progress. Paging and pooling address different collection types. There is no assumption of universal virtualization. |
| Editing and overlays | Checked repeating decimals before and after, exact Apply, compact color fields, command palette focus, tooltip, keyboard context action, notification placement and scrolling landscape dialog with fixed actions. |
| Content and feedback | Inspected seven populated component pages, loading, empty and error feedback, image slots, viewport camera changes and rendered test geometry. Authenticated images can be missing offline. CodeViewer and Console behavior is covered by runtime fixtures. |
| Responsive composition | Inspected 432 × 322 OLED, wide and stacked Light, branded sidebars, horizontal navigation, compact desktop simulations, touch landscape tab overflow, resize limits and mobile color editing. The earlier portrait suppression was removed. Touch play-mode fixtures cover portrait mounting and launcher restoration. Physical phone validation remains open. |

Scope cleanup, keyed motion cancellation, conditional input handlers and limited dropdown rows remain in place. No frame loop was added. GUI descendant counts measure attached instances. They cannot establish Lua heap retention, GPU memory, FPS or device responsiveness.

## Verification record

Linux x86-64, Luau and Roblox-aware LSP with the repository definitions, Roblox Engine Emulator and Roblox UI Renderer 0.21.0, software Vulkan and the checksum-verified r-object 0.31.0 worker. All images here refer to internal offline checks. No HTML approximation or image adjustment was used to establish correctness.

| Check | Evidence |
| --- | --- |
| Package | `node tools/bundle.mjs --check` verified 45 modules and 1,249,741 bytes. StyLua, compilation and LSP passed. Selene reported zero errors and warnings using its cached Roblox standard library after the refresh failed. |
| Runtime | All eight REE invocations passed. The existing lifecycle workloads reported peaks of 450, 5,210 and 5,540 GUI descendants for 1 × 20, 1 × 300 and 4 × 75 toggles respectively. Both builds returned to zero after each teardown. The separate three-sample WindUI comparison exercised empty, 25, 100 and 300 mixed-control workloads. Both returned to zero. No speed comparison inferred from virtual clocks or concurrent process timings. |
| Native review | `tools/check-native.ps1 -StrictTypes` completed 106 PNG cases and corresponding scene assertions. The suite rejected no missing fonts. Inspected both orbit views with the worker, alongside the component and interaction samples above. Unavailable catalog images in offline media slots remain a delivery risk. |
| Gallery | 23 Linux native pairs matched the pre-audit captures exactly. The comparator rejected a substituted dialog with an internally consistent capture manifest. The portable BGRA path also accepted 23 equal pairs and rejected the substitution. |
| Preservation | Checked SHA-256 of the existing ZIP and offline HTML against their starting values. No promotional asset was regenerated. Public preview files, their manifest and the separate documentation site are unchanged. |

### Gallery drift

[Native checks on the starting revision](https://github.com/yentheterrible/monolith/actions/runs/50458994090) passed rendering and Windows verification but failed comparison. Both hosted and local direct comparisons reported 78,515 changed Hub pixels. For example, the published sidebar says “Main” and the current source says “Overview”. Drift dropped its sidebar and gained chart annotations. Lighting and accent behavior also changed before this audit.

`e09c792` adds Linux decoding to `tools/compare-gallery.ps1` and separates regression from publication. The regression reference records the exact file hashes of unmodified `16238f7` renders, captured before editing. A change of even one byte fails that gate. The historical PNGs remain intact. Direct publication comparison still fails, as expected. Follow [the verification instructions](release-verification.md#native-gallery-checks) when deliberately updating the published gallery. No threshold was relaxed.

## Remaining work

1. For each new application, start from its task and layout needs. Set content width and minimum bounds deliberately. Check the first useful action at desktop and landscape sizes before generating batches. Recheck any color combinations supplied by the caller.
2. Test Studio and real clients with authenticated image assets, gamepad focus, mobile keyboard, physical gestures, rotation, safe insets and text scaling. Measure memory and frame timing there. The offline suite cannot supply that evidence.
3. Review the stale public gallery separately before a docs release. Retain the existing publication gate and sign off on each changed view. See [release requirements](release-verification.md#outstanding) for license and API typing work.
