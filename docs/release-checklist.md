# Monolith release checklist

The local checkpoint is `0db6189`. It captures the approved native design and generated distributions. The downloaded renderer binary is a development tool and was kept outside the checkpoint. The connected remote was left untouched.

## Baseline audit

| Area | Existing behavior | Release gaps and defects |
| --- | --- | --- |
| Entry point and build | Modular Luau, generated standalone ModuleScript, model, and showcase place. Native runtime has zero external code dependencies. | Public API needs consistent types and versioning. The pinned renderer was machine-local. Confirm clean-checkout tool setup, licensing for public distribution, and Studio import of the generated artifacts. |
| Window, material and input | Native window, traffic-light hover glyphs, visibility, fit-to-viewport, fit enlargement, visual history, scoped cleanup, gradient/alpha/edge/shadow materials. | Maximize is bounded scaling. True drag, resize, snapping, saved geometry, drag bounds, focus and modal coordination are outstanding. Background opacity currently drives related surfaces; fixed tint and shadow metrics. |
| Navigation and composition | Flat tabs, icons, history, sections with actions, nested sections, native rows with custom inline GuiObjects, container and statistic. | Tabs can be supplied to a different window's SelectTab. Sidebar organization, reordering, search, focus, responsive inline layout and component attachment are incomplete. Group separators currently attach sibling listeners per row. |
| Controls and color | Button, toggle, editable slider, string dropdown, text input, keyboard chords, and RGB/HSV/hex color editor with draft, presets and recent colors. | Dropdown accessibility and rich/large options, control variants, a complete advanced catalog, dedicated keybind manager, favorites and inline color editor are outstanding. |
| Data and state | Stable value IDs, synchronous normalized state, silent writes, scoped change listeners, protected callbacks and version-1 profile import with rollback. | Version-1 color codec only; no profile metadata, general serializers, storage namespaces, migration, autosave or backup. A custom normalizer can throw during profile preflight, and JSON encoding can throw before a protected adapter call. |
| Icons | Manifest-backed Lucide, Gravity UI, Solar, Craft; SF-style substitute aliases; custom assets and atlases; layered renderer and searchable native example. | Manifest presence is distinct from published texture delivery. Geist rights, variant picker, copyable IDs and richer missing-asset reporting remain open. |
| Themes, command and diagnostics | Shared tokens and per-icon style overrides. Callback warnings and emulator fixtures. | No live theme manager, command palette, general modal or toast subsystem, structured diagnostics, localization, or full input accessibility layer. |
| Tooling and showcase | Pinned native renderer and engine emulator, Rojo mapping, Luau compiler, StyLua, Selene, LSP report, native showcase and separate HTML reference. | LSP reports existing debt, performance has no published baseline, coverage is incomplete, and some runtime behaviors need real-client evidence. The HTML server and browser assets are optional visual references. |

## Stages

- [x] Checkpoint the approved foundation and inventory native, preview-only and generated files.
- [x] Compare competitor APIs and examples. [Competitor matrix](competitors.md)
- [ ] Harden the state and profile contracts. Add profile metadata, rename/duplicate, migration/serializer contracts, recovery, namespaces and autosave. Verify storage failures, malformed input, transaction rollback and reentrancy.
- [ ] Finish material settings and reuse them in every popup family. Verify contrast over dark, light and busy contexts.
- [ ] Finish window and navigation lifecycle. Add constrained drag/resize/snap, persisted geometry, independent focus and stacking, categories/subtabs, hidden/disabled/pinned tabs and responsive navigation.
- [ ] Complete page composition and stable component handles. Add columns, tab boxes, collapsibles, sticky sections, inline component handles, dependency state and keyboard focus.
- [ ] Complete basic components. Label, heading, paragraph, rich text, divider, spacer, icon, image, badge, status indicator and link.
- [ ] Complete interactive components. Button, icon button, toggle, checkbox, tri-state checkbox, radio group, segmented control, slider, range slider, number input, stepper, text, multiline and password input, dropdown variants, list box, keybind and color picker.
- [ ] Complete advanced components. Gradient editor, progress variants, spinner, statistics, line/bar charts, table, tree, accordion, code viewer, viewport, gallery, custom container, navigation row, tooltip, popover, context menu, dialog, modal, notification and empty/loading/error states.
- [ ] Complete specialized controls. Verify gradient sequence validation and serialization, numeric formatting and drag policy, dropdown search/grouping/virtualization, and color editor favorites, palette options and synchronization.
- [ ] Complete icon catalog and asset verification. Confirm redistribution rights before adding packs, distinguish delivery from manifest coverage, and finish developer browsing and copying.
- [ ] Complete command palette, centralized shortcuts and notifications. Verify search/navigation, focus traps, keybind conflicts, stack/queue policies, cleanup and modal input suppression.
- [ ] Build live themes, localization and accessibility. Verify theme inheritance, import/export, longer translations, font and UI scaling, focus, reduced motion, high contrast, keyboard, touch and gamepad paths.
- [ ] Finish typed public API, state extensions, structured diagnostics and lifecycle inspection. Benchmark multiple windows and large lists.
- [ ] Expand the native showcase using the public API. Review multiple backdrops and viewport sizes, capture key states, and distinguish offline renderer, emulator assertions, mocked failures and real-host verification.
- [ ] Finalize reproducible distribution, version and changelog, attribution and a project license, module/API references, schema examples, remaining limitations and updated competitor matrix.

Mark a stage complete only after its public behavior, failure paths, cleanup and applicable rendering have been verified. Generated artifacts are rebuilt from modular code.

## Landed during the first stage

- Profile metadata, inspection, duplication, rename with compensating cleanup, reset, and protected preflight and save serialization. Migration, custom serializers, backup and autosave remain open.
- Storage namespaces and per-control persistence opt-outs. Source and standalone tests cover isolation, rename cleanup after an adapter rejects deletion, and a throwing normalizer.
- Independent sidebar and popup opacity, surface tint, optional material borders, and rejection of cross-window tab selection.
- Pinned renderer installation with checksums. The renderer stays a development dependency.
