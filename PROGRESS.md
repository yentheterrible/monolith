# Release stabilization · 2026-12-13

## Recovery

Started from remote main at 038bc301301fe31ca8bc555fd64ac2351dde44b4. The product branch named in RECOVERY.md was development/core-experience at 3a763f4 (19 commits unique to development and 7 unique to main). Its product changes were already in fd85647 with further navigation refinements. Merge b25dc49 preserves both histories with exactly the checkpoint tree. Read the original brief and logs via `git show 3a763f4:HANDOFF.md`, `PROGRESS.md`, `RECOVERY.md` and `AGENTS.md` at the same revision. Draft PR #3 is separate Linux tooling.

The last five main commits addressed live theme and material repaint (4d8d330), masked icons (5d41111), responsive geometry and populated stories (448f69e), dropdown marker reuse and nested surfaces (19c6930), and gallery publication and CI (038bc30). No laptop state was used.

## Verification recovery

Windows run 49169932749 stopped at Landscape-Long-Dialog. Reproduced without Studio content on Linux. The renderer measured the description as 17 px high and drew no text. With Studio fonts, all 91 scene checks passed including the touch drag. Without BuilderIcons the simulated touch top bar overflowed. Added tools/install-render-assets.ps1, updated tools/check-native.ps1, .github/workflows/native-checks.yml and docs/native-development.md. CI uses scene replay for the large matrix and a separate native PNG comparison for the public gallery. No baselines replaced.

## Runtime and interaction fixes

- Reproduced a lost marker and stale keyboard cursor after SetValue on an open dropdown. Updated src/Runtime/Controls.luau to reveal the selection, use one canonical row for repeated values, and update disabled text and chevron opacity. examples/LargeDropdown.story.luau now changes the value after opening before the existing keyboard replay. The replay ended on Project 0987.
- Reproduced a half-pixel mismatch on a non-mask catalog glyph. src/Icons/init.luau now aligns the catalog frame to the same origin as masked 16 px sidebar icons. Rebuilt dist/Monolith.luau.
- Extended tests/standard-components.harness.luau, tests/navigation-groups.harness.luau and tests/stability.harness.luau. Source and bundle passed the focused checks, including overlay GUI, owner callback and theme binding counts. Extended tests/showcase-landscape-scroll.actions.json and tools/check-native.ps1. The combined 844×390 swipe replay reached sidebar offset 163 and Settings offset 158, with Hide window visible.
- Rendered the complete gallery before and after runtime changes with the pinned Linux renderer. All 23 pairs were byte-identical to one another. Against the public PNGs, all passed dimensions, baseline SHA-256 and pixel thresholds (zero pixels beyond 20 per channel). Updated only the verified source fingerprint in docs/previews/manifest.json. Gallery sync to a temporary destination passed.

## Candidate verification · a4bb5aa

- Debian 13 x86-64, Node 24.22.3, PowerShell 7.5.4, Mesa software Vulkan. Used the checksum-pinned Linux tools from `git show cad4794:tools/install-native-tools-linux.sh` in an ignored directory, with local executable aliases for the Windows paths. The Selene generator could not fetch the Roblox API dump directly. Used a temporary generator copy pointing at the same dump fetched with curl and served on loopback. The linter itself was unmodified. No tool binaries, Studio assets or API dumps belong in the distribution.
- Passed bundle check (44 modules, 1,190,262 bytes), StyLua, Selene (zero warnings/errors), Luau compilation, strict Roblox-aware LSP and both Rojo builds. Passed source and bundle runtime, standard components, core experience, navigation groups, stability and performance fixtures. Thirty virtual idle seconds per implementation. Peak GUI descendants 445, 5,205 and 5,520 in both lifecycle runs, zero remaining in each workload. The optional WindUI comparison ran three samples per library and workload against d2c9bac. The 1,000-option Monolith menu including the trigger added 53 descendants. No retained descendants in either library. No in-client timing or heap measurements.
- Passed 91 offline PNG renders and scene assertions with renderer 0.21.0. Reviewed contact sheets covering desktop, compact frames, touch resize, portrait suppression, landscape, selection, scrolling, overlays and all six presets. OLED has a black base stop, the standard translucent window, rim, shadow and directional highlight. It intentionally retains light from the backdrop. Default and orbit viewport captures also passed separate visual inspection with ror 0.24.0. Unauthenticated catalog images can be absent in the offline icon-provider scenes. These diagnostic scenes are outside the public gallery.
- Reproduced the missing-font failure with a deliberately absent content folder and confirmed the new error on the first capture. Actionlint passed. The Linux gallery comparison used an independent RGBA check with the same per-channel, global and tile limits as tools/compare-gallery.ps1. Windows uses the repository's System.Drawing comparison.
- README, docs/showcase.md and the gallery at yentheterrible/monolith-docs@1c0b51f reference all 23 populated screenshots. No obsolete public PNGs found. Preserved all 10 Craft atlases, verified nonempty crops for 998 mappings, checked vector counts, and received completed public thumbnail responses for 74 Solar fallbacks. Rebuilt all 21 masks in isolation with Chromium and matched the committed module byte for byte.
- Markdown relative links, JS syntax, icon catalog search and local website gallery loading passed. Chromium widths 1440, 390 and 844 showed no document-level horizontal overflow. Browser checks covered the actual websites only. Every gallery comparison used native renders.
- Ran the README and library documentation Luau examples and the website code samples in the emulator, supplying host objects, enabling the optional palette and substituting local requires for HTTP loaders. No execution errors. This tests construction and sample calls, not every callback or return value. Website palette guidance needs the explicit `CommandPalette = true` prerequisite. Prepared and apply-checked a separate monolith-docs patch for the palette page, search index and gallery manifest. The website repository and deployment were left untouched. Public image bytes already match.
- Updated CHANGELOG.md, docs/controls-and-overlays.md, docs/showcase.md and docs/release-verification.md for behavior, prerequisites and historical Studio evidence.

## Resume and release gates

1. Fetch origin, switch to `development/core-experience`, run `git pull --ff-only`, `git status --short` and `git log --oneline origin/main..HEAD`. Keep work on this branch. At review, main was 038bc30.
2. On Windows with PowerShell 7 and Node 24, run the commands in [release verification](docs/release-verification.md) in one shell. For changes to Luau run `node tools/bundle.mjs` first. Inspect .dev-tools/checks and .dev-tools/gallery. Keep existing PNGs unless a reviewed visual change requires replacement. To repeat hosted verification run `gh workflow run native-checks.yml --ref development/core-experience` then `gh run list --branch development/core-experience` and `gh run watch <run-id> --exit-status`.
3. Build `rojo build showcase.project.json -o .dev-tools/MonolithShowcase.rbxlx`, open the place in Studio and select Play. Verify actual Core UI insets, multiple launchers, minimize/restore, touch rotation and resize, keyboard focus with the virtual keyboard, gamepad, accessibility scaling, long translations, authorized image delivery, editable-image denial and viewport interaction. Recheck foreground contrast with custom overrides and the six defaults while overlays stay open.
4. Profile repeated opening, theme switching and teardown on desktop and low-end mobile with MicroProfiler and memory tools. Check retained connections, Lua heap, GPU memory, frame pacing and input latency. Offline descendant counts cannot establish these results.
5. Before publishing, review the separate site patch against 1c0b51f and apply it in the docs checkout with `git apply --check monolith-docs.patch` then `git apply monolith-docs.patch`. Confirm the website release reference when the library ships. Obtain an explicit license choice from the project owner. No Studio session, real device, authenticated Roblox texture verification, website deployment, main merge or release tag was performed in this cloud session.

## Gallery runner recovery

Windows run 49173145090 at 08aa5bc passed the strict scene suite. The renderer process then exited during Dialog PNG generation without a diagnostic beyond project mount. Direct CLI artifact downloads returned 403. The GitHub connector could retrieve the subsequent run. The same story rendered repeatedly on Linux. The workflow now keeps Windows scene and emulator checks independent, renders the public gallery on Ubuntu with software Vulkan, and passes the PNGs and review manifest to a Windows comparison job. tools/gallery.mjs selects the Linux binary on Linux. tools/compare-gallery.ps1 also verifies each transferred PNG against the render hash. Pixel and scene acceptance criteria are unchanged.

## Hosted verification

- The first split run 49174453797 passed Windows verification but Ubuntu unzip needed a parent directory on a clean runner. fcc57ae creates it and updates the artifact actions to Node 24. The extraction commands passed in an empty directory.
- [Actions run 49174589482](https://github.com/yentheterrible/monolith/actions/runs/49174589482) passed all three jobs at fcc57ae. Verified the logs for six emulator invocations and 91 scenes on Windows, 23 native gallery renders on Ubuntu, and 23 successful Windows PNG comparisons. Runtime source and distribution are unchanged since a4bb5aa. The last documentation commit records evidence only.
- Standalone SHA-256 on Linux (LF) is `84621b090b7f6d70168d8f2d76c4412ea022bbc21100ced88a4d536f82663b98`. Use `node tools/bundle.mjs --check` for line-ending independent verification.
- The superseded Windows-only [run 49173433368](https://github.com/yentheterrible/monolith/actions/runs/49173433368) at a4bb5aa rendered all 23 images but failed comparison on Monolith-Hub. Retrieved the artifact through the GitHub connector. Applying the same thresholds independently to all Windows PNGs found 15 failures, including discolored arrows, red chart lines and missing dimming behind overlays. Compared every exported node to the Linux render. Node counts, rectangles, visibility, text and color properties matched. Only local image URIs and floating-point transform matrices differed. Investigate the hosted Windows graphics backend separately. No baseline was changed to accept its output.

## Main publication after local visual review

The owner requested publication to main. The local stabilization history through ebb881c includes queued profile save safety, modal restore, wallpapers, material and motion roles, theme and navigation refinements, touch overflow and press cancellation fixes. Source and bundle passed strict analysis, formatting, lint, seven runtime harnesses and 101 native scene checks each in the Linux environment. Native dropdown replays also passed five additional touch viewport sizes on both builds. The distributed bundle is synchronized with source.

The GenreShowcase story adds Spectre, Ascend and Velocity using mock data and interface-only callbacks. Select Concept, Page and Animate in story controls. Six 2560 by 1600 screenshots were rendered from this story. The requested interaction recordings and media archive were not completed before the owner stopped asset production. Generated screenshots, temporary media files, abandoned stories and agent workspace files are excluded from the repository.

The 23 public gallery baselines still require review against the current implementation. They have not been refreshed. Hosted Actions for this revision, the original CI font diagnosis, Studio, real executor delivery, physical mobile input and real-device performance remain unverified. The previous hosted green run described above predates these changes. Run the native workflow on main and inspect its gallery differences before treating this as a verified production release.

## Development environment recovery

**Checkpoint.** Started on remote `main` at `9377126b67b9bf3b20e0cf4e81a63182426d132b`. Both [PR 2](https://github.com/yentheterrible/monolith/pull/2) and [PR 3](https://github.com/yentheterrible/monolith/pull/3) resolved to `cad4794636b4afe9c53bdabf59532c5029cefdd5`. Recovered individual files without merging. Use `git log -1 --format=%H -- tools/setup-cloud.sh` to locate the setup revision.

| Compared with the shared PR tree | Resolution on main |
| --- | --- |
| AGENTS and cloud guide | Restored and updated. Reconciled PRODUCT, DESIGN and competitors from `56654ee`, deleted in `b0509ef`. Current ignores already allow these files. Added only the local skill link exclusion and LF rules for shell scripts and hashes. |
| Linux installer, capture comparator and native benchmark driver | Restored Linux downloads and exact comparison. Added extracted-file verification and recovered platform-specific REE selection. Windows installer had identical PR pins. Added upstream archive checksums and definition verification. |
| Native checks, runtime project/story, standard controls, actions and renderer config | Ported executable and definitions paths into current checks. Kept main’s longer runtime, application mount, additional fixtures, six presets, mobile and landscape matrix. Preserved identical runtime harness, preview server and renderer source/license records. |
| Native guide, asset setup and Actions | Retained current Studio packages, hash checks, Ubuntu gallery, Windows verification and comparison. Reuse cloud setup and exercise strict Linux scenes and comparison on manual dispatch. Avoided restoring old captures and the superseded matrix. |
| Other history | Adapted the Selene generator fallback and selected reference pins from `bd8d8c7`. See [cloud setup](docs/cloud-development.md) and [reference inventory](docs/competitors.md). No production, distribution or design changes. StyLua formatting in GenreShowcase was necessary for the existing gate. Luau text disassembly and constants matched the original. |

**Local evidence.** Debian 13 x86-64, Node 24.22.3, PowerShell 7.7.1, ImageMagick 7.1.1-43 and user-local Mesa Lavapipe. Verified the seven pinned Linux releases, LSP definitions and three Studio packages. A fresh native cache built successfully. Selene’s built-in API download failed here and the pinned generator succeeded. Warm setup with references made zero IPv4/IPv6 connections under `strace`. A disposable cache recovered an altered Rojo executable, definitions and font. Windows ZIP verification, extraction and cached rerun worked in Linux PowerShell. Windows execution remains separate.

`pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes -SceneOnly` passed bundle consistency (45 modules), formatting, Selene (zero warnings/errors), compilation, seven emulator runs including source and bundle, 101 scenes, Rojo and strict LSP. No missing fonts reported. Replays included slider, menu, modal restore, press/release, touch overflow, resize and scrolling. No client performance conclusion.

Inspected two native PNGs from the [smoke commands](docs/cloud-development.md#offline-verification). NativeFoundation at 1120×760 showed readable Graphite labels and aligned controls. ContextMenu at 390×844 showed “Duplicate selected” after Down, Down, Return. The menu had dismissed. No obvious text clipping in those states. ImageMagick accepted matches and rejected different, missing and extra captures. These checks do not approve other views. An unactivated gallery check hit read-only home paths and produced no gallery PNGs. Use the activation step. No local full gallery retry, publication, Studio, device, network texture or 3D worker verification.

**Resume.** On current main, use `bash tools/setup-cloud.sh --references` and then `source tools/cloud-env.sh`. Publish a reusable setup through the environment editor and confirm in a new task. Check hosted Actions and review outstanding gallery drift separately before any release. For visual work follow [DESIGN.md](DESIGN.md). Figma MCP authentication succeeded. Verify the intended project file when a URL is available. No documentation repository changes.

## Film assets • main after 54db67a

Started from recovered main db58854. The four stories, shared kit, branding and dedicated Rojo map are in examples/film/ and examples/film.project.json. tools/film/ contains input paths, offline masks, recording, alpha extraction and packaging. tools/check-native.ps1 extends the analysis sourcemap only. No src, dist, gallery assets or generated binaries changed.

- Checked GitHub OLED, Hub, Axiom, Drift and Nexus previews. Restored Spectre’s native sidebar, search, traffic lights and history. The H4xscripts images were unavailable. Reviewed all eight final window states, five marks, four isolates and replay samples. Verified the reticle preset, colors and drag, Sunward Plate equipment change, simulated gear and sector changes, and the Focus profile command.
- Strict scene-only verification passed with bundle consistency, styling, lint, compilation, seven emulator runs, 101 native scenes and Luau LSP. Rechecked film formatting, lint, compilation and analysis after adjusting the standalone crest and lap isolate. Export verified 22 archive entries including 17 transparent PNGs, four silent 60 Hz fixed-step replays and a manifest. No Studio or device claims. These artboards have fixed dimensions.
- Resume with tools/film/README.md. On the original workspace inspect .dev-tools/film/delivery and run node tools/film/export.cjs to repackage existing frames. Fresh checkouts require the private toolchain and capture steps. No ad edit or public gallery replacement was requested.

## Monolith collection • forty tools for play

Based on main c17c04c. See 943b0a6 for optional replay input and d8bdefb for examples/film/Collection.story.luau, the catalog and native capture commands. Packaging, offline browsing and instructions live in tools/collection. The older local Combat draft was excluded. The core package, distribution and published preview gallery are unchanged.

- Delivered 40 desktop compositions across ten workspaces, ten touch landscape adaptations and ten 3-second cursor-free clips. All six theme families and all 39 control constructors are represented across the story. Mobile layouts reduce each task to its main controls. No ESP or targeting previews.
- Reviewed desktop and touch renders, grayscale layout comparisons and sampled replay frames. Fixed missing offline icon art, cut-off section bottoms, overflowing gradient decimals and a missing viewport worker. Checked camera and zoom adjustments, nested audio tabs, color edits, race sorting and navigation, team queue, trade confirmation, gradient stops, profile recall, preset changes and command search with gallery paging.
- Strict native scene suite passed including bundle verification, compilation, source and bundle execution, formatting, Selene with its cached Roblox definitions, 101 RUR scenes and Luau LSP. Verified 50 native 3× renders, lossless PNG re-encoding and ten 2000 × 1400 silent H.264 streams with 180 sampled frames each. Archive has 60 media items, a manifest, two license notices and SHA-256 sums. Tested the self-contained viewer with networking disabled, including PNG decoding, zoom, filtering, navigation, playback and MP4 saving.
- Remaining validation is Studio, remote textures, physical touch and real-time performance. Captures are opaque. This is a collection for later editing, with no assembled advertisement. Use [the reproduction steps](tools/collection/README.md) from the repository root. Start with the selected key in catalog.py, then regenerate only affected views and clips if the cache exists. Keep generated files under .dev-tools/prism.

## Pre-showcase audit on main

Started at `16238f7`. Runtime checkpoint `1dd022a`. See the [audit, evidence and release boundaries](docs/framework-audit.md) and [layout example](docs/navigation-and-appearance.md#building-a-narrower-panel-or-a-wider-workspace).

- `9b4e14f`, `76c2c59`, `e2f1ca0`, `bb221af`, `2f66f33` and `1dd022a` update Components and Runtime, the generated bundle, source/bundle tests, native fixtures and check registrations. Covered nested input cleanup, scrollable tabs, inherited surfaces, primary contrast, weighted layouts, explicit utility bounds, gradient precision, protected callbacks and bounded navigation history.
- `e09c792` adds portable comparison and pins exact native hashes from the starting revision alongside the preserved published gallery. Cloud, Windows and release notes describe both checks. The direct published comparison still reports the pre-existing Hub drift. Do not refresh public baselines as a routine setup step.
- Local checks covered 45 bundled modules, eight runtime runs, 106 native PNG scenes, 23 paired gallery captures and the optional comparison harness. The full report records sampled visual review and limitations. Existing delivery ZIP and HTML hashes were unchanged.
- Resume from current main. Run `source tools/cloud-env.sh`, then `export RUR_VIEWPORT_WORKER="$PWD/.dev-tools/prism/object/r-object"` if installed, `node tools/bundle.mjs --check` and `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes` after runtime edits. See [cloud setup](docs/cloud-development.md) for a fresh checkout. Run `node tools/gallery.mjs check` for regression. Inspect [hosted checks](https://github.com/yentheterrible/monolith/actions/workflows/native-checks.yml) on the exact pushed commit before release. Studio, device verification, authenticated assets and intentional public gallery publication remain open.

## Local visual review from main 7dbd10b

- Local edits only. Reviewed 18 cloud references from 9377126 against fresh Windows renders. Updated the four fixed film stories and their kit, retained native lighting and changed the Spectre export label to reflect the numeric configuration. Violet is a Midnight override.
- Runtime changes cover choice state, table alignment and feedback, and chart label repaint. Regenerated the bundle, extended the standard component harness and added `examples/Refinement.story.luau` for preset, focus and disabled comparisons.
- Passed `node tools/bundle.mjs --check`, `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes` (8 REE runs, 106 native renders), `node tools/gallery.mjs inspect` and 13 checkpoints in four offline input replays. Inspected desktop pairs, pointer states, dialogs and tablet and landscape framework scenes. Local captures under `.dev-tools/refine/`. No Studio, physical device or live performance result.
- `node tools/gallery.mjs check` fails at Monolith-Hub on Windows. Untouched Windows main differs from the verified Linux PNGs by at most two channel levels. 19 of 23 Windows pairs matched exactly. Review Obsidian, Nexus, Summit and Color-Editor on Linux with `source tools/cloud-env.sh` then `node tools/gallery.mjs check`. No baselines changed. Await owner review before pushing or publishing.

## Notification motion follow-up

- Updated `src/Runtime/Notifications.luau` and regenerated the bundle. Temporary fade groups keep departing visuals separate from dismissed handles. Promotion stays synchronous and timers wait for visibility. Reduced motion, clearing and window destruction still finish immediately.
- Added source and bundle checks in `tests/core-experience.harness.luau`, `tests/NotificationFlow.story.luau` and `tools/check-native.ps1`. Rerun `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes` after edits. Passed 8 emulator runs and 108 native renders. Local captures in `.dev-tools/notify/` showed a minimum 8 px gap across four revised 177-frame sequences. Also checked touch landscape and tablet, the action and close buttons, and the settled Windows gallery notification.
- Open verification remains Studio and physical devices, particularly motion under load. No changes to regression references or publication.
- Refined title and icon alignment, wrapping, progress spacing, action sizing and dismiss feedback. Added an action-only hit area regression check. The strict suite and bundle check passed again. In the Windows notification gallery, the pixel difference is confined to the notification contents.
- Reviewed all six presets and replayed Ascend and Universal offline. The four 177-frame queue tests and a 399-frame retry flow kept at least 8 px between panels. See local captures under `.dev-tools/notify/polished` and `.dev-tools/notify/review`.

## Second visual review checkpoint

Resume from `codex/monolith-ui-refinements` at implementation commit `79aed26`. This checkpoint supersedes the earlier test counts. Keep the reviewed baselines unchanged and leave merging and release to the owner.

- Notifications now limit crowded stacks, support a GUI object to avoid, pause reflow on interaction, and give queued errors priority. The source and bundle press tests hold Resume while an error arrives, then verify exactly one activation.
- Runtime work also covers dropdown sizing, picker feedback, palette pagination, sliders, stepper limits, key capture feedback, dialogs, scrolling and resizing. Spectre shares contrast settings, Ascend distinguishes quest states and equipment, Velocity labels time deltas, and Universal preserves the shortcut and tint across profile changes.
- Windows passed `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes` with 8 emulator runs and 110 offline native renders, including bundle verification. All 13 showcase replay checkpoints passed. `node tools/gallery.mjs inspect` passed.
- `node tools/gallery.mjs check` still fails exact image comparison at Monolith-Hub. All 23 revised Windows images differ from Windows main, and neither Windows set matches the pinned Linux hashes. Review pixel differences on Linux with `source tools/cloud-env.sh` and `node tools/gallery.mjs check` before considering any reference update.
- Remaining work includes checking controller focus, simultaneous touches, key clearing and unsupported input, safe areas, and performance in Studio and on physical devices. Review edge positioning and package the updated evidence. The earlier preview ZIP predates this pass. Local Windows captures are under `.dev-tools/refine/next`, `.dev-tools/notify/review`, and `.dev-tools/checks`. They are generated artifacts outside Git.

### Local follow-up to c462e81

- Notifications now yield to popups and dialogs, including the bottom-right editor where a persistent message covered Apply. The four-corner replay checked 24 states with no overlaps. Holding Resume while the queue changed kept the action in place on desktop, tablet and landscape.
- The 320 × 568 color editor now fits six 44 × 44 numeric fields. Confirmed preset selection, Apply and Cancel in offline renders. Key capture supports opt-in clearing and reports pending modifiers and unsupported keys.
- Windows passed `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes`, all 13 showcase replay checkpoints and `node tools/gallery.mjs inspect`. Exact matching still fails on Monolith-Hub. No baseline was updated.
- [CI for c462e81](https://github.com/yentheterrible/monolith/actions/runs/50656786712) passed Windows verification and Linux rendering. The image comparison failed. All 23 Linux images differ from the pin, with less than 1% of pixels affected in 20 scenes. The largest change is the resized landscape editor. Review the differences before any baseline decision. The local changes above have only been checked on Windows.
- Studio, physical touch and controller hardware, safe areas and live performance still require testing.


### Functional polish after the second review

- The local branch continues from c462e81. Runtime changes cover overlays, notification completion and queue counts, keyboard states, compact color editing, feedback and table headings. Material.SurfaceLighting is opt-in. Session settings enables it. The four film stories retain their compositions.
- Windows passed `node tools/bundle.mjs --check`, `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes` (8 emulator runs, 110 renders), `node tools/gallery.mjs check` and `node tools/gallery.mjs inspect`. The 13 showcase checkpoints, 15 overlay scenarios, 24 corner cases and 708 queue frames passed offline.
- The old Linux regression pin and public artwork are preserved. See docs/release-verification.md for the new platform manifest and five reviewed PNG fixtures in tests/gallery-reviewed. The comparison rejected both stale candidates. The mixed comparator exercise used 18 historical Linux images and five Windows fixtures. It does not certify a fresh Linux build.
- No remote changes. After review, validate this revision on configured Ubuntu with `source tools/cloud-env.sh` and `node tools/gallery.mjs check`. Inspect any mismatched channels before adopting Linux pins. Live Studio, safe areas, touch and controller hardware remain outstanding.


### Final local release pass

- Continued from the updated local polish files. Removed portrait suppression, applied touch safe-area fitting in both orientations and verified minimized state through rotation. Added a launcher restoration regression case.
- Measured compact tooltip geometry keeps all three Spectre presets clear of the metric labels and values. Stacked dropdowns can use bottom padding for clearance. Universal supplies the active item to the shared context-menu selection API. Disabled current actions stay checked and are skipped by the directional selection links.
- Compact commands keep complete words and differentiating suffixes where possible. Notification counts specify queued items. Shortcut feedback and the public list share the same tab and global conflict rules.
- Windows strict checks and bundle, eight runtime suites, 111 scenes and 23 gallery captures passed. On Debian Linux in a local VM, eight runtime suites, 111 scenes and all 23 gallery captures also passed. Host checks validated the Linux artifacts. No comparison pins or published artwork changed in this pass.
- Further local checks covered 13 showcase checkpoints, 15 interaction scenarios, 24 overlay positions, portrait interactions and four press-and-release layouts. Studio, physical devices and hosted Ubuntu CI remain unverified. See docs/release-verification.md. No remote changes.


### Industrial design pass

- Based on current origin/main at 7dbd10b with the existing refinement branch and local release work preserved in efa300f. Commit 2cc2d00 introduced Monolith keys, indexed selection, differentiated material recipes, six palette revisions, new fader geometry, tabular measurements and portrait resize clearance. Existing explicit chrome styles, material switches and appearance overrides remain available.
- The Signal Desk story uses a native chart, cached synthetic data and weighted controls. Verification includes a 75% seek, grayscale, touch portrait and tablet layouts. The film apps keep their functional compositions and use the shared refinements. No external service or game data drives the new example.
- Verified the bundle, strict Windows pipeline, eight harnesses and 114 scenes per OS using Windows and an isolated Debian VM. Inspected native gallery exports and targeted views at 320 × 568 through 1180 × 820, including control states, overlays and editor layouts. Ran 13 showcase checkpoints, 15 interaction scenarios, 24 overlay placements and 399 notification frames. Six offline recordings were decoded and checked.
- Shortened the Signal Desk waveform on small portrait screens. The native checks now require the full Source row at 320 × 568 and the full Mute output row after a touch drag at 390 × 844.
- Outstanding visual gate and live-client limitations are in docs/release-verification.md. After visual approval, evaluate the supplied before/after captures and per-scene changes against the historical manifest. Repeat `node tools/gallery.mjs check`, `node tools/gallery.mjs inspect` and `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes` on the agreed revision. Keep new pins separate from public artwork.

### Native review follow-up, local work on b07c4c0

- Restored default traffic lights and round switch and slider thumbs. Kept the optional Monolith keys, navigation markers, typography, motion and custom appearance APIs. Adjusted Material, Theme, UI, Window, controls, color editor, palette and dialog behavior. Updated film lighting and accents and regenerated dist/Monolith.luau.
- The strict Windows suite and Debian VM passed 8 harnesses and 120 native cases each. All 23 current PNG pairs passed cross-platform comparison. Checked seven editor and dialog sizes, 15 command and overlay scenarios and 13 showcase checkpoints. Historical visual comparisons still fail at Monolith Hub. No baseline or publication changes.
- Continue with the native review ZIP and docs/release-verification.md. Run node tools/bundle.mjs --check, pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes, node tools/gallery.mjs check and node tools/gallery.mjs inspect after source changes. Verify in Studio and on physical devices before release. Keep the work local until explicitly authorized.

### Local fidelity pass on b07c4c0

Restored the original history pill, window and rail contours, section bodies, row actions, tab faces and overlay shapes without changing global radius tokens. Kept the newer chrome options, marker, lighting and touch behavior. Refined OLED neutrality, Spectre reflection, keybind outlines, compact tablet sizing and short portrait color tracks. Regenerated the bundle and extended geometry checks.

Windows strict and Debian replays passed 8 harnesses and 120 cases per platform. The OLED pill matched the pre-overhaul capture in eight replays. All 23 current gallery pairs passed cross-platform tolerance. Historical Monolith Hub comparison still fails on both systems. See docs/release-verification.md and the local Monolith-Fidelity.zip. No approved images changed. Pending Studio and hardware testing. Keep changes local.

### Focused local review on b07c4c0

Adjusted compact color well and caption spacing in ColorEditor, the stacked dropdown inset in UI and its callers, and four Viewport symbols. Replaced the missing second gallery asset in Applications and ContentControls with the second local Craft catalog ID. Regenerated the bundle. Extended checks in DropdownClearance, standard-components and check-native.

Use the local Enter-Monolith.ps1 environment with RUR_VIEWPORT_WORKER set to r-object for 3D captures. Windows strict checks and Debian VM passed 121 cases and 8 suites each. Linux used scene-only cases. All 23 gallery pairs passed cross-platform tolerance. Historical Monolith Hub still differs on both systems. No baseline changed. See Monolith-Focused-Review.zip for the 11 editor sizes and isolated media diagnostics. Follow up in Studio with authenticated image loading and physical touch. No push.

### Color editor quality check on b07c4c0

Corrected the selected swatch and footer clearance with a populated Recent row. Dismissed clipboard hints on activation and matched the checkerboard to rounded previews. Updated the stability harness and bundle. Windows strict and Debian VM replays passed 121 cases and 8 suites each. Checked 26 additional states, 6 transparency cases, 15 stress cases and all 23 current gallery pairs. See Monolith-Quality-Review.zip. The historical Monolith Hub comparison remains open on both systems. No baseline or publication changes. Next verify real input, clipboard callbacks and authenticated thumbnails in Roblox Studio and on hardware.

### Color picker clarity on b07c4c0

Updated Runtime/ColorEditor and UI, regenerated the bundle and added cursor bounds and history checks in stability.harness and check-native.ps1. Windows strict and Debian VM passed 121 cases and 8 suites each. Linux used scene-only checks plus 23 gallery PNGs. Only the two picker images changed against the prior local Windows gallery. All 23 current pairs passed cross-platform tolerance. Historical Monolith-Hub still differs on both systems. No baseline changes or push.

Open Monolith-Color-Picker.zip and use index.html for 45 comparisons and the verification notes. In Studio, repeat the 320 × 568 portrait and 568 × 320 landscape checks with empty and populated history, drag to both endpoints, then check the clipboard callbacks and real-device touch.
