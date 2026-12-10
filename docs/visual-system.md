# Monolith visual system

Monolith uses a single window surface with a tonal sidebar, a thin frame edge, and a short shadow. Navigation graphics use a 16-pixel footprint, and selection combines a surface tint, stronger type, and an accent-colored glyph when one is present. The stone remains the default mark. Titles use the client’s Builder Sans family to avoid shipping a font dependency.

| Surface | Default treatment |
| --- | --- |
| Window | 18-pixel corner radius, 1-pixel edge, 24-pixel shadow blur |
| Sections | 10-pixel radius, inset rules, 16-pixel labels, and 14-pixel detail text |
| Buttons and inputs | Compact corners, medium action text, and a focus rim on text entry |
| Menus and overlays | Higher surface contrast, short transitions, and content-sized dialog and notification layouts |
| Compact touch windows | Portrait drawer, permanent landscape rail in Auto mode, and a second title line when chrome needs the first |

Graphite uses near-neutral surfaces. Midnight separates blue-tinted surfaces, Slate uses cooler low-saturation tiers, and OLED keeps its near-black surfaces flat. High Contrast Dark explicitly defines text, placeholder, border, focus, and selection colors. The Light preset uses dark text and visible boundaries on pale surfaces.

Use `Appearance`, `Theme`, `Material`, and the existing icon and branding options to adapt these defaults. Explicit control dimensions and per-component appearance still take precedence. The dark default accent is now `#9DB8FF`, and the default window color is `#181A1E`. The default material opacity is 0.96. The color editor uses two columns when opened in a short landscape viewport and keeps the single-column layout on portrait screens.

## Recovery comparison

The showcase update at `c4bc1e3` left the runtime unchanged. Its flat material settings removed depth from the main examples, and its Main page had little content below the display settings. The older Relay capture showed a stronger heading and more readable group spacing, while both versions shared the detached inset rail and fixed-size overlays.

The revised Hub gives the local player and server context their own hierarchy, followed by display preferences and shortcuts to interface colors and configurations. The runtime brings the rail into the window edge, reduces the shadow, removes gradients from group surfaces, gives text inputs a clearer boundary, and makes confirmation dialogs fit their copy. Icon provider samples use compact two-column layouts.

Native captures can establish layout, clipping, and replayed behavior. Catalog artwork in the labeled provider captures comes from repository-pinned sources. Authenticated Roblox texture delivery, physical-device input, soft-keyboard behavior, and client frame times require a live Roblox run.
