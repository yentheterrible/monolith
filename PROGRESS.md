# Core experience progress

## Recovery audit

Recovered the clean `codex/core-experience` checkout at `e268df5`. The public `main` remains at `24a0eb7`. The previous strict checkpoint run passed bundle integrity, compilation, formatting, lint, type analysis, source/bundle runtime suites, performance fixtures and 46 native captures. The workspace tooling smoke passed again after recovery. Those checks establish the existing regression baseline.

| Handoff | Checkpoint status and remaining work |
| --- | --- |
| 1–2, 17, 19. Recovery, references, environment | Checkpoint and branch preserved. Existing tools and references available. WindUI upstream HEAD checked. Native references inform implementation. Studio/client parity remains separate evidence. |
| 3. Topbar | Safe-area ScreenGui ownership, slot allocator, states, icons, labels, optional fallback and runtime configuration implemented. Tooltip display and activation callback missing. Insets, overflow, priority, cleanup and real device layout unverified. |
| 4. Visibility | Desktop K, normalized modifiers, shared input, runtime replacement, default mobile launcher, policy overrides and legacy compatibility implemented. Recovery currently treats a configured key as available on a touch-only device. New input and multiple-window regressions needed. |
| 5. Motion | Native tween controller, cancellation, global/category configuration, window transitions, launcher and some control feedback implemented. Drawer, page, section, overlay and several control transitions are partial or missing. Transition style options and timeline verification pending. |
| 6. Palette | Opt-in module, updated story and basic runtime expectations implemented. README migration remains. |
| 7. Theme | Semantic keys, derived accent/contrast, Light and some live bindings implemented. Several declared roles and interaction surfaces still need consumers and verification. |
| 8. Appearance | Defaults, window/family/item inheritance, typography and row geometry, custom navigation and runtime updates exist. Coverage varies by control. Extension ownership docs and advanced customization gaps remain. |
| 9–10. Branding and chrome | Optional independent branding, runtime logos, five chrome styles and configurable controls implemented. Runtime and visual regression coverage pending. |
| 11. Mobile | Auto horizontal/compact navigation, responsive geometry and touch slider baseline exist. Requested viewport matrix, clipping review, rotation, virtual keyboard, launcher placement and overlay usability need evidence. |
| 12. Existing components | Legacy regression suite passes. Per-family appearance, interaction and layout review remains. |
| 13. WindUI | Current source available at `d2c9bac`. Capability comparison and verified differences pending. |
| 14. Performance | Scoped resources and baseline emulator count fixture available. Measure after changes. Roblox heap, connection count and frame timing need separate evidence. |
| 15–16. Visual and engineering checks | Existing suites pass. Overhaul-specific captures, motion sequence and focused regressions pending. |
| 18. Deliverables | Recovered standalone bundle is current. Rebuild after changes, update docs and examples and keep evidence linked here. |

First implementation milestone is launcher placement and recovery. Follow it with motion, theme and customization, then the native device matrix and final review. Keep checkpoints local.

## Verified landscape sidebar milestone

The owner confirmed that landscape retains the left sidebar. Automatic navigation now uses a centered window with a narrower permanent rail on landscape phones, the standard sidebar on tablets and desktop, and the drawer in compact portrait. Horizontal navigation remains explicitly selectable. The landscape view uses the established Monolith branding and traffic-light controls. Dropdown row count adapts to the space beneath the trigger. The default topbar button contains one centered stone and no text. The example no longer contains the earlier placeholder name.

The work includes the recovered launcher and motion follow-through in `Launcher`, `Topbar`, `Mobile`, `Motion`, `UI`, `Window` and the affected components. It adds activation callbacks, launcher tooltips, safe-area fallback, motion for navigation and overlays, keyboard-aware page sizing, and live appearance updates for additional controls. Programmatic dropdown dismissal remains synchronous for callers.

- `tools/check-native.ps1 -StrictTypes` passed with 53 PNG captures and strict analysis. Native play scenes verified the sidebar at 667×375, 844×390, 852×393, 932×430 and 1024×768, the compact drawer layout at 390×844 and 320×568, and one centered logo across all seven touch fixtures. Desktop scenes at 1120×760, 1440×900 and 1920×1080 retained the sidebar.
- The source and bundle engine tests, standard component suite, and new core experience fixture passed. The latter covers shortcut configuration, logo replacement, chrome icons, appearance inheritance, rapid tab switching, interrupted/reduced motions, shared topbar cleanup and slot overflow. Device replays separately exercised a modifier shortcut, focused text input, touch toggle, and fallback placement.
- Before and after, the same emulator benchmark recorded peak descendant counts of 449, 5,209 and 5,536 for the three workloads. All had zero retained descendants. These are instance counts, with no inference about client memory, connection counts, FPS or latency.

The native renderer and emulator evidence do not establish Roblox client behavior on real devices. Remaining work from the broader handoff includes real client Core UI and keyboard validation, full per-component appearance and chrome variant review, and the detailed WindUI comparison. The earlier layout checkpoint is preserved in Git history. No branch was pushed.

## Mobile window sizing and resize

The default touch window is smaller while retaining the landscape sidebar and portrait drawer. The bottom-right grip stays visible on touch devices with a 44-pixel hit area. Horizontal and vertical drags resize each axis independently with the top-left corner anchored. Geometry clamps to the safe viewport and to orientation-specific minimum sizes. Portrait and landscape retain independent sizes and use the existing optional geometry storage without changing the desktop size.

Native touch replays at 844×390 changed the default 701×262 window to 621×262 and 701×214. A diagonal drag reached the minimum and then enlarged both dimensions again. At 390×844 a vertical drag changed 339×510 to 339×462. Source and bundle fixtures cover rotation, geometry storage round trips and maximize/restore. Physical device feel remains unverified.
The strict native suite passed with 59 captures, including the six mobile sizing and resize cases.

## Landscape tab fit and preview gallery

Short landscape windows prioritize the tab list. The sidebar condenses its header while keeping the tabs vertical. At the shortest size the window controls move to the titlebar and the sidebar reserves the full height for tabs. The resize floor accounts for the visible tab count and safe area. Lists beyond five entries scroll, and selection stays reachable.

The strict suite passed with 62 native captures. Touch replay kept all five tabs inside the resized sidebar and selected the fifth tab at 667×375 and 844×390. A nine-tab replay swiped to and selected the last tab. Source and standalone bundle checks also passed. Physical device testing remains unverified.

A local gallery at `.dev-tools/previews/index.html` links the 62 regression captures and eight extra views of the drawer, launchers and appearance. Playwright confirmed that all 70 PNGs loaded.

## Optional navigation and native application showcases

The audit found working categories, optional branding, scoped nested components and a shared icon registry. Passive group headings, consistent mixed-icon alignment, independent section separators and a page-level custom content host were missing.

- Groups now share the existing navigation tree and scroller. Headings, spacing, dividers and icons can be configured independently. The desktop and landscape sidebars keep the left rail. The portrait drawer uses the same groups and preserves room for page titles. Fully unbranded sidebars reclaim the header area.
- The existing icon catalogs remain available. Default interface glyphs use theme colors and consistent footprints. Text-only navigation, sections without headers or dividers, section style inheritance and a bare page with scoped custom content are public options.
- Relay demonstrates a broadcast workflow with grouped destinations, a mixer, a cue sheet, overlays and profile actions. Northline demonstrates light tokens, text-only navigation, independent branding and custom content. Quick note demonstrates a window with a custom editor and minimal chrome. The focused component stories remain available.
- The strict native suite passed with 77 captures, including touch replays that opened the last grouped destination in landscape and portrait. Source and standalone bundle harnesses passed. Both Luau examples in the navigation guide executed in the emulator. Playwright loaded all 21 PNGs in the local application gallery at `.dev-tools/applications/index.html`.
- The emulator's three original stress workloads peaked at 445, 5,205 and 5,520 descendants. All retained zero descendants after destruction. Roblox asset delivery required authentication for the catalog textures. The gallery labels the separate artwork renders built with pinned assets. Physical-device behavior, native memory, and authenticated texture delivery remain unverified.

## Roblox game UI showcases

Monolith Hub, Compact Hub, Minimal Window, Mobile Hub, and Component Showcase replace the productivity examples. They exercise grouped, horizontal, vertical, and hidden navigation, game display preferences, a server roster, optional branding, session-only configurations, and all built-in component families. The README and navigation guide use the new examples and captures.

The strict suite passed with 86 native captures. Both documentation snippets ran in the emulator. Additional native replays toggled the minimal hint, opened the camera dropdown at 320 × 568, changed the touch slider from 70 to 91, and confirmed the preset save message. The Studio place built with Rojo. Playwright loaded the extracted gallery's 35 image entries, backed by 34 PNGs. The offline Media capture omits the model and authenticated Roblox textures. Physical-device behavior remains unverified.

## Visual recovery

The history review confirmed that `c4bc1e3` changed the showcases while leaving the library and distribution intact. Earlier and later gallery captures exposed both showcase density problems and existing issues with the inset rail, muted boundaries, and fixed-size overlays.

The revised defaults integrate the sidebar, reduce shadows and gradient layers, and clarify title and input hierarchy. Hub adds explicit player and session context, working setup links, and dense window settings. The compact portrait titlebar gives long titles their own row when needed. The color editor uses two columns in short landscape viewports. The visual QA pass also corrected low-contrast slider thumbs in the Light theme and added chevrons to navigation rows.

The strict suite passed with 94 native captures, including fully visible final rows after touch swipes at 320 × 568 and 844 × 390. Other replays selected a horizontal tab and applied a color preset in landscape. Source and bundle stress fixtures peaked at 440, 5,200 and 5,500 descendants, compared with 445, 5,205 and 5,520 before recovery. All runs retained zero descendants after teardown. These are emulator instance counts.

The ZIP at `.dev-tools/Monolith-Visual-Recovery-Previews.zip` contains 42 refreshed native PNGs and two before captures. The final gallery images were reviewed individually. Playwright opened all 46 entries after extraction. The largest native runtime limitations remain physical touch, soft keyboards, authenticated image loading, model pixels, and client timing.

## Original visual identity restoration

The supplied Appearance reference matches the Native Foundation story introduced in `56654ee`. Restored the historical visual defaults and inset navigation while retaining grouped navigation, responsive resizing, the narrow portrait title row, and the landscape editor. Regenerated the 1120�760 appearance capture from Luau.

## Release checkpoint 1

The branch recovered at dc38589. Restored readable recovery instructions and fixed notification reflow when progress is added or cleared. The source/bundle assertion suite now exercises all 40 registered component constructors, including the TextInput alias. This establishes constructor and behavior coverage, with individual input-device and asset restrictions recorded in the release guide.

Strict validation passed with 94 native renders. Inspected the original Appearance scene, desktop and compact notification stacks, mobile topbars, and the dense portrait settings page. The creation/destruction fixture peaked at 445, 5,205 and 5,520 descendants, with zero retained, matching the starting tip. The compact dropdown can overlap its own trigger at 320 pixels when all six rows are requested. The next cycle targets that placement.

## Release checkpoint 2

The compact drawer dropdown now sizes its visible rows to the larger available side of the trigger. The 320 × 568 native check verifies that the menu leaves its trigger visible and the canvas still scrolls. A separate touch replay selected Project 0984 and dismissed the menu. The 1920 × 1080 Appearance preview retained the original eight-pixel inset sidebar.

The final strict suite passed all 94 native captures, formatting, lint, compilation, Luau LSP, source and distribution runtime checks, and lifecycle fixtures. Component behavior coverage spans all 40 registered constructors across the harnesses. Existing replay and engine checks cover window controls, visibility shortcuts, touch resizing, launcher stacking and cleanup, and style inheritance. The performance fixture remained at 445, 5,205 and 5,520 peak engine descendants with zero retained. See docs/release-verification.md for the real-client checklist and public release constraints.

## Landscape-only mobile presentation

Touch portrait now suppresses the Monolith window, overlays, and launcher. Rotating back preserves the logical open state and landscape geometry. The host experience still controls orientation. The strict suite passed with 83 native captures, including portrait suppression at 320 × 568 and 390 × 844, and the source and bundle rotation fixture passed.

## Landscape top bar clearance

Embedded touch landscape windows fit the Roblox core UI safe area even when their parent extends behind the top bar. Taller landscape viewports show more content at the original control sizes and keep the eight-pixel inset sidebar.

At 956 × 440, the Hub and Appearance windows start at y=82.5 with a simulated 58-pixel top bar. The Hub gains 31 pixels of height, and a touch replay brought the final Appearance row fully into view. Strict verification passed with 85 native captures, including both iPhone-sized windows. Physical iPhone behavior remains unverified.

## Desktop and landscape preview review

Reviewed the eleven desktop and mobile gallery states. The Hub uses a shorter accessibility label and a tighter session heading. Grouped navigation rows expose the section material and dividers, with the historical disclosure arrow by default. A supplied Controls list overrides the arrow. Short touch landscape viewports show one notification at a time through the existing queue.

The strict native suite passed with 85 captures. Additional input replays opened Visuals from the setup row and dismissed two successive notifications to reveal the queued progress and warning states. The local ZIP contains fourteen reviewed PNGs. Physical device behavior remains unverified.

## Sidebar icon refinement

Refined the built-in sidebar glyphs with lighter strokes and round sun and gear centers while retaining their original tile treatment. Each glyph reuses precomputed segment geometry. The icons render from Roblox UI primitives without a texture download.

Reviewed desktop Hub and Appearance, iPhone-sized landscape Hub and Appearance, and a 667 × 375 touch capture. The Hub sidebar went from 103 to 95 nodes in the renderer scene on desktop and mobile. Strict checks passed with 85 native captures. The existing emulator stress tests retained zero descendants after teardown. Frame time on low-end hardware remains unmeasured.

### Sidebar pixel alignment

The built-in tab glyphs now use a whole-pixel origin inside their original 25-pixel tiles. Vertical and horizontal segments use one-pixel edges at the default scale. Reviewed native captures at 1440 × 900, 956 × 440, and 667 × 375. The Hub retained 95 rendered icon nodes, with no texture downloads or per-frame alignment work. Strict checks passed with 85 captures. Frame time on physical low-end devices remains unmeasured.

## Release stabilization cycle 1

A timed notification could expire while hidden when a narrower embedded surface reduced the visible stack. Its timer now pauses when the stack or the touch portrait policy hides it and resumes with the remaining time. The new source and bundle fixture reproduces the prior expiry and verifies resumption and cleanup. The 1280 × 720 native story shrinks its embedded host from 840 to 570 pixels and captures the restored notice after the first one dismisses.

The workspace smoke and strict product suite passed, including 89 native captures. Inspected the notification replay and the required viewport spread from 320 × 568 through 2560 × 1440. The dedicated portrait mobile captures correctly suppress Monolith. Continue reviewing dense controls, independent scroll regions, dialogs, and the full component and theme matrix before replacing public screenshots. Physical input, native keyboard behavior, and device performance still need client testing.

## Release stabilization cycle 2

Reproduced stale modal action colors by changing the theme while a dialog was open. Primary and secondary actions now follow their semantic theme colors. Dialog text uses the same width for measurement and wrapping, and its scrollbar uses the muted text color for contrast in the Light preset.

Source and bundle assertions passed. The strict suite passed with 91 native captures. Inspected the themed desktop dialog and the 844 × 390 touch replay. The replay reaches the end of the description while the action buttons stay below the scroll region. Next, exercise sidebar and main content scrolling in the same landscape session and complete the public preview inventory before regenerating it.
