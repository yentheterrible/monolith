# MonolithUI Roblox UI tooling

Run `pwsh -File tooling/verify.ps1` from the workspace root to install the smoke project's locked Wally packages, build its Studio place and sourcemap, compile and type-check its Luau, check formatting and lint, run the engine harness, and generate an offline PNG. The place, sourcemap, render, and scene data go to `.local/verification/`.

The Windows tools are installed in `%LOCALAPPDATA%\MonolithUI\bin` and on the user PATH. Studio's local plugins folder contains UI Labs, Flipbook, Rojo, and the Luau LSP companion. The smoke project's package pins are scoped to `tooling/smoke/`.

## References for UI work

The `references/` directory contains separate upstream checkouts for study. Use examples and source from the framework that matches the task.

| Checkout | What to study |
| --- | --- |
| [React Luau](references/react-luau/) | Component composition, state, tests, and how ReactRoblox renders instances |
| [Fusion](references/fusion/) | Reactive properties, scoped ownership, and derived updates |
| [Vide](references/vide/) | Lightweight reactive UI and binding lifecycles |
| [Iris](references/iris/) | Immediate-mode widgets and UI lifecycle |
| [UI Labs](references/ui-labs/) | Isolated component stories and controls |
| [Flipbook](references/flipbook/) | Story discovery, preview lifecycle, and framework adapters |
| [OpenRoblox](references/OpenRoblox/README.md) | Discover Roblox libraries and tooling by category |

For a new or changed UI, exercise an isolated story in the native renderer. Inspect the PNG for layout and typography, and use the scene data to diagnose sizing or positioning. Use an engine harness for behavior that needs Roblox instances, signals, or the scheduler. For Studio testing, use the same story states where the plugin format supports them.

## Additional Luau libraries to evaluate

- [Charm](https://github.com/littensy/charm) for shared reactive state.
- [Trove](https://sleitnick.github.io/RbxUtil/api/Trove/) for cleaning up connections, instances, and other resources.
- [Sift](https://github.com/csqrl/sift) for immutable table updates.
- [t](https://github.com/osyrisrblx/t) for runtime validation at data boundaries.
- [React Spring](https://github.com/chriscerie/react-spring) for spring animations in React Luau.

## Skill routing and verification

Open the outer MonolithUI workspace in Codex to discover its `.agents/skills/`. Run project checks from `.local/monolith/`. The nested checkout is the standalone distribution repository and the outer workspace holds development tooling.

- Use `luau-expert` for Luau language and types, `roblox-ui` for native GUI geometry, input, and lifecycle, and `roblox-toolchain` for Rojo, Wally, and sourcemaps. Treat Fusion examples as references for the current native implementation.
- Use Impeccable or Better Design for visual refinement, Frontend Design or UI/UX Pro Max for design direction, and Frontend Acceptance Review for final comparison against requirements. Consult TopbarPlus for safe-area and overflow patterns and WindUI for customization comparisons.
- Use Lune for pure logic and serialization. Keep the existing Roblox Engine Emulator harnesses as the primary automated runtime suite. Run them for input, lifecycle, and state changes. Use the native renderer and input replay for visible changes, including touch landscape and portrait. Confirm behavior involving Roblox Core UI, virtual keyboards, and native timing in Roblox Studio or a real client.
- For lifecycle or performance changes, compare the existing creation/destruction fixture under the same conditions and label counts as emulator results. Use Roblox MicroProfiler and the LibMP reference for real client performance. Run Playwright against the documentation site for web changes.
- Workspace smoke setup is `pwsh -File tooling/verify.ps1`. For product regression checks, use `tools/check-native.ps1 -StrictTypes` from the nested checkout. For an integrity-only check, use `node tools/bundle.mjs --check`.
