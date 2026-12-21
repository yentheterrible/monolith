# Monolith visual reference

The Appearance window in the Native Foundation story is the reference for Monolith’s default styling. The story and its backplate date to `56654ee`. The current design keeps the inset navigation and makes the main controls more opaque.

[Native Foundation story](../examples/NativeFoundation.story.luau) · [Graphite preview](previews/Theme-Graphite.png)

Graphite uses the original `#72B4F1` accent, translucent materials, fine borders, inset sidebar, accent-colored selected icons, and bold Builder Sans headings. The backdrop belongs to the story. Applications still control their own background, theme, materials, branding, and navigation.

Popups are opaque by default. OLED uses a black base and a neutral near-black sidebar. Light uses brighter neutral surfaces and a softer shadow. High Contrast Dark suppresses wallpaper imagery. Custom accents tint selected controls and navigation in the other built-in themes. Supply `Selected` to choose that fill explicitly. See [wallpaper contrast and automatic colors](navigation-and-appearance.md#contrast-automatic-colors-and-blur).

Grouped and horizontal navigation, touch resizing, and the landscape color editor remain available. Portrait touch uses a navigation drawer and reserves space below scrollable content for the resize grip. Landscape reserves that space at the trailing edge.

## Materials

Monolith assigns a material by function. Theme colors still come from the existing roles, so changing `Dropdown` changes the menu color without changing its depth or opacity.

| Material | Where it appears | Treatment |
| --- | --- | --- |
| Foundation | Main window and page backdrop | Subtle directional light and a broad outer shadow. OLED keeps a pure black base. |
| Surface | Settings groups and content panels | Nearly opaque fill with a broad diagonal highlight, shaded return and fine edge. Nested groups draw one surface per group. |
| Glass | Sidebar, menus, dropdowns, tooltips and popovers | Directional highlight and fine rim. The sidebar admits some background color. Floating panels stay opaque by default for readability. |
| Elevated | Dialogs, color editor, command palette, notifications and focused inputs | Stronger separation from the background. Focused inputs keep their own fill and gain a focus ring and a small shadow. |

Surface lighting is on by default. Set `Material.SurfaceLighting = false` to retain uniform group fills. Explicit section pigments stay on the background property and receive a neutral lighting multiplier.

Use `Material.Opacity`, `SidebarOpacity`, `GroupOpacity` and `PopupOpacity` in the window options for independent opacity control. `Opaque = true` takes precedence. `Lighting`, `Shadows` and `Borders` control decorative effects. The focus indicator stays visible when borders are off. Shadows are optional on hosts without UIShadow support. Glass uses native fills, highlights and edges and requires no blur API.

## Layout and input

The color editor keeps six numeric fields in two groups. On short portrait screens, hue and transparency keep separate full-width targets. Temporary feedback uses the title area. The color well reclaims empty history space on desktop and compact screens. In low landscape layouts the actions sit below the well when recent colors are present and below the presets otherwise. Hue and transparency show numerical readouts. The handles remain inside the tracks without limiting the drag range. A large editor centers when its trigger is outside the window or no adjacent position fits.

The command palette fits up to six whole result rows above the keyboard. Page controls stay in place on the last page. Narrow results can place the category alongside the description. Open the details button or press F1 for full text.

Standard row buttons, single-line fields and pickers default to 32 logical pixels tall. In portrait touch and on landscape touch tablets with a viewport of at least 1024 × 560, Monolith constructs those controls with 44-pixel targets. Switches and checkboxes keep their compact artwork inside a larger button. Explicit control height overrides still apply to buttons and inputs. Group descriptions default to 16 pixels.

On touch screens a slim scroll indicator stays visible while content extends beyond the page. It follows the current scroll position and disappears when the page fits. Dropdowns can also open beside the trigger to fit more full-height choices and keep window controls visible. Popups reposition when the on-screen keyboard changes the usable area.

Traffic lights are the default window controls. Use `WindowControls = { Style = "Monolith" }` for compact keys. Switches use a 40 × 22 track with a circular 16 px thumb. Single and range sliders use circular 13 px handles. The default window uses a 22 px radius with a 16 px inset rail. Section bodies use 13 px and row actions and navigation tabs use 8 px. The desktop history pill is 62 × 28 with a 14 px radius and a centered pair of 30 px targets. Compact navigation retains two 44 × 40 targets. A raised index marks the selected navigation destination on the leading edge, or below the text in horizontal navigation. Builder Mono numerals are used for slider readings, progress, chart axes and color channels.

[Signal desk](../examples/SignalDesk.story.luau) demonstrates a waveform inspector with fictional measurements. Seek by clicking the waveform. Switch channels, adjust trim or dim the monitor to change peak readings. The 55/45 control split stacks on narrow surfaces. Set the story control `Neutral` to inspect it without a colored accent.

## Motion

| Interaction | Motion option | Default duration |
| --- | --- | --- |
| Hover or release | `Hover` | 110 ms |
| Button press | `Press` | 90 ms |
| Toggle track and thumb | `Toggle` | 180 ms |
| Tab selection | `Navigation` | 200 ms |
| Dropdown or menu | `Dropdown` | 180 ms |
| Notification entry, exit or stack movement | `Overlay` | 180 ms |
| Dialog or command palette | `Dialog` | 240 ms |
| Window opening or restore from hidden | `WindowOpen` | 280 ms |

Window entry, navigation, toggle, menu and dialog transitions use cubic ease-out. Press and hover keep quadratic ease-out. Use seconds in `Duration`. Pass a `Motion` table when creating a window, or replace the settings with `window:SetMotion(options)`. For example, this keeps normal tab motion, shortens the toggle transition and disables dialog motion.

```luau
window:SetMotion({
    Toggle = { Duration = 0.15 },
    Dialog = false,
})
```

`Controls` supplies shared overrides for `Hover`, `Press` and `Toggle`. `Overlay` supplies them for `Dropdown` and `Dialog`. `Window` supplies them for `WindowOpen`. Specific duration and easing values take precedence. Setting a parent to `false` disables its entire group. Positive `Speed` values from 0.1 to 8 divide each duration. `window:SetReducedMotion(true)` completes pending transitions immediately. System reduced motion also takes precedence.
