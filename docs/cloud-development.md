# Monolith on Codex Cloud

Use x86-64 Linux and the current `main` checkout. Commands start at the repository root. No root npm installation is needed. For PowerShell on Windows see [native development](native-development.md).

## Configure a reusable environment

1. In **Settings → Codex Cloud → Environments**, create or edit the environment for `yentheterrible/monolith`, select `main` and provision Node 24 (CI uses 24.11.1). Use a Debian or Ubuntu image with the prerequisites below. Keep the checkout writable by the task user.
2. In the setup command field, or in the environment setup chat after checkout, run the following command from the repository root. Use the same command for maintenance if available. Omit `--references` for a smaller native-only setup.

   ```bash
   bash tools/setup-cloud.sh --references
   ```

3. Review the settings and choose **Save for future chats** in the setup editor. Wait for publication. Start a fresh chat with that environment, verify the checkout and run the activation and scene check below. If the environment only saves settings, rerun setup in each new checkout. Setup is safe to repeat.
4. In each new Bash shell activate the workspace. Exports from the setup process cannot change its parent or later shells.

   ```bash
   source tools/cloud-env.sh
   pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes -SceneOnly
   ```

Git preserves instructions, scripts, checksums, stories and fixtures. Ordinary Cloud tasks have separate workspaces. Applying settings to one chat does not snapshot installed packages. A published setup snapshot may seed ignored files. Check before relying on them. Preserve `.dev-tools/` as a private cache when supported. Recreate tools and assets if absent. Keep reviewed baselines separately. Never commit generated dependencies, Studio packages or captures. Account plugins and file permissions require separate [connection checks](competitors.md#account-and-skill-inventory).

## Dependencies and trust

Start with Bash, Node 24, Git, curl, CA certificates, unzip, tar and GNU utilities. Use PowerShell 7, ImageMagick, `libudev1`, `libvulkan1` and `mesa-vulkan-drivers`. A root Debian/Ubuntu setup image installs missing system packages. On a managed non-root image provide missing packages in the image. On Debian 13 with the Vulkan loader and LLVM 19, setup can extract the signed-index-pinned Mesa 25.0.7-2+deb13u1 package locally. Respect explicit Vulkan driver overrides. With no system PowerShell the script uses the [PowerShell 7.7.1 release](https://github.com/PowerShell/PowerShell/releases/tag/v7.7.1) digest and installs privately. Activation sets private XDG paths, runtime mode 0700, local tool paths and `RUR_ROBLOX_CONTENT`. This also supports read-only home directories.

| Verified release | Upstream and use |
| --- | --- |
| Luau 0.749 | [Luau](https://github.com/luau-lang/luau/releases/tag/0.749) CLI and bytecode compiler |
| Luau LSP 1.70.1 | [LSP and matching Roblox definitions](https://github.com/JohnnyMorganz/luau-lsp/tree/1.70.1) for strict analysis |
| StyLua 2.6.0 | [Formatter](https://github.com/JohnnyMorganz/StyLua/releases/tag/v2.6.0) |
| Selene 0.33.0 | [Linter](https://github.com/Kampfkarren/selene/releases/tag/0.33.0) with the project’s Roblox standard library extension |
| Rojo 7.6.1 | [Sourcemap generator](https://github.com/rojo-rbx/rojo/releases/tag/v7.6.1) |
| Roblox Engine Emulator 0.21.0 | [REE](https://github.com/Anime-Vanguards/roblox-engine-emulator/releases/tag/v0.21.0) for offline Luau harnesses |
| Roblox UI Renderer 0.21.0 | [RUR](https://github.com/Anime-Vanguards/roblox-ui-renderer/releases/tag/v0.21.0) for scenes and PNGs. [GPL source and embedded revisions](../tools/roblox-ui-renderer/SOURCE.md) |

`bash tools/install-native-tools-linux.sh` installs just this table. The [installer](../tools/install-native-tools-linux.sh) verifies release ZIP hashes. The [Linux manifest](../tools/native-linux.sha256) verifies extracted tools and the definitions, including cache hits. Luau is identified by its release and hashes. Setup also compiles a small input. The [asset installer](../tools/install-render-assets.ps1) checks three SHA-256-pinned Studio archives at `version-1c723b482cbb4ba4` for Builder Sans, BuilderIcons, other fonts and UI textures. Missing fonts can change layout and scrolling.

Selene normally fetches Roblox definitions into `.dev-tools/cache/selene/` and may try refreshing after six hours. If the initial built-in fetch fails, [the fallback](../tools/selene-fallback.sh) needs Python 3, a C compiler/linker and additional disk space. It uses [Selene source](https://github.com/Kampfkarren/selene/tree/37118d0bc7abc21d4842f41bbaa436aa34171907) (MPL-2.0), rustup 1.28.2, Rust 1.90.0 and Cargo.lock to generate only the YAML using a [checksummed API dump](https://github.com/CloneTrooper1019/Roblox-Client-Tracker/tree/4b5c98b994505976bace94f57b458306d223e7f2). Lint still runs the pinned release. To regenerate that cache directly run `bash tools/selene-fallback.sh`.

Allow outbound HTTPS for setup to `github.com`, `release-assets.githubusercontent.com`, `objects.githubusercontent.com`, `raw.githubusercontent.com`, `setup.rbxcdn.com` and the configured OS mirrors (including `deb.debian.org` for local Mesa). The fallback also needs `static.rust-lang.org`, `index.crates.io` and `static.crates.io`. Allow Git reads of the [selected references](competitors.md) if requested. A checkout-only policy requires a prepared cache. Keep TLS and checksum verification enabled. Investigate a mismatch before changing pins.

## Offline verification

After activation, the strict scene command above checks the bundle, formatting, lint, compilation, source and standalone runtime, interaction replays, scene assertions, Rojo and LSP. It skips PNG rendering. A minimal real GUI render uses an existing story.

```bash
.dev-tools/rur/rur-native render --offline --rojo showcase.project.json \
  --story examples/NativeFoundation.story.luau --viewport 1120x760 --scale 1 \
  --dir .dev-tools/smoke/NativeFoundation-1120x760
.dev-tools/rur/rur-native render --offline --rojo showcase.project.json \
  --story examples/ContextMenu.story.luau --viewport 390x844 --scale 1 \
  --actions tests/context-menu.actions.json --dir .dev-tools/smoke/ContextMenu-390x844
```

Open both `render.png` files and inspect the corresponding `scene.json`. The compact keyboard replay should show “Duplicate selected”. For the complete PNG suite use `pwsh -NoProfile -File tools/check-native.ps1 -StrictTypes`. Outputs go to `.dev-tools/checks/`, including fixture JSON and `luau-lsp.log`. Older PNGs may remain after scene-only runs. Compare reviewed, matching sets with `bash tools/compare-captures.sh .dev-tools/baseline .dev-tools/checks` using the same assets, backend, renderer, scale and viewports. ImageMagick checks exact pixels and missing or extra capture names.

The separate `node tools/gallery.mjs render` generates all public views in `.dev-tools/gallery/`. Reserve this for gallery work. Use `node tools/gallery.mjs check` for the regression check. Linux uses ImageMagick for the same BGRA pixel format as Windows System.Drawing. See [the regression and publication checks](release-verification.md#native-gallery-checks). The optional object worker for 3D viewport geometry is described in [native development](native-development.md). If the pinned Linux worker is missing, run `bash tools/collection/viewport.sh`. Set `export RUR_VIEWPORT_WORKER="$PWD/.dev-tools/prism/object/r-object"` before the full suite. Without it inspect camera and hierarchy only. The browser catalog at `node tools/serve-preview.mjs` (port 4173) is a separate reference and may contact `thumbnails.roblox.com`. It cannot verify native behavior.

Offline rendering executes Roblox GUI trees outside Studio. Inspect results against the [visual gate](../DESIGN.md#visual-acceptance). Verify live client compatibility, remote texture delivery, touch, gamepad and device performance separately in Studio and on hardware.
