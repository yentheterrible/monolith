# Monolith visual reference

The Appearance window in the Native Foundation story is the reference for Monolith’s default styling. The story and its backplate date to `56654ee`. The current design keeps the inset navigation and makes the main controls more opaque.

[Native Foundation story](../examples/NativeFoundation.story.luau) · [Graphite preview](previews/Theme-Graphite.png)

Graphite uses the original `#72B4F1` accent, translucent materials, fine borders, inset sidebar, accent-colored selected icons, and bold Builder Sans headings. The backdrop belongs to the story. Applications still control their own background, theme, materials, branding, and navigation.

Popups are opaque by default. OLED uses a black base and a neutral near-black sidebar. Light uses brighter neutral surfaces and a softer shadow. High Contrast Dark suppresses wallpaper imagery. Custom accents tint selected controls and navigation in the other built-in themes. Supply `Selected` to choose that fill explicitly. See [wallpaper contrast and automatic colors](navigation-and-appearance.md#contrast-automatic-colors-and-blur).

Grouped and horizontal navigation, touch resizing, and the landscape color editor remain available. On mobile, rotate to landscape to use Monolith.
