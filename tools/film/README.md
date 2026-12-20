# Monolith film assets

These are fixed-size, simulated Luau stories. The separate [film project](../../examples/film.project.json) mounts the actual `src/` package. Run commands from the repository root. The public gallery, distribution and Studio project are independent.

| Story | Window | Monolith features used | Application content and recorded input |
| --- | --- | --- | --- |
| Spectre | 820 × 490 | OLED, grouped sidebar, search, sections, toggles, keybind, sliders and color picker | Change preset, color and thickness in a live numeric readout |
| Ascend | 900 × 560 | Themed sidebar, navigation, tree view, progress, notification, data table and nested settings tabs | Browse armor, compare a chestplate and equip it |
| Velocity | 760 × 420 | Horizontal navigation, minimal controls, line chart and garage settings | Simulated gear shift, open history and inspect lap 8 |
| Universal | 680 × 480 | Light theme, profiles, keybind, color picker, menu, dialog, palette and notification | Open Commands, press Down and Return to load Focus |

The stories use custom Roblox GUI content for fixed positioning, lists, inspection panels and instruments. The shared kit places native sections on these canvases while the original tab and window own their lifecycle. The emblems are original except for the official Monolith stone from `Runtime/Branding`. Lucide paths already in the repository are converted to masks for Monolith's own raster module. The conversion needs no browser or remote textures. See [icons](../../docs/icons.md) for licensing.

## Review

Use the [Linux setup](../../docs/cloud-development.md). Film export additionally uses Node with Sharp (tested with 0.35.5), FFmpeg with libx264, ffprobe, zip and unzip. If Sharp is missing, install it privately. Keep NODE_PATH set for this shell.

```bash
source tools/cloud-env.sh
export NODE_PATH="$PWD/.dev-tools/film/node_modules${NODE_PATH:+:$NODE_PATH}"
node -e 'require("sharp")' 2>/dev/null || npm install --prefix .dev-tools/film --no-save --no-audit --no-fund sharp@0.35.5
node tools/film/symbols.cjs
bash tools/film/review.sh Spectre
bash tools/film/review.sh Spectre editor --controls '{"Detail":true}'
```

The optional second argument names the subdirectory of `.dev-tools/film/`. Inspect `render.png` there. Substitute the other story names above. Regenerate the masks when icon names change. Review each application and its interactive state against [DESIGN.md](../../DESIGN.md) before production. For a quick input check use `SCALE=1 bash tools/film/record.sh Spectre`. This replaces that story’s motion output, so run the 3× recording again before export.

## Render and package

```bash
bash tools/film/plates.sh Spectre Ascend Velocity Universal Monolith
for app in Spectre Ascend Velocity Universal; do
    SCALE=3 bash tools/film/record.sh "$app" || exit 1
done
node tools/film/export.cjs
```

For an iteration pass only the changed names to plates.sh and record only the affected replay. The export reads all stories. Do not mix old plates or recordings with a revised layout. The archive and unpacked delivery remain under `.dev-tools/film/`. Inspect the assets and manifest again before delivery.

- A 24 logical pixel margin surrounds each window. Black and white native passes disable the outer shadow. Their channel difference gives inverse alpha. Export divides the black pass by opacity to recover straight RGB. Component isolation reparents the actual instance and trims transparent padding. There is no enlargement after rendering.
- Each JSON path uses seconds, logical x and y, and optional click, down or up. A two-entry row sends a keyboard key. The renderer samples pointer travel, delivers input and exports the resulting GUI every 1/60 second. The small pointer reflects emulator events. FFmpeg encodes those frames directly. Pauses produce repeated images. This measures simulated time, not real-time device performance.
- Export checks renderer diagnostics, RGB matte agreement, alpha bounds, decoded dimensions, selected replay states, silent video streams, frame counts, ZIP integrity and the exact file list. It cannot evaluate composition. These are offline examples. They do not test Studio, mobile input, remote assets or actual games.
