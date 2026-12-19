# Monolith • Forty tools for play

The stone mark belongs to a family of small game tools. The shape of each tool follows the decision in front of the player. Read a lap against a trace, pick a lens by feel, or resolve a party invitation in a single action. Use the quiet materials and typography of an Apple control, and the short path to action of a Raycast command. Keep Monolith's own inset rail, directional light, compact keycaps and tab groups. Color carries selection, progress and atmosphere. Give the brightest surface to the current action. Keep the camera still so the movement comes from the controls.

Ten workspaces each connect four functional views. Every image opens a particular view with its own preset, navigation and proportions. Switching tabs within a window preserves the active skin. All data and effects are local examples.

## Reproduce

Follow [cloud development](../../docs/cloud-development.md) first. The capture tools also use Python 3.10+, FFmpeg with libx264, ffprobe and Node with Sharp (tested with 0.35.5). If Sharp is absent, install it locally with `npm install --prefix .dev-tools/prism/node --no-save sharp@0.35.5` and export `NODE_PATH="$PWD/.dev-tools/prism/node/node_modules"`. Use the package registry only for that optional setup.

Run from the repository root on x86-64 Linux. The [viewport worker](https://github.com/Anime-Vanguards/r-object/releases/tag/v0.31.0) is needed for the five lighting samples. The setup script verifies the release digest, reuses its ZIP and extracts only to ignored storage. It needs GitHub release access once. Rendering is offline.

```bash
source tools/cloud-env.sh
bash tools/collection/viewport.sh
python -B tools/collection/shoot.py 1 2 40 m1 f1
```

Numbers follow the order in catalog.py. Prefix with m to render a mobile variant or f to check the 1000 × 700 recording layout. Review the PNGs in .dev-tools/prism/draft before producing final plates. For one revision, pass only affected keys to the still capture and optimization commands and only affected clip names to motion.py.

```bash
SCALE=3 python -B tools/collection/shoot.py {1..40} m1 m5 m10 m14 m17 m22 m26 m32 m34 m38
node tools/collection/optimize.cjs
python -B tools/collection/motion.py
python -B tools/collection/package.py
```

Inspect the compressed stills in .dev-tools/prism/final, the review copies in .dev-tools/prism/review, and the MP4s in each clip folder. The ZIP and smaller self-contained HTML viewer land in .dev-tools/prism/delivery. Keep this folder private until delivery. The HTML file displays real captures and provides filtering, zoom and saving. It runs without a server once saved.

## Scope and evidence

The collection story uses Monolith through showcase.project.json. No input marker is drawn. Each replay feeds pointer or key events to the real controls. Check the retained scene snapshots and visually sample the clips. The recorded 60 Hz simulation cadence includes static frames and makes no hardware performance claim. PNGs and silent H.264 clips include the neutral canvas. The manifest lists component use, theme, appearance, resolution and distinct frame counts.

Landscape mobile crops follow Monolith's portrait visibility policy. Compact pages prioritize the most useful controls. Room symbols use local Lucide masks from Monolith's icon registry instead of depending on remote texture access. The 3D material samples are genuine viewport geometry. Data, results, trades, invitations and alerts are examples. Validate Studio, live assets, accessibility, hardware interaction and device performance separately.
