# Monolith visual reference

The Appearance window in the Native Foundation story is the reference for Monolith’s default styling. The story and its backplate date to `56654ee`. The current design keeps the inset navigation and makes the main controls more opaque.

[Native Foundation story](../examples/NativeFoundation.story.luau) · [Graphite preview](previews/Theme-Graphite.png)

Graphite uses the original `#72B4F1` accent, translucent materials, fine borders, inset sidebar, accent-colored selected icons, and bold Builder Sans headings. The backdrop belongs to the story. Applications still control their own background, theme, materials, branding, and navigation.

Popups are opaque by default. OLED uses a black base and a neutral near-black sidebar. Light uses brighter neutral surfaces and a softer shadow. High Contrast Dark suppresses wallpaper imagery. Custom accents tint selected controls and navigation in the other built-in themes. Supply `Selected` to choose that fill explicitly. See [wallpaper contrast and automatic colors](navigation-and-appearance.md#contrast-automatic-colors-and-blur).

Grouped and horizontal navigation, touch resizing, and the landscape color editor remain available. On mobile, rotate to landscape to use Monolith.

## Materials

Monolith assigns a material by function. Theme colors still come from the existing roles, so changing `Dropdown` changes the menu color without changing its depth or opacity.

| Material | Where it appears | Treatment |
| --- | --- | --- |
| Foundation | Main window and page backdrop | Subtle directional light and a broad outer shadow. OLED keeps a pure black base. |
| Surface | Settings groups and content panels | Matte, nearly opaque fill with a uniform edge. Nested groups draw one surface per group. |
| Glass | Sidebar, menus, dropdowns, tooltips and popovers | Directional highlight and fine rim. The sidebar admits some background color. Floating panels stay opaque by default for readability. |
| Elevated | Dialogs, color editor, command palette, notifications and focused inputs | Stronger separation from the background. Focused inputs keep their own fill and gain a focus ring and a small shadow. |

Use `Material.Opacity`, `SidebarOpacity`, `GroupOpacity` and `PopupOpacity` in the window options for independent opacity control. `Opaque = true` takes precedence. `Lighting`, `Shadows` and `Borders` control decorative effects. The focus indicator stays visible when borders are off. Shadows are optional on hosts without UIShadow support. Glass uses native fills, highlights and edges and requires no blur API.

## Layout and input

Standard row buttons, single-line fields and pickers default to 32 logical pixels tall. On touch tablets with a landscape viewport of at least 1024 × 560, Monolith constructs those controls with 44-pixel targets. Switches and checkboxes keep their compact artwork inside a larger button. Explicit control height overrides still apply to buttons and inputs. Group descriptions default to 16 pixels.

On touch screens a slim scroll indicator stays visible while content extends beyond the page. It follows the current scroll position and disappears when the page fits. Dropdowns can also open beside the trigger to fit more full-height choices and keep window controls visible. Popups reposition when the on-screen keyboard changes the usable area.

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

Use seconds in `Duration`. Pass a `Motion` table when creating a window, or replace the settings with `window:SetMotion(options)`. For example, this keeps normal tab motion, shortens the toggle transition and disables dialog motion.

```luau
window:SetMotion({
    Toggle = { Duration = 0.15 },
    Dialog = false,
})
```

`Controls` supplies shared overrides for `Hover`, `Press` and `Toggle`. `Overlay` supplies them for `Dropdown` and `Dialog`. `Window` supplies them for `WindowOpen`. Specific duration and easing values take precedence. Setting a parent to `false` disables its entire group. Positive `Speed` values from 0.1 to 8 divide each duration. `window:SetReducedMotion(true)` completes pending transitions immediately. System reduced motion also takes precedence.
