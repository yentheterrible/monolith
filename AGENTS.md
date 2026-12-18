# Monolith development

Monolith is a premium, general-purpose Luau UI framework for Roblox. Support compact utilities and sophisticated applications without imposing a script hub template. Prioritize correctness, stability, visual quality, performance, maintainability and meaningful customization, in that order. Feature, line and commit counts do not measure success.

## Working agreement

- Start from current `main` unless instructed otherwise. Run commands at the repository root. Read the relevant source and existing tests first. Consult [product direction](PRODUCT.md) and, for visual work, [design and acceptance criteria](DESIGN.md).
- Preserve public APIs and established behavior. Verify signatures in source. Avoid invented APIs, unrelated refactors and extra dependencies. Keep showcase code in `examples/`. Never change core behavior just to serve a demo. Game demonstrations use simulated data and stay disconnected from games.
- Prefer events to per-frame work. Preserve bounded collections, recycling, lazy loading and scoped cleanup. Exercise teardown and verify destroyed components release owned instances, connections, tasks and callbacks. Back performance claims with measurements and their limitations.
- Keep generated dependencies, reference checkouts, caches and captures under ignored `.dev-tools/`. Record confirmed URLs, pins and licenses in the [reference inventory](docs/competitors.md). Keep third-party reference code out of runtime and distribution.

## Verification and delivery

- Preserve the Roblox package in `src/` and standalone `dist/Monolith.luau`. After library source changes run `node tools/bundle.mjs`, then `node tools/bundle.mjs --check`. Never hand-edit the generated bundle.
- Follow [Linux cloud setup](docs/cloud-development.md) or [Windows setup](docs/native-development.md). On configured Linux, run `source tools/cloud-env.sh` in each Bash shell. Use `examples/` stories and `tests/` fixtures for source and bundle. Run the relevant native suite before reporting success. Report partial checks as partial.
- Prefer the emulator and native renderer. For visual changes inspect actual desktop and compact PNGs, landscape where relevant, and an interactive state. Check clipping, contrast, legibility, focus, input and overlays. Apply the [visual gate](DESIGN.md#visual-acceptance) before producing final assets. Record exactly which views and interactions were checked and distinguish offline, browser, Studio and real-device evidence.
- Reuse existing work. Avoid repeated broad scans, unnecessary agents, repeated installs, retesting unchanged code, redundant captures and excessive updates. Keep correctness and visual review intact. For substantial tasks leave a short handoff in [PROGRESS.md](PROGRESS.md) with checkpoint, completed work, files, verification, known issues, environment limits, remaining goals and exact continuation steps.
