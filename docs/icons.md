# Monolith icons

## Interface artwork

The native interface uses 21 Lucide masks generated from the licensed paths in `preview/data/lucide.json`. Run `node tools/build-symbols.mjs` with Playwright and Chromium available when the paths change. The generated module ships in the standalone bundle. It needs no browser at runtime.

The first use of a supported interface symbol decodes its mask into an editable image. If allocation fails or permissions are unavailable, Monolith uses its catalog and local fallback. Explicit catalog icons, custom mappings and sprite sheets remain supported. Verify permissions, loading and memory limits on the target device. See [third-party notices](../licenses/).

## Catalog research

The Footagesus snapshot has two data formats. Lucide, Solar, Gravity UI and the original SF Symbols map attach a Roblox image ID to each name. Craft and Geist use numbered sprite sheets, pixel offsets, and pixel sizes. Craft cells are 96 × 96, and Geist cells are 128 × 128. Geist also stores ordered `Parts` references within the same namespace. Each part reuses the normal sprite lookup. [Footagesus manifest snapshot](https://github.com/Footagesus/Icons/tree/46d30c19ba7bc601d6ec794a48dc3a89568b1eec)

WindUI splits `namespace:name` at the first colon, uses its configured pack for a bare name, and translates sprite coordinates to Roblox's `ImageRectOffset` and `ImageRectSize`. Its image creator delegates catalog entries to the layered icon renderer. A layered icon is a stack of image labels with individual theme bindings and transparency. Monolith uses an independent resolver and renderer with these data formats. [WindUI icon lookup](https://github.com/Footagesus/WindUI/blob/main/src/modules/Icons.lua) · [WindUI image composition](https://github.com/Footagesus/WindUI/blob/main/src/modules/Creator.lua)

## Included catalogs

| Namespace | Published Roblox mappings | Artwork and terms |
| --- | ---: | --- |
| `lucide:` | 1,715 | Lucide Contributors, ISC. Feather-derived icons carry Cole Bemis's MIT notice. Browser vectors use the pinned Iconify snapshot. [Lucide license](https://lucide.dev/license/) |
| `solar:` | 7,330 | 480 Design, Solar Icon Set, CC BY 4.0. Catalog names are indexed for search and the preview resizes and tints vectors. The 74 mappings with no matching vector request their public Roblox thumbnail when visible. [Solar Icon Set](https://github.com/480-Design/Solar-icon-set) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `gravity:` | 781 | YANDEX LLC, MIT. Browser vectors use the pinned Iconify snapshot. [Gravity UI Icons license](https://github.com/gravity-ui/icons/blob/main/LICENSE) |
| `craft:` | 998 | Eusha's Craft Icons free Figma Community file, CC BY 4.0. Browser thumbnails are resized Roblox atlas images, cropped per glyph. [Author's announcement](https://dribbble.com/shots/24911977-Craft-Icons-Free-Icon-Pack) · [Community file](https://www.figma.com/community/file/1415718327120418204) · [Figma Community licensing](https://help.figma.com/hc/en-us/articles/360042296374-Figma-Community-copyright-and-licensing) |
| `sf:` | 16 named aliases | Common names including `sf:magnifyingglass` and `sf:house.fill` resolve to Lucide or Solar substitutes. Each alias inherits the source pack's attribution. |

The number refers to published mappings at the pinned commit, with result images drawn from matching art or Roblox thumbnails. Roblox may restrict an image for a particular experience or change asset availability. Browsing an entry is not a guarantee that every Roblox account can load its texture. The open-source notices are in [licenses](../licenses/).

Preview verification found visible image content at the registered coordinates for all 998 Craft entries. Roblox's public endpoint returned completed thumbnails for all 74 Solar fallback entries. The native renderer verified the `ImageLabel` hierarchy, crop properties, and separate layer tints. The renderer could not draw the Roblox textures in this session, so visual texture loading in Studio remains unverified.

The Geist atlas is held out of the built-in catalog. Vercel's public answer points to the Geist font license, and that does not establish redistribution rights for the Footagesus atlas. A developer with permission to use a Geist manifest can register it through `RegisterAtlas("geist", manifest)`, including its layers. Monolith ships no Apple artwork. [Vercel discussion](https://community.vercel.com/t/geist-icons-open-source/5864) · [Apple design resources terms](https://developer.apple.com/support/downloads/terms/apple-design-resources/Apple-Design-Resources-License-20230621-English.pdf)

## Native Luau

```lua
local Monolith = require(game:GetService("ReplicatedStorage").Monolith)
local icons = Monolith.Icons.new("lucide")

local icon = assert(icons:Create(parentFrame, "lucide:palette", {
    Size = 28,
    Padding = 4,
    CornerRadius = 7,
    Color = "Icon",
    Background = "Surface",
    Transparency = 0.1,
    Theme = { Icon = Color3.fromRGB(235, 238, 246), Surface = Color3.fromRGB(43, 45, 51) },
}))

local sameIcon = icons:Resolve("palette")
local matches = icons:List("search", "solar")
icon:SetTheme({ Icon = Color3.fromRGB(114, 180, 241), Surface = Color3.fromRGB(34, 36, 43) })
```

- `Resolve` also accepts a positive numeric Roblox image ID or its `rbxassetid://` URI. It returns a descriptor with image layers, or `nil` and a reason.
- The named SF-style substitutes accept `sf:house.fill` and the corresponding compact spelling `sfsymbols:HouseFill`.
- `Register(namespace, entries)` registers names pointing to asset IDs or `{ Image, Rect, Parts }`. Rectangles are `{ x, y, width, height }` in pixels. Parts are ordered local names. `RegisterAtlas` accepts the nested Footagesus manifest data shape.
- `Create` returns an icon handle with `Frame`, `SetTheme`, and `Destroy`. Configure `LayerColors` and `LayerTransparency` by index. Entries can be literal values or keys from the supplied theme.
- `Components.Section` accepts an optional icon, description, and header action objects. `Row` accepts an optional icon and multiple inline control objects. `NavigationRow` adds an activation callback. `Container` and `Statistic` can be placed inside a section body.

Preview the provider mappings with the [native icon-provider story](../examples/IconProviders.story.luau). Optional navigation glyphs use a shared size and placement, with text alignment controlled by `Navigation.IconLayout`. You can independently omit row icons, button glyphs, notification icons, and branding. [Navigation and appearance options](navigation-and-appearance.md)

## Preview and refresh

```powershell
node tools/serve-preview.mjs
node tools/build-icon-catalogs.mjs
```

The browser sandbox opens the icon catalog. Its HTML controls and local vectors serve as a lookup and profile demo. Use the native gallery for layout review and Roblox for asset delivery tests. The server defaults to `http://127.0.0.1:4173/`. Search supports catalog prefixes, names, and aliases. Choose a result to inspect its Roblox asset or alias target. Save and load profiles in the browser demo to test component compositions. The native layout example mounts through [default.project.json](../default.project.json). [Showcase gallery](showcase.md) · [Native layout example](../examples/Components.story.luau)

The generator parses data without executing upstream Lua. It pins Footagesus data at `46d30c19ba7bc601d6ec794a48dc3a89568b1eec` and browser vectors at `2ae16bb229ca3e980fc6568310ffdeb2e7d5d63d`. It queries Roblox for Craft atlas thumbnails and records available images for the browser. Native code uses the registered Roblox image IDs without downloading source code or using an SVG renderer. In the browser, only the 74 Solar entries with no matching local vector request a remote thumbnail.
