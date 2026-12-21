# Resume the Monolith refinement

Use branch `codex/monolith-recovery` in `yentheterrible/monolith`. This snapshot includes the local work since b07c4c0, including the updated color picker, generated bundle, runtime and showcase changes, and the new dropdown clearance fixture. Keep this branch as the visual reference. Start a private working branch from it before changing source. Do not reset to main, publish, push further changes, merge or update reference hashes without approval.

## Start here

On a fresh x86-64 Linux checkout with Node 24 and PowerShell, read AGENTS.md, PRODUCT.md, DESIGN.md, PROGRESS.md and docs/cloud-development.md. Use the recovery branch in place of main for this task. In a fresh clone only, run the following.

```bash
git fetch origin codex/monolith-recovery
git switch -c work/monolith-finish origin/codex/monolith-recovery
git status -sb
bash tools/setup-cloud.sh
source tools/cloud-env.sh
node tools/bundle.mjs --check
pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes -SceneOnly
```

Source tools/cloud-env.sh in each new shell. Check the native renderer, Studio content and viewport worker per docs/cloud-development.md. If the environment lacks network access, install dependencies during environment setup. Use docs/native-development.md on Windows. Ignored tools, account credentials and preview files are not part of Git.

## Capture before editing

Run the full strict suite without -SceneOnly, then node tools/gallery.mjs render and node tools/gallery.mjs inspect. Copy .dev-tools/checks and .dev-tools/gallery to a separate ignored before directory. Save scene.json and the original PNGs. Include the additional native stories in tools/recovery-views.py. Use identical input, time, device and rendering scale for comparisons. The last Windows and Debian runs passed 121 cases and eight runtime suites each, with scene-only cases on Linux plus a separate 23-shot gallery. Historical comparison already failed starting at Monolith-Hub on both platforms. Leave the reviewed baselines intact. Rerun checks in the new environment.

## Remaining work from the visual audit

The latest pass reached diagnosis and reference capture only. No fixes below are claimed complete.

1. ColorEditor.luau uses UI.Numerals (BuilderMono). Use the existing UI face locally for hex, channels and readouts, with tabular figures only if supported. Balance the two channel groups and the Presets gap. Preserve 44 px phone targets, the larger empty-history well, filled round markers and populated history clearance. Test full history, paste, drag, transparency and all six themes at 1x and 2x.
2. Check all five IconProviders packs. The 19 example identifiers mounted image layers. Offline manifests reported uncached assets. Public unauthenticated delivery returned HTTP 401 for the sampled URIs. This does not establish that live assets are broken. Inspect sprite rectangles, alias mapping, and authenticated loading in Studio when available. Applications.luau and ContentControls.story.luau use 70631241282259 as an entire image even though Icons/Packs/craft.luau identifies it as a sprite sheet. Verify and correct the showcase data separately from the Image API. The model viewport requires the native viewport worker.
3. Dialog.luau uses a 128 px viewport for 15 px lines. At 844x390 the end of the scroll cuts a line. At 568x320 the whole panel scales down and a nominal 44 px action measures about 38 px. Prefer a whole-line body budget within the safe area before scaling. Check both scroll endpoints, title, footer and actions. AdvancedControls.luau uses a fixed 324 by 340 searchable picker with five rows. Rows shrink to about 32 px on 568x320. Adapt capacity and all paging math together. Check menu clearance, keyboard bounds, filtering, selection, resize and dismissal.
4. The earlier 844x390 CommandPalette fixture is keyboard mode. Explicit touch renders showed tap hints. Verify input switching, gamepad and keyboard focus, including the clipboard fallback and static shortcut text in Applications. Do not infer input solely from width.
5. Controls.Keybind gives a single L 104 px of width. Tighten short captions while preserving long chords, recording, conflicts, disabled and focused feedback. Distinguish inputs, buttons, dropdowns and selected rows with existing theme roles. Avoid changing unrelated controls.
6. Reduce artificial diagonal lighting selectively in Material.luau. Retain localized highlights, shadow depth, surface differences and a truly black OLED foundation. Preserve traffic lights, history pill, circular switch and slider handles, sidebar indicators, layouts, theme identities and public APIs. No global font, radius, spacing or material replacements. No new product features, previews of gameplay or promotional work.

After source changes run node tools/bundle.mjs and node tools/bundle.mjs --check. Repeat strict types, runtime, gallery and native checks. Inspect at realistic scale and reject regressions. Include all showcases, components, themes, overlays, interaction states and supported viewports. Deliver one ZIP of full-resolution final PNGs, paired comparisons and a concise report separating offline findings, live results and limitations. No intermediate previews. Record the next checkpoint in PROGRESS.md.
