# Changelog

## 0.1.0-dev (unreleased)

- [Weighted groups and smaller desktop panels](docs/navigation-and-appearance.md#building-a-narrower-panel-or-a-wider-workspace) support wider inspectors and compact utilities. Existing window defaults remain available.
- Nested tabs scroll in creation order and dismiss transient input on page changes. Window history retains the last 128 visits. Failed nested constructors release their temporary containers.
- Grouped sections inherit appearance overrides. Primary actions derive foreground and interaction colors from their fill. Gradient fields preserve unedited precision when displaying shorter numbers.
- [Native regression and publication checks](docs/release-verification.md#native-gallery-checks) distinguish the pre-audit render set from older public artwork.

- Open dropdowns follow programmatic value changes, including keyboard navigation. Disabled labels and chevrons update together. Sidebar catalog fallbacks share the pixel alignment of masked icons.
- Native checks use pinned Studio fonts and reject missing text before comparing the 23 public previews.
- Standard dropdowns pool their visible options, keep valid selections when options change, and support keyboard navigation and dismissal.
- Added a live SearchField, scoped tooltips and anchored context menus with disabled actions and keyboard navigation.
- Windows can register named themes and import or export versioned theme JSON. Row text, section text, standard inputs and dropdown focus expose semantic color overrides.
- Shared pointer listeners run only during active gestures. Chart primitives are reused, searchable controls cache filter text, hidden spinners stop, and the color editor uses fewer checkerboard objects.
- Data tables support weighted columns and configurable page sizes while caching searchable row text.
- Added a bounded console and interactive model viewport. Code viewers support Luau highlighting, line numbers, horizontal scrolling and host-provided copy handlers.
- Added native regression coverage, keyboard and pointer replay, and an offline WindUI benchmark fixture.
- Native window management, responsive navigation and mobile launcher.
- Profiles, icon catalog and customizable branding.
- Live accent and material colors across five dark presets and Light.
- Command palette, notifications, keybind manager, localization and dialogs.
- Standard, advanced and data display components.
- Source and standalone distributions, native showcase fixtures and regression assertions.

See [release verification](docs/release-verification.md) for outstanding checks and limitations.
