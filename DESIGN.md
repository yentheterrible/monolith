# Monolith design foundation

The settings reference establishes a full-height inset rail, compact window chrome, quiet separators, and a consistent edge for right-aligned controls. The theme-browser reference informs the command palette and theme previews. Monolith uses its own profile mark, navigation icons, and window controls.

## Appearance

The inset rail holds the window identity, profile, navigation, and compact search. The selected row uses a neutral fill and stronger text. The settings pane starts with history controls and the current page name, then leads directly into the first settings group. Section labels above later groups make the page scannable. Setting labels sit on the left, with supporting text where it helps explain the effect. Values, attached controls, and compact switches line up on the right. Thin separators run inside each group.

Use `Ctrl+K` as the proposed desktop search shortcut, paired with a visible search button. A search result shows a label and an actual destination such as `Appearance / Theme`; selecting it opens the page, expands its containers, scrolls the row into view, and hands focus to a control. On narrow displays, use a full-width search and move navigation into a drawer. On gamepad, give each focus group an explicit next destination and restore focus on dismissal.

## Default dark tokens

| Token | Value | Purpose |
| --- | --- | --- |
| `Backdrop`, `Window` | `#202124`, `#141414` | Showcase backdrop and window surface |
| `Rail`, `Surface`, `Control` | `#202020`, `#1B1B1B`, `#292929` | Navigation, groups, controls |
| `Border`, `Divider`, `Selected` | `#414141`, `#2A2A2A`, `#343434` | Window or control edge, row separator, active item |
| `Text`, `Secondary`, `Muted` | `#EDEDED`, `#B3B3B3`, `#A0A0A0` | Primary, supporting, and low-priority text |
| `Accent`, `Focus`, `Mark` | `#5DAAF3`, `#ACD5FF`, `#2D3B48` | Active controls, keyboard focus, profile mark |
| `Success`, `Warning`, `Danger` | `#82CDAA`, `#E5B86E`, `#F18B91` | Pair status colors with readable state labels |
| Spacing | `4 / 8 / 12 / 16 / 24 / 32` | Start with the smaller steps within a control and the larger steps between groups |
| Radius | `6 / 12 / 17 / 22` | Control, group, rail, window |
| Type | Builder Sans `13 / 15 / 16 / 18` | Shortcut and metadata, body, section title, window identity |
| Interaction | `34` px desktop navigation, `49–67` px desktop settings rows, `44` px minimum touch hit area | Grow rows for supporting copy and larger text |
| Motion | `120` ms feedback, `180` ms panel transition, `0` ms reduced motion | Enter from an immediately readable state |

Treat hover, focused, pressed, selected, disabled, and error states as separate tokens or variant rules. Use a high-contrast outline for focus and mark selection with text or shape as well as color. Light, OLED, and high-contrast themes should supply the same semantic keys. This is a Roblox logical-pixel scale before user scaling.

## Responsive contract

At a usable content-column width of about 560 logical pixels, stack the control group below the row copy. Measure inside safe-area padding after interface scaling, and let long content grow before it truncates. Maintain one vertical scroll region per page and move menus to a window-level overlay so opening a menu cannot clip to its row. Preserve keyboard and gamepad focus when a window changes size. The desktop fixture covers the initial visual direction. Touch, gamepad, localization, contrast themes, runtime focus, and actual Studio rendering still need validation.

## Desktop reference preview

The [Appearance preview](docs/previews/appearance.png) was rendered from the [native Luau visual fixture](examples/Appearance.story.luau) at 1120 × 760. It shows a proposed layout and sample values. It is a static fixture, so the row controls and search affordance have no interactions yet.

To reproduce the capture from the workspace root, use the installed renderer and an output directory of your choice.

```powershell
.\tools\roblox-ui-renderer\rur-native.exe render --story examples/Appearance.story.luau --project . --dir "$env:TEMP\monolith-appearance" --viewport 1120x760 --scale 1 --margin 0 --offline
```
