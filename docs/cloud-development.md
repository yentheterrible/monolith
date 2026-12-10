# Monolith on Codex Cloud

Use an x86-64 Linux Codex environment attached to the Monolith repository. In the environment setup, make Node.js 24.11.1, PowerShell 7 (`pwsh`), Bash, curl, unzip, and standard GNU core utilities available. Node is pinned to the existing CI version. The in-repository bundler and web preview server use Node built-ins. There is no root npm manifest to install.

The setup process needs download access to GitHub Releases and raw.githubusercontent.com. The Linux script checks release zip SHA-256 digests, installs native tools into ignored `.dev-tools/`, and can be rerun in a fresh checkout. Store the setup command in the Codex environment settings if the checkout is rebuilt between sessions. Git tracks the setup and instructions. Tool caches and capture baselines only persist when the environment retains them or they are saved as artifacts.

```sh
bash tools/install-native-tools-linux.sh
pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes -SceneOnly
```

| Pin | Upstream |
| --- | --- |
| Luau 0.749 | [luau-lang/luau](https://github.com/luau-lang/luau/releases/tag/0.749) |
| Luau LSP and Roblox definitions 1.70.1 | [JohnnyMorganz/luau-lsp](https://github.com/JohnnyMorganz/luau-lsp/releases/tag/1.70.1) |
| StyLua 2.6.0 | [JohnnyMorganz/StyLua](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.6.0) |
| Selene 0.33.0 | [Kampfkarren/selene](https://github.com/Kampfkarren/selene/releases/tag/0.33.0) |
| Rojo 7.6.1 | [rojo-rbx/rojo](https://github.com/rojo-rbx/rojo/releases/tag/v7.6.1) |
| Emulator 0.21.0 | [Anime-Vanguards/roblox-engine-emulator](https://github.com/Anime-Vanguards/roblox-engine-emulator/releases/tag/v0.21.0) |
| Native renderer 0.21.0 | [Anime-Vanguards/roblox-ui-renderer](https://github.com/Anime-Vanguards/roblox-ui-renderer/releases/tag/v0.21.0) |

## Runtime, visual review, and performance

Omit `-SceneOnly` to capture PNGs. On Ubuntu, install `mesa-vulkan-drivers` and `libudev1` for headless software rendering. If needed, set `XDG_RUNTIME_DIR` to an existing private writable runtime directory. To verify actual Studio rendering, remote asset delivery, and live device input, run a Roblox Studio playtest.

The shared checks cover the standalone bundle, formatting, lint, Luau compilation, emulator assertions, performance fixtures, interaction replay, scene assertions, and Roblox-aware LSP diagnostics. Outputs are under `.dev-tools/checks/`. Copy a reviewed PNG run to a separate ignored baseline directory or save it in an artifact store. Use the same renderer version, viewport sizes, assets, fonts, and graphics backend when comparing. Install ImageMagick for exact pixel comparison.

```sh
pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes
bash tools/compare-captures.sh .dev-tools/baseline .dev-tools/checks
node tools/serve-preview.mjs
```

The preview server serves the web catalog on port 4173 through the environment's port forwarding. Open the native PNGs separately to review the Roblox stories. Reproduce the optional [WindUI comparison](benchmarks.md) by checking out [Footagesus/WindUI at d2c9bac](https://github.com/Footagesus/WindUI/tree/d2c9bac5f96f997418d680d19cb759892542e492) under `.dev-tools/references/` and passing its `dist/main.lua` to `tools/compare-native.ps1 -WindUI`. Emulator reports measure offline behavior and whole-process time.

## Design references and skills

The repository history inspected for the migration did not identify the exact upstreams for Better Design or Frontend Codex Skills. The old development branch ignored local `AGENTS.md`, `PRODUCT.md`, `DESIGN.md`, `docs/competitors.md`, and other design notes. Recover the original Git remotes and Codex skill/configuration files from the Windows setup or a backup before cloning those references. Place confirmed reference checkouts under `.dev-tools/references/` and record their URL and revision here. Install confirmed agent skills into the cloud environment's supported skill location.

The Codex session catalog includes Impeccable for UI design and accessibility, Product Design for design QA, and Build Web Apps for frontend implementation and browser testing guidance. Plugin availability depends on the session. Figma requires a working account connection and access to the relevant design files. The [Monolith documentation repository](https://github.com/yentheterrible/monolith-docs) and the pinned WindUI benchmark are identifiable from GitHub. Their presence does not establish which references were installed on Windows.
