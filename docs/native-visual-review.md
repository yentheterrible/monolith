# Native settings foundation

The focus is one Monolith preferences window with existing controls. The attached Raycast settings screenshot establishes the visual target for grouping and density. Its measured window crop is approximately 1562 × 1093, with a 28.4% inset rail. Monolith's desktop window now measures 826 × 510 with a 190 px rail, its own chrome, brand mark, and blue-gray tint. The 1120 × 760 capture viewport is held constant for comparison. [Reference measurements](launcher-reference.md)

## Reference principles

- **Raycast.** A stable leading edge and right-aligned values make a dense list scannable. Quiet surface steps and in-group rules convey grouping. Reuse the same control treatment across the window and reserve icon tiles for places where they help identify a destination. [Raycast native UI system](https://developers.raycast.com/api-reference/user-interface)
- **Linear.** Treat the chrome and content as a shared grid. Align headings, icons, and hit targets optically, reduce the number of competing surfaces, and let selected and active elements carry the strongest contrast. [Linear redesign](https://linear.app/now/how-we-redesigned-the-linear-ui) · [Linear refresh](https://linear.app/now/behind-the-latest-design-refresh)
- **Apple.** Use regular body text, distinguish supporting text by size and emphasis, and preserve readability on dim surfaces. Keep symbols simple and consistent in apparent weight. Visual group boundaries should follow alignment and proximity. Interactive states need a visible difference in addition to tint where practical. [Typography](https://developer.apple.com/design/human-interface-guidelines/typography) · [Layout](https://developer.apple.com/design/human-interface-guidelines/layout) · [Color](https://developer.apple.com/design/human-interface-guidelines/color) · [Icons](https://developer.apple.com/design/human-interface-guidelines/icons)
- **WindUI and Roblox.** WindUI composes rows with `AutomaticSize`, `UIPadding`, and `UIListLayout`. Its creator uses semantic theme bindings and tweens, and its visual components use image layers for richer surfaces and atlas rectangles for symbols. Monolith uses the layout instances, regular and medium Builder Sans, native rounded frames, a rail gradient, and a border on the window and menu. Native toggle and slider geometry keeps resting states visible without remote textures. [WindUI creator](https://github.com/Footagesus/WindUI/blob/main/src/modules/Creator.lua) · [WindUI row construction](https://github.com/Footagesus/WindUI/blob/main/src/components/window/Element.lua) · [Roblox appearance modifiers](https://create.roblox.com/docs/ui/appearance-modifiers)

## Render review

| Criterion | Defect and revision |
| --- | --- |
| Typography and hierarchy | Baseline body and section titles had similar emphasis. Body copy now uses regular 16 logical px and supporting copy uses regular 14. Section headings and the page title use medium at 18. The native font has a different visible ink profile from the reference. |
| Spacing and alignment | Headings and row labels previously jumped horizontally. The focused page aligns both on a 12 px inset. After the first render showed some rows reading as one slab, fine inset rules were added and their centering checked in a later render. |
| Proportions and surface contrast | The window keeps a single edge line, a separate inset rail, and tonal group surfaces. Idle destinations sit directly on the rail. Selection uses one neutral fill. The sparse fixture leaves open space under the settings. |
| Icon quality | The broader baseline had blank remote atlas textures in both offline and online renderer runs. The focused fixture uses text navigation and only shows marks that actually render, including the Monolith mark, dropdown chevron, and selected-option check. Catalog delivery still requires Studio verification. |
| Control consistency and states | The dropdown no longer relies on padded text to offset its chevron. The first open-menu capture showed three separate button fills and a window-wide scrim. The revised menu uses flat, left-aligned rows with hover fill and a check for the current option. Pointer replay also exercised the toggle and tab selection. |
| Overall and narrow layout | The desktop capture shows more consistent alignment and quieter grouping. The 480 × 720 capture still shrinks the entire desktop frame to about 47%, yielding roughly 7.5 px body text. That layout is too small for comfortable touch use. Touch reflow, focus visibility across input modes, and Studio texture delivery remain open. |

## Compact window revision

The previous desktop frame had too much empty space around six rows. The 826 × 510 frame gives its content a larger share of the window. Title, section, body, and description roles now use 27, 21, 18, and 15 logical px. The two settings groups have a clearer tonal step from the window background. The titlebar uses 30 px buttons with drawn symbols, and the page title shares the content inset. The default sidebar has five built-in navigation symbols drawn using native Roblox Frames. The first compact render showed empty icon tiles when image loading was incorrectly reported as complete. Drawing these five symbols directly corrected that failure and keeps custom registries on their existing image path. The dropdown now shares its width and text inset with its menu, and the open state changes the border and chevron direction.

[Final native settings](previews/NativeFoundation.png) · [Open dropdown](previews/NativeFoundationMenu.png) · [Luau story](../examples/NativeFoundation.story.luau)

## Floating desktop revision

The compact version still used square window buttons, two conspicuous history buttons, and flat opaque layers. The revised showcase uses traffic-light controls with hover glyphs, a translucent gradient shell with rounded edges, and a native soft drop shadow. The sidebar integrates inactive destinations with its surface while retaining the native navigation marks. The settings groups keep a visible tonal change and quiet internal rules. Command palette influence appears in the transient menu, selected rows, and shortcut pill. The showcase exercises existing controls.

The color editor uses a rounded saturation field, visible checkerboard and hue tracks, a distinct Apply action, and an inset footer rule. The initial floating-window render exposed history controls that still read as two separate squares. The second pass put them into one neutral capsule. Open-state renders also exposed undersized editor captions, which were increased to 13 logical px and reviewed again.

The smoky effect comes from alpha, tone, and shadow. Roblox's post-processing blur affects the rendered world and does not blur GUI behind a particular window. The demo background is a native gradient mounted only by the showcase story. [Roblox drop shadows](https://create.roblox.com/docs/reference/engine/classes/UIShadow) · [Roblox post effects](https://create.roblox.com/docs/reference/engine/classes/PostEffect)

[Floating window](previews/NativeFoundation.png) · [Dropdown](previews/NativeFoundationMenu.png) · [Color editor](previews/NativeFoundationColor.png)

## Backdrop and control refinement

The newer Raycast references use a near-black backdrop with broad reflected highlights. The native showcase now uses a darker diagonal gradient with localized cool highlights while keeping the existing proportions, titlebar, and shadow. This backdrop belongs to the showcase story.

The first render showed the color editor's action buttons too close to its lower edge. The final render has a separated footer, labelled previous and current swatches, compact clipboard glyphs with tooltips, and distinct RGB, HSV, hex, presets, and recent areas. The dropdown uses a softer resting fill and resolver-backed Lucide check and chevron. The slider's track grew from 101 to 147 logical pixels, with a 13 px thumb and aligned numeric value. The denser companion showcase exercises overflow, nested groups, and additional existing controls.

Visual evidence is from native Roblox UI Renderer captures. Renderer input replay selected a dropdown option and verified color Apply and Cancel. The color editor's measured panel bounds were `434, 84, 382, 480` in a 1120 × 760 viewport and approximately `56, 8, 322, 404` in a 480 × 420 viewport. The narrow panel fits, with reduced text size. The separate engine fixture asserts custom asset IDs flow through tab, section, and component ImageLabels and that a disabled dropdown is non-interactable. Real Studio texture delivery and system clipboard integration remain unverified.

## Shared material system

The native shell, sidebar, section bodies, dropdown, and color editor now use the same role-based material implementation. The window retains the blue-gray tint and geometry. Materials apply alpha to the surface only, preserving solid text and icons. The shared Popup role also provides the styling entry point for future dialogs, notifications, and command UI.

Roblox provides native alpha compositing, gradient fills, borders, and soft shadows. The lighting gradient is authored surface shading. It does not sample the image behind the window. Roblox post-processing blurs the rendered world, and CanvasGroup applies group tint and opacity. Neither supplies per-window backdrop blur. The library creates no wallpaper or global post effect. [UIGradient](https://create.roblox.com/docs/reference/engine/classes/UIGradient) · [UIShadow](https://create.roblox.com/docs/reference/engine/classes/UIShadow) · [Post effects](https://create.roblox.com/docs/environment/post-processing-effects) · [CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup)

The first busy-background capture exposed bleed-through from underlying labels in the color editor. The second pass reduced transmission in the popup and raised the shell opacity to 0.87. For the default material, contrast sampled from the final screenshots using the intended text colors and nearby rendered background pixels was **7.74:1 to 9.76:1** across the dark, bright, and busy window captures. The color editor's three sampled secondary captions were **8.87:1 or higher**. These figures describe selected text roles and positions in the renderer rather than a full accessibility certification.

[Dark](previews/NativeFoundation.png) · [Bright](previews/NativeMaterialBright.png) · [Busy](previews/NativeMaterialBusy.png) · [Dropdown over bright](previews/NativeFoundationMenu.png) · [Color editor over busy](previews/NativeFoundationColor.png) · [Opaque with effects off](previews/NativeMaterialOpaque.png)

### Neutral palette revision

The blue-gray tint is concentrated in the 231 px sidebar, which occupies 28% of the existing 826 px window. The main shell and groups use neutral charcoal, with a restrained highlight near the upper edge. The dropdown and color editor share an approximately 98% opaque popup material at the default setting. The brand mark is a single faceted pillar drawn with native UI. The three latest captures use an identical plain charcoal backdrop.

[Window](previews/NativePlainWindow.png) · [Dropdown](previews/NativePlainDropdown.png) · [Color editor](previews/NativePlainColorEditor.png)
