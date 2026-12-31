# Monolith design standards

Preserve Monolith’s default visual identity. Use macOS and Raycast as references for typography, consistent materials, interaction detail and restraint. A settings window is one useful composition. It is never the starting template for every application.

## Future window controls (deferred)

Use one set of macOS-inspired traffic-light controls for the window chrome. Remove the separate conventional close, minimize and maximize buttons when this design is implemented. Keep the existing chrome and behavior until then. Preserve accessible labels, hit targets, keyboard operation and clear window state feedback.

## Composition and diversity

Start with the user’s task, realistic content and most important decision. Establish one identifiable focal point, clear hierarchy, deliberate spacing and useful density. Arrange coherent surfaces and functional navigation around that purpose. Give each control a reason to exist. Use supporting copy only where it explains an effect or decision.

The [Native Foundation story](examples/NativeFoundation.story.luau) anchors default styling. Its inset navigation, compact chrome, Builder Sans headings, quiet separators and aligned trailing controls suit grouped settings. Keep labels and their values visually associated. Let long copy grow or stack. Preserve the current [visual system](docs/visual-system.md) for exact material roles, touch sizing and motion.

For multiple applications vary proportions, navigation position, information architecture, hierarchy, layout primitives, surface treatment, branding, component selection and interaction patterns. A collection browser might emphasize selection and detail, while a compact utility may need one direct action. Share implementation helpers without imposing a common visual template. Hide names and accents during review. If the applications become indistinguishable, change their structure.

Avoid generic dashboard styling, recolored clones, whole applications of repetitive settings rows, nested cards, excessive rounding, arbitrary gradients, glow, decorative charts, huge headings and empty expanses. Remove meaningless badges, redundant subtitles, placeholders, random icons, generic branding, fake complexity and ornamental clutter. Adding elements alone cannot fix a weak composition.

## Choose components by purpose

The current [runtime](src/Runtime/) implements 39 control constructors. Check source and current options before relying on a capability. Count `TextInput` as an alias. Layout and application APIs are separate.

| Family | Available choices |
| --- | --- |
| Standard | Button, Toggle, Slider, Dropdown, Input, SearchField, Keybind, ColorPicker, Checkbox, TriStateCheckbox, RadioGroup, SegmentedControl, NumberInput, Stepper, RangeSlider, MultilineInput, Label, Heading, Paragraph, RichText |
| Advanced | Progress, Badge, SearchableDropdown, MultiSelect, GradientEditor, LineChart, BarChart |
| Data and content | ListBox, DataTable, TreeView, CodeViewer, ImageGallery, Spinner, EmptyState, ErrorState, Image, IconButton, Console, Viewport |
| Layout | Section, Group, TabBox, Row, NavigationRow, Statistic, Container |

Use tables for comparable records, trees for hierarchies, lists for collections, charts for actual numeric relationships and statistics for concise quantities. Surface loading, error and empty states when meaningful. Avoid reducing every interface to toggles, sliders, dropdowns and buttons. Omit controls unrelated to the task.

Use window management, responsive navigation, categories and subtabs to organize destinations. Make actions discoverable with the command palette. Use contextual menus, tooltips, dialogs and notifications where appropriate. Connect profiles, localization, keybind management and reactive value handles to real application state or clearly simulated demo state.

## Identity, artwork and assets

Preserve the official Monolith mark. Give unrelated applications distinct branding and emblems. Use the [icon catalogs](docs/icons.md) intentionally. Lucide, Solar, Gravity UI, Craft, SF-style aliases and custom registration have different coverage and rights.

Use legitimate high-quality assets with verified permissions. If they are unavailable, compose the interface without them. Avoid procedural illustrations for ordinary showcases. Never approximate characters, humanoids, vehicles, weapons, equipment models or game environments with primitives, simplistic SVGs or geometric stand-ins. Functional charts, gauges, crosshairs, progress indicators, color previews and simple original emblems are appropriate. All game demonstrations stay simulated and disconnected from actual games.

## Themes, responsiveness and interaction

- Preserve Graphite, Midnight, Slate, OLED, HighContrastDark and Light as distinct presets. Keep OLED black and near-black, Light legible with dark text and clear layers, and HighContrastDark focused on contrast. Use existing theme tokens and Foundation, Surface, Glass and Elevated material roles. Coordinate custom themes, lighting, tint, borders, shadows, wallpaper and motion.
- Review window, navigation, groups, controls, popups, overlays, text and icons together. Distinguish hover, press, selection, keyboard focus, disabled and error states. Pair color with shape or text. Respect reduced motion. Check dismissal and focus restoration.
- Exercise relevant desktop, compact, mobile and landscape layouts. Check safe areas, overflow, scroll reach, resizing, wrapping, truncation, navigation, touch targets and popup placement near edges and the keyboard. Test long labels and scaled text. A narrow desktop preview cannot validate physical touch. Follow the current mobile orientation guidance in [navigation and appearance](docs/navigation-and-appearance.md).

## Visual acceptance

Inspect the actual rendered result at useful scale, including an interaction and comparable prior views. Record dimensions, themes, input actions, results and remaining limits. Before approval ask the following questions.

1. Are purpose, primary focal point, information density and navigation immediately clear?
2. Does realistic content drive meaningful component choices and coherent branding? Which cards, repeated rows or empty areas can go?
3. Does the application demonstrate implemented Monolith capabilities? Is it distinguishable from the other showcases without names or accents?
4. Are text, controls and overlays legible, aligned, sufficiently contrasted and free of clipping in the inspected states? Can users reach and operate them?

Passing tests or producing screenshots cannot establish visual quality. Never approve an unseen result. Correct failed composition at the structural level, render again and inspect before generating a final production batch.

## Rendering and delivery

Prefer offline captures of the actual GUI tree. Label any necessary browser approximation clearly and keep it faithful. Never pass off unrelated HTML, browser views or offline captures as Studio screenshots. Offline evidence cannot establish client compatibility, remote textures, real touch or device performance. Report only observed runtime results, measurements, asset dimensions and recording rates.

Finish implementation and visual review before producing showcase or advertising assets. Inspect outputs internally and avoid redundant captures. Keep interim screenshots, contact sheets and recordings private unless requested. Deliver only the requested format. Verify archive contents and download access before making availability claims. Preserve reproducible capture tools and avoid committing unnecessary large binaries.
