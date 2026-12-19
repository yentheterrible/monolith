# Native development checks

For Linux, use the [cloud setup](cloud-development.md). On Windows run from the project root in one PowerShell 7 session with Node 24. The installer uses versioned upstream releases. Tool downloads and check outputs live in the ignored `.dev-tools/` directory. The installer verifies release archives and Roblox definitions against SHA-256 pins, checks cached executable hashes, verifies the renderer executable and installs the binary next to its source notes under `tools/roblox-ui-renderer/`. The executable is gitignored.

```powershell
./tools/install-native-tools.ps1
./tools/install-render-assets.ps1
node tools/bundle.mjs --check
./tools/check-native.ps1 -StrictTypes
```

| Tool | Project role |
| --- | --- |
| [Roblox Engine Emulator](https://github.com/Anime-Vanguards/roblox-engine-emulator) | Runs the callback, profile, icon mapping, and cleanup assertions directly against modular and bundled Monolith. |
| [Roblox UI Renderer](https://github.com/Anime-Vanguards/roblox-ui-renderer) | Runs the native showcase and color editor stories and captures their actual Roblox GUI trees. The renderer embeds the engine emulator. [Pinned source and engine revision](../tools/roblox-ui-renderer/SOURCE.md) |
| [Luau](https://github.com/luau-lang/luau) | Compiles source, examples, tests, and the standalone distribution to check syntax and code generation. |
| [Luau LSP](https://github.com/JohnnyMorganz/luau-lsp) | Analyzes source and examples with Roblox API definitions and the showcase Rojo sourcemap. Diagnostics are saved to `.dev-tools/checks/luau-lsp.log`. Pass `-StrictTypes` to make them fail the command. |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | Formats handwritten Luau and checks it for drift. Generated icon packs and distribution files are skipped. |
| [Selene](https://github.com/Kampfkarren/selene) | Lints Luau using Roblox globals and Monolith's local signature for Luau's optional `assert` message. |

After editing library source run `node tools/bundle.mjs`. Use `.dev-tools/stylua/stylua.exe --check src examples tests` for a read-only format check.

The render asset installer sets `RUR_ROBLOX_CONTENT` for the session. It extracts fonts, BuilderIcons and UI textures from SHA-256 pinned Roblox Studio CDN packages into ignored `.dev-tools/studio/`. Run it again in a new session to reuse the cached archives. Missing fonts can change text measurements and prevent scroll areas from being created. Do not distribute these packages.

For UI changes, open the PNGs under `.dev-tools/checks/` before approving the change. Review text legibility, spacing, clipping, control alignment, and popup placement at both sizes. For an additional view of relative placement, inspect the corresponding `scene.json`. Offline captures can omit remote Roblox image assets. Validate live texture delivery and device input in Roblox Studio.

Pass `-StrictTypes` to gate on Luau LSP diagnostics. The Windows GitHub Actions workflow uses `-StrictTypes -SceneOnly` to run the same interaction and scene assertions without allocating a GPU PNG renderer. A parallel Ubuntu job renders the 23 public PNGs with software Vulkan. The Windows comparison job checks fixture membership, dimensions and file hashes against the reviewed regression reference. Use `node tools/gallery.mjs check` locally. [Publication comparisons](release-verification.md#native-gallery-checks) use System.Drawing on Windows and ImageMagick on Linux. Reserve it for gallery work. Run the full PNG suite locally for visual sign-off. See the [verification notes](release-verification.md) and [benchmark methodology](benchmarks.md) for measured coverage and outstanding gates.

Set `RUR_VIEWPORT_WORKER` to the path of a compatible `ror.exe` for rendered geometry inside viewport captures. The camera and object hierarchy can be checked from the native scene without the worker. Offline PNGs require the relevant assets to be cached. [Viewport rendering setup](https://github.com/Anime-Vanguards/roblox-ui-renderer/blob/main/docs/viewports.md)
