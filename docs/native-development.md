# Native development checks

Run from the project root on Windows. The installer uses versioned upstream releases. Tool downloads and check outputs live in the ignored `.dev-tools/` directory. The installer verifies the renderer archive and executable against SHA-256 checksums and installs the binary next to its source notes under `tools/roblox-ui-renderer/`. The executable is gitignored.

```powershell
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools/install-native-tools.ps1
.dev-tools/stylua/stylua.exe src examples tests
node tools/bundle.mjs
powershell.exe -NoProfile -ExecutionPolicy RemoteSigned -File tools/check-native.ps1
```

| Tool | Project role |
| --- | --- |
| [Roblox Engine Emulator](https://github.com/Anime-Vanguards/roblox-engine-emulator) | Runs the callback, profile, icon mapping, and cleanup assertions directly against modular and bundled Monolith. |
| [Roblox UI Renderer](https://github.com/Anime-Vanguards/roblox-ui-renderer) | Runs the native showcase and color editor stories and captures their actual Roblox GUI trees. The renderer embeds the engine emulator. [Pinned source and engine revision](../tools/roblox-ui-renderer/SOURCE.md) |
| [Luau](https://github.com/luau-lang/luau) | Compiles source, examples, tests, and the standalone distribution to check syntax and code generation. |
| [Luau LSP](https://github.com/JohnnyMorganz/luau-lsp) | Analyzes source and examples with Roblox API definitions and the showcase Rojo sourcemap. Diagnostics are saved to `.dev-tools/checks/luau-lsp.log`. The project has outstanding type diagnostics. Pass `-StrictTypes` to make them fail the command. |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | Formats handwritten Luau and checks it for drift. Generated icon packs and distribution files are skipped. |
| [Selene](https://github.com/Kampfkarren/selene) | Lints Luau using Roblox globals and Monolith's local signature for Luau's optional `assert` message. |

For UI changes, open the PNGs under `.dev-tools/checks/` before approving the change. Review text legibility, spacing, clipping, control alignment, and popup placement at both sizes. For an additional view of relative placement, inspect the corresponding `scene.json`. Offline captures can omit remote Roblox image assets. Validate live texture delivery and device input in Roblox Studio.
