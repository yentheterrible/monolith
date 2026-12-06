# Launcher reference measurements

The source is the **2048 × 1541** screenshot of the Launcher settings page. The later **837 × 647** attachment shows the same screen at a different scale and was excluded from these measurements. The measurements below use the high-resolution screenshot's pixels. The window crop starts at roughly `(243, 224)`. Its outer visible edge is about **1562 × 1093**, excluding the surrounding desktop and shadow. Antialiasing and compression make edge readings uncertain by about 1–2 pixels.

## Geometry

| Element | High-resolution reference | Window-relative observation |
| --- | --- | --- |
| Window outline | x 243–1804, y 224–1316 | 1562 × 1093 px, about 1.43:1, with an estimated 56–62 px outer radius |
| Inset sidebar | x 259–701, y 240–1300 | Starts at (16, 16), approximately 443 × 1061 px. It takes up 28.4% of the window width. Its estimated corner radius is 34–38 px. |
| Main settings column | x 732–1773 | Starts 489 px into the window. Width is 1042 px, with a 30 px gap after the rail and a 31 px right margin. |
| Back and forward control | x ≈719–843, y ≈240–310 | About 124 × 70 px with a centered divider. Bright back chevron ink is about 16 × 26 px. |
| First settings group | y ≈325–705 | Begins about 101 px below the outer top. The three rows are approximately 95, 142, and 143 px tall. |
| Group borders and separators | y 420, 562–563 and 903–904 | The strongest separator pixels occupy 1–2 px and sit inside the groups. Group corners are approximately 26–30 px. |
| Search switches group | y ≈813–995 | About 182 px tall, split into two rows of about 91 px. |
| Fallback actions | Heading ink y 1049–1066 | The first action cell is approximately 90 px high and the next visible cell starts around y 1211. |
| Navigation rows | First four title ink tops y 481, 547, 614, 680 | Pitch is about 66 px. Selected fill spans y 525–586, or 62 px, leaving around 4 px between row footprints. |
| Navigation icon tiles | General, Shortcuts, and Keyboard sample bounds are about 39–40 × 34–35 px | A 60/255 luma threshold omits the soft outside edge. The full tile is about 40 × 40 px. Left edge is approximately 31 px inside the rail. |
| Profile mark | Chromatic pixels x 286–347, y 353–415 | About 62 × 63 px with the mark inset 27 px from the rail's left edge. |
| Label padding | Main title ink starts x 758–759. Sidebar title ink starts x 347. | Main text starts about 26 px inside the group, and rail text starts about 88 px inside the rail. The gap from tile to sidebar text is about 17 px. |
| On switch | Blue pixels x 1680–1749, y 843–873 on first row | 70 × 31 px track, about 24 px from the panel's right edge. The bright thumb measures roughly 40 × 25 px. |

## Typography and surfaces

Visible ink includes descenders where the wording contains them. It does not provide the original font file, font weight metadata, or text-box size. The mock uses Builder Sans and chooses its sizes to reproduce the measured ink and line spacing at the same output scale.

| Text role | Measured ink in source | Mock setting |
| --- | --- | --- |
| Navigation | 18–23 px ink, depending on the word | 30 px, Regular. Active entry uses Medium. |
| Main setting label and right-aligned value | About 19–23 px ink | 31 px, Regular |
| Supporting copy | Two lines of 44 px total ink. Baselines appear about 25–27 px apart. | 26 px, Regular, 27 px line rhythm |
| Group heading | About 18 px ink | 31 px, Medium |
| Profile | 23 px name ink, 16 px secondary ink | 31 px Medium name and 26 px Regular secondary |

At the same luma thresholds, “General,” “Launcher,” “Shortcuts,” and “Keyboard” measure 17, 17, 17, and 22 px of visible ink in the mock versus 18, 19, 18, and 23 px in the source. The first setting label measures 23 px in both. The mock's two-line description measures 42 px versus 44 px in the source. The section heading measures 18 px in both.

Sampled median colors are **`#111111`** for the window, **`#181818`** for settings groups, **`#343434`** for the selected rail row, and **`#272727`** near the top of the rail, falling to **`#191919`** lower down. Divider cores sample around **`#232323`–`#262626`**. The switch samples **`#51A3F5`** with a **`#FEFEFC`** light thumb. These are screenshot readings. The source's underlying translucent material and wallpaper are unknown.

## Comparison preview

The [same-size Launcher preview](previews/launcher-reference.png) is a static composition rendered from [a separate native Luau fixture](../examples/LauncherReference.story.luau). The matching geometry includes the window size, sidebar width and inset, group and row positions, icon tile dimensions, and switch size. The mock uses Monolith's original copy, wordmark, profile art, icons, and monochrome window controls. A blue-gray rail gradient approximates the change in brightness seen in the reference. The active row uses a filled background.

The mock defines its own tokens. It does not replace the existing Appearance preview or change the framework. Dummy values and switches are visual only.

```powershell
.\tools\roblox-ui-renderer\rur-native.exe render --story examples/LauncherReference.story.luau --project . --dir "$env:TEMP\monolith-launcher" --viewport 1562x1093 --scale 1 --margin 0 --offline
```
