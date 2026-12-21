# Navigation and appearance

Build the example place with `rojo build showcase.project.json -o MonolithShowcase.rbxlx`, then open it in Studio and select Play. It launches Monolith Hub. Use the `Application` control in the native story to switch examples. [Application story](../examples/Applications.story.luau)

| Example | What to try |
| --- | --- |
| Monolith Hub | Grouped tabs, server roster, local camera settings, theme presets, keybinds, and session-only configurations |
| Compact Hub | Light theme, compact rows, text-only horizontal tabs, and no branding |
| Minimal Window | One native Roblox button and optional hint, with navigation, branding, and sections disabled |
| Mobile Hub | Use the landscape sidebar and reopen the window from its custom launcher |
| Component Showcase | Browse controls, inputs, selection, data, media, feedback, and layout |

## Groups and categories

Create tabs directly on the window for a flat sidebar. Use `CreateGroup` for a visual group that preserves the normal tab indentation. Use `CreateCategory` for an expandable tree entry. Both can contain tabs, groups, and categories. Groups and categories return handles with `SetVisible`, `SetOrder`, and `Destroy`. Categories also support `SetCollapsed`.

```luau
local window = Monolith.CreateWindow(playerGui, {
    Title = "Monolith Hub",
    Navigation = { GroupSpacing = 8, IconLayout = "Aligned" },
    Branding = {
        Icon = "lucide:compass",
        Subtitle = "Game settings",
        BackgroundColor = Color3.fromHex("2B4763"),
    },
})

local main = window:CreateGroup({ Title = "Game", Spacing = 0 })
local settings = main:CreateTab({ Title = "Main", Icon = "lucide:house" })
local players = main:CreateTab({ Title = "Players" })

local appearance = window:CreateGroup({ Title = "Appearance", Divider = true })
appearance:CreateTab({ Title = "Themes", Icon = "lucide:palette" })

local preferences = window:CreateGroup({ Title = "Preferences", Divider = true })
preferences:CreateTab({ Title = "Presets", Icon = "lucide:folder-open" })
```

| Option | Behavior |
| --- | --- |
| Group `Title` | Optional text. Also participates in sidebar search. |
| Group `Label` | Set to `false` to hide the title while keeping the group. |
| Group `Divider` | Defaults off. Adds a thin divider above the group in a sidebar and a vertical separator in horizontal navigation. |
| Group `Spacing` | Overrides the window's `Navigation.GroupSpacing`, which defaults to 9. Accepts 0–48 logical pixels. Short landscape layouts reduce this space. |
| Group `Icon` | Optional catalog identifier or Roblox image ID. The group's heading can contain an icon without text. |
| Group `Order`, `Hidden`, `Description` | Initial order, visibility, and optional search terms. A group with no matching visible descendants does not display a heading. |
| `Navigation.IconLayout` | `Aligned` reserves an icon column when any visible tab or category has an icon. `Individual` reserves space only on rows with icons. `None` hides developer-supplied navigation icons. |
| `Navigation.Mode` | `Auto` normally uses a sidebar. In compact touch landscape, hiding the mark, title and subtitle puts tabs in the title row unless you use sidebar search or a sidebar wallpaper. Portrait touch windows use the available safe area and collapse navigation when space is limited. `Sidebar`, `Compact`, and `Horizontal` select layouts explicitly. `None` hides built-in navigation. `Custom` calls `Render(container, window, scope)`. |
| `Navigation.SidebarWidth` | In Auto mode, one short tab uses 178 pixels and two or three short tabs use 204. Longer titles, groups, search and larger brands retain the full rail. On desktop, a single short tab with the mark, title and subtitle disabled needs no rail unless it has a sidebar wallpaper. Explicit widths take precedence on desktop. Compact landscape may narrow the sidebar to fit. |
| `MaxContentWidth` | Window option, in logical pixels. Wide windows center the page and limit it to 664 by default. Choose 320–1920. Set 1920 for a full-width canvas on typical displays. Resizable touch layouts leave the grip clear of scrolling controls. |
| `Navigation.History` | Controls the Back and Forward buttons. Defaults off in `None` mode and in the compact title-row layout. Programmatic `window:MoveHistory(step)` remains available. A window retains up to 128 visits including the current one, even with the buttons hidden. |

Group labels and dividers scroll with the tabs. Scroll and touch swipe reach entries beyond the visible sidebar. The compact landscape window prioritizes tabs and may condense branding and group spacing. `Tab:SetIcon(identifier)` replaces an icon in place, `Tab:SetIcon(false)` removes it, and an invalid replacement returns `false` with the existing icon intact.

## Branding, controls, and icons

Set `Title = "Pine"` in `Monolith.CreateWindow` to use your own name. Omitting the title keeps the default “Monolith”. Set `Title = false` to hide the name or `Subtitle = false` to hide the tagline. An empty string also hides either label. Explicit branding labels take precedence. To start navigation directly below the window controls, hide all three elements.

```lua
local window = Monolith.CreateWindow(parent, {
    Title = false,
    Subtitle = false,
    Branding = { Enabled = false },
})
```

- `Branding.Enabled = false` hides the mark and reclaims its space. `Branding.Title` and `Branding.Subtitle` accept text or `false` independently. Disable all three to start sidebar navigation directly below any window controls. `Icon`, `IconColor`, `Size`, `IconSize`, `BackgroundColor`, and `BackgroundTransparency` control the mark. The default mark is the Monolith stone.
- `SetBranding(options)` applies a new branding configuration. Use `SetLogo(identifier, color)` for a logo-only update, or `SetLogo(false)` to remove the mark.
- The topbar is independent. Set `Launcher.Topbar.Icon` for a separate app icon, or disable the launcher with `Launcher.Mobile.Enabled = false`. Keep an appropriate restore path if the UI can be minimized on touch.
- Section headers and rows accept `Icon` and `IconStyle`. `ButtonIcon` puts a glyph inside a section button. Dialogs accept `Icon` on the heading or action, and notifications accept `Icon` on the notice. Omit these fields for text-only content.
- `WindowControls.Style` defaults to `TrafficLights`. The legacy `TrafficLights = false` flag hides the controls when no style is supplied. Other styles include `Monolith` for compact keys, `Minimal`, `Windows`, `Custom`, and `None`. Minimal and Windows default to minimize, maximize, close. Traffic Lights uses close, minimize, maximize. Pass `Order = { "Minimize", "Close" }` to show just those two controls in that order. Custom icons, colors, sizes and ordering are available per action. Roblox image permissions remain governed by the experience and the account.

[Icon identifiers, providers, and style properties](icons.md)

[Default visual tokens and surface behavior](visual-system.md)

## Bare content and style inheritance

```luau
local window = Monolith.CreateWindow(playerGui, {
    Navigation = { Mode = "None" },
    Branding = { Enabled = false, Title = false, Subtitle = false },
    WindowControls = { Style = "None" },
    Launcher = { Mobile = { Enabled = false } },
})

local tab = window:CreateTab({ Title = "Minimal Window" })
tab:Content(function(host, scope)
    local entry = Instance.new("TextBox")
    entry.Size = UDim2.new(1, 0, 0, 120)
    entry.Parent = host
    window:BindTheme(scope, function(colors)
        entry.TextColor3 = colors.Text or Color3.fromHex("EDEEF0")
    end)
end)
```

`Tab:Content` gives the renderer a transparent, ordered container. The optional returned cleanup function and connections registered with the supplied scope are released when the tab is destroyed. Use `Section:Container` to mount custom children inside an existing section. Native Roblox layout, clipping, input, and image permissions apply to both extension points.

Style precedence for built-in component rows runs from library defaults to the window, component family, containing sections, and individual component. Use `Monolith.SetAppearanceDefaults(options)` before creating windows to set application-wide defaults. Nested sections inherit the enclosing section's style. Section `Appearance` uses the same typography, geometry and colors shape as component `Appearance`. `Header = false` removes the header and its actions. `Dividers = false` removes the automatic row separators. Set a window's theme or appearance at runtime with `SetTheme` or `SetAppearance`.

## Renderer and client coverage

The native renderer exercises desktop and touch layouts in both orientations, including restoring a minimized portrait window from its launcher. The icon-provider stories resolve real Roblox IDs and atlas rectangles. The public Roblox asset endpoint can reject those textures for an unauthenticated renderer. Separately labeled artwork previews use the repository's pinned vectors and atlas thumbnails to show the intended imagery. They do not establish that a specific experience can load the Roblox assets.

## Customization audit

| Surface | Existing behavior and changes | Scope |
| --- | --- | --- |
| Navigation | Existing categories, search, order and focus now share a tree with optional passive headings, dividers and mixed-icon alignment. Group spacing and icon alignment use window settings with per-group overrides. | Desktop and touch landscape use the same entry order and ownership. Extremely short sidebars scroll. |
| Glyphs and logos | Navigation, titlebar controls, section headers, button labels, dialog titles and notices use consistent 16–20 px glyph targets where the layout allows. Navigation and caption controls respond to theme and selection state. | Catalog artwork retains its style, proportions and layer data. Omitted icons allocate no glyph. An unrecognized optional icon leaves the text usable. Known Roblox IDs can fail asset delivery even when their mappings are valid. |
| Sections | Headers and row separators are independent. Section style cascades through nested sections and generated controls. | Direct `Components` calls may still use the lower-level `Theme` token set. Generic appearance applies to built-in row layouts, while custom UI owns its layout and theme paint. |
| Bare and custom content | Pages can mount arbitrary Roblox UI without a section or built-in navigation. Custom navigation and content receive an ownership scope. | Roblox instance constraints, safe areas, texture permissions, input routing and device resolution still apply. |
| Performance | Groups reuse the existing tree and scroller. An anonymous group with zero spacing and no presentation has no header instance. Icon and theme bindings are removed with the owning scope. | The instance count fixture measures retained descendants in the emulator. It cannot measure physical-device memory, frame timing or network asset access. |

## Wallpaper

An ordinary window needs no filesystem or network access. To add a wallpaper on a host that supports downloading and displaying local images, supply a trusted direct HTTPS link. Replace the example URL with a PNG or JPEG you control.

```lua
local ok, reason = window:SetBackground({
    URL = "https://example.com/wallpaper.jpg",
    Target = "Window",
    ScaleType = "Crop",
    Position = Vector2.new(0.5, 0.35),
    Zoom = 1.5,
    AutoColors = true,
    Transparency = 0.35,
    Dim = 0.15,
})
if not ok then
    warn(reason)
end
```

On first use the call can yield. Monolith downloads the image, checks the format and dimensions, creates `MonolithWallpapers` in the host workspace, writes the file and verifies the stored bytes. Later calls with the same URL can use the cache offline. Changing the URL, including a version query such as `?v=2`, selects a different file. Replacing the image at the same URL requires a new version or clearing the cached file. Cached files remain until removed from the workspace.

Use one source per call. For an existing file use `window:SetBackground({ File = "Monolith/wallpaper.png" })`. For a resolved image URI use `window:SetBackground({ Image = uri })`. Call `window:SetBackground(false)` to remove the wallpaper and prevent late results from restoring it.

- `Target` accepts `Window` (default) or `Sidebar`. One layer is active per window. `ScaleType` accepts `Crop` (default), `Fit` or `Stretch`. `Transparency` and `Dim` each range from 0 to 1 and default to 0.65 and 0. The contrast safeguards below can increase these values.
- URL loading uses the host's `request` or `http_request` for GET, falling back to `game:HttpGet` when available. Caching uses `isfolder`, `makefolder`, `readfile` and `writefile`. Both file sources use `getcustomasset` or an explicit `Resolve = function(path) ... end` that returns an image URI. To supply host functions explicitly, pass a `Host` table with those same names. Stock Roblox clients do not expose these file services.
- The response body must be at most 8 MiB, with dimensions up to 8192 per side and 16,777,216 pixels total. These checks happen after retrieval. Use trusted links, since the host controls network access and redirects. Monolith only treats downloaded bytes as image data.
- Missing services, invalid settings, download failures and rejected files return `false, reason` and leave the current background intact. Success means the image URI was assigned. Final decoding and display depend on the host.

### Moving the wallpaper

In `Crop` mode, `Position` selects the portion of the photo to show. Each axis runs from 0 (left or top) to 1 (right or bottom) and defaults to 0.5. An axis moves only when there is extra image to crop. Use `Zoom` from 1 to 8 to make room on both axes. The default is 1. The crop follows window and sidebar resizing.

```lua
window:SetBackgroundPosition(Vector2.new(1, 0), 2) -- Top right at 2×
window:SetBackgroundPosition(Vector2.new(0.5, 0.5)) -- Center, keeping 2×
window:SetBackgroundPosition(Vector2.new(0.5, 0.5), 1) -- Reset
```

Moving an existing wallpaper does not download or sample it again. The crop uses the loaded texture size when the host exposes it, falling back to file header dimensions when available. If the host downsamples the original and restricts access to texture dimensions, pass the displayed texture’s pixel size explicitly, for example `ImageSize = Vector2.new(1024, 683)`. This takes precedence over automatic detection. Until dimensions are available the image uses a centered crop. Omit position and zoom for `Fit` or `Stretch`.

### Contrast, automatic colors and blur

The wallpaper sits beneath the navigation and control surfaces. On dark themes, Monolith dims full-window images by at least 63% and sidebar images by at least 54%. When applying a wallpaper, Monolith tries to read a 5 × 5 grid of pixels once, even with automatic colors disabled. This can yield while the host opens the image. Average brightness and the brightest sample add up to 20 percentage points of dimming. A brighter crop can raise the adjustment within that range. If the host cannot read pixels, the adjustment is 10 points. A full-window crop showing less than 60% of the source area adds up to 12 more points as the visible area shrinks. Zooming and resizing reuse the sample. OLED uses at least 84% dimming. Light uses at least 86% image transparency across the window. A sampled sidebar image uses a minimum of 82–89% depending on brightness. High Contrast Dark hides the wallpaper and keeps its own palette until you change presets. These safeguards also apply with automatic colors disabled.

Pass `Blur = true` to use an optional `Host.BlurImage(uri)` adapter. It must return a displayable image URI with the same dimensions as the source. Supply a pre-blurred image or use your host’s image processing API. If the adapter is absent, throws or returns an empty URI, Monolith keeps the original image. Blur runs once when applying a wallpaper. It does not affect the scene behind the window.

`AutoColors` is off by default. When enabled, Monolith reuses the same 25 samples and gives saturated, opaque pixels more weight. Panning changes the dimming independently of the accent. The accent and focus use the sampled hue. Selected navigation icons follow the accent, while other icons and the sidebar use softer tints. The sidebar keeps the preset’s brightness, with extra desaturation for yellows. Success, warning and error colors stay independent. Switching themes recalculates the colors. Removing the wallpaper or replacing it with `AutoColors = false` restores the latest underlying theme.

Sampling requires permission to read pixels with `AssetService:CreateEditableImageAsync`. A custom host can provide `Host.OpenImage(uri)` returning a temporary object with `Size`, `ReadPixelsBuffer` and `Destroy`. Monolith destroys it after sampling. When pixels are unavailable or the image has little color, Monolith keeps the original theme colors and still adjusts the wallpaper for contrast.

## Building a narrower panel or a wider workspace

Choose the layout before setting the accent. For a desktop utility, use `Navigation.Mode = "None"`, `"Compact"` or `"Horizontal"` and explicitly set both `Size` and `MinSize`. These modes accept a minimum down to 360 × 240 logical pixels. Other modes keep the 560 × 300 safety floor. The default minimum remains 680 × 360. Compact viewports and touch orientation still use their responsive rules. Allow space for any title actions and test long localized labels.

For a chart beside a smaller inspector, increase the window's `MaxContentWidth` and let the group allocate the available page width.

```lua
local window = Monolith.CreateWindow(parent, {
    Size = Vector2.new(960, 438),
    MaxContentWidth = 980,
    Navigation = { Mode = "Horizontal", History = false },
    WindowControls = { Style = "Minimal" },
    Appearance = { Density = "Compact" },
})
local page = window:CreateTab({ Title = "Frame budget" })
local panes = page:Section({}):Group({ ColumnWeights = { 2, 1 }, Gap = 10, MinColumnWidth = 254 })
local plot = panes:Section({ Title = "Frame time" })
local inspector = panes:Section({ Title = "Capture" })
plot:LineChart({ Title = "Frame time", Default = { 13, 14, 22, 15 }, Unit = "ms" })
inspector:Statistic({ Title = "Budget", Value = "16.7 ms" })
```

`ColumnWeights` takes one positive finite number per column, up to 12. The length implies `Columns` when omitted. If both are present they must agree. Ratios repeat in creation order after subtracting gaps. Weighted groups stack at full width when the smallest pane would fall below `MinColumnWidth` (772 pixels of group width in this example). Equal-width `Columns` groups retain progressive wrapping. Budget for nested section padding when choosing a minimum. Nested `TabBox` buttons scroll horizontally, and selecting a different visible page dismisses transient input.

Set `Appearance.Colors.Section` on a section to override its body pigment through the existing surface material. Child sections inherit it through groups and may override it. The window's `Theme.Section` falls back to `Group`. Pair contrasting text with a custom surface, especially if the app switches between light and dark. Primary buttons derive text, hover and press colors from the effective fill unless explicit accent state colors override them. Custom containers follow the control color until the renderer supplies its own fill.

See [the offline fixtures](../tests/FrameworkAudit.story.luau) for the populated layouts.
