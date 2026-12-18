# External references and design tools

The original review in [56654ee](https://github.com/yentheterrible/monolith/blob/56654ee/docs/competitors.md) covered settings APIs, grouped controls, immediate-mode tools and reactive composition. Its gap list predates current profiles, notifications and data views. Follow current source for capabilities. Do not import reference code, branding or artwork into Monolith.

## Recovered pins

The [development manifest](https://github.com/yentheterrible/monolith/blob/bd8d8c7ae6cf203493d0359cf3b5e5a550fe9271/tools/dev/references.json) and its sibling `configure-skills.py` identify the three design sources by URL, revision and skill path. These are verified historical repository pins. The lost Windows installation itself cannot be inspected.

Run `bash tools/restore-references.sh` from the root. It checks out the first four sources below under ignored `.dev-tools/references/`, verifies revisions and checks for local edits. Preserve any unexpected checkout before retrying. These snapshots are optional for the native suite.

| Source | Revision | Purpose, rights and recovery status |
| --- | --- | --- |
| [Footagesus/WindUI](https://github.com/Footagesus/WindUI) | `d2c9bac5f96f997418d680d19cb759892542e492` | Recovered 1.6.66 benchmark fixture, MIT. Compare the cost of constructing mixed controls and a large menu in the same offline harness. Preserve Monolith’s own implementation and identity. |
| [Moddingflow/better-design](https://github.com/Moddingflow/better-design) | `c373ad7fa122b8c0d63b1be756443cc93a56e71d` | Better Design, MIT. Recovered native UI direction, motion and accessibility guidance in `better-design/skills/better-design/SKILL.md`. Available for explicit reading. |
| [ElVaddy-lab/frontend-codex-skills](https://github.com/ElVaddy-lab/frontend-codex-skills) | `873a3778538427ae5ea39acd5d8c3303528559d2` | Frontend Codex Skills 1.13.0, MIT. Recovered and checked ten definitions against `frontend-codex-skills/skills.json`. Select a relevant web planning, implementation or QA skill under `skills/<name>/SKILL.md` for web work. |
| [pbakaus/impeccable](https://github.com/pbakaus/impeccable) | `0e75bc064dfb95799c5f21d96482c68d1f5fe0f2` | Impeccable, Apache-2.0 plus third-party notices. Recovered for visual critique, polish and accessibility. Linked as the single general design skill in `.agents/skills/impeccable`. |
| [yentheterrible/monolith-docs](https://github.com/yentheterrible/monolith-docs) | `1c0b51f0fd1305f0827037216985e2dcb6ab352e` | Remote main observed during recovery. No historical pin established. Separate documentation and public assets. No checkout or edits here. Check rights before reuse. |

Keep license and notice files with checkouts. Review third-party assets independently of code licenses. Avoid enabling multiple overlapping design skills. The original review also linked Fluent, Rayfield, LinoriaLib, Iris and Fusion. Consult the historical review for context and the manifest for available pins. No additional libraries are required for development.

For an optional [offline benchmark](benchmarks.md), after cloud activation use `pwsh -NoProfile -File tools/compare-native.ps1 -WindUI .dev-tools/references/WindUI/dist/main.lua`. Reports under `.dev-tools/comparison/` measure whole-process time and fixture counts. Do not extrapolate to client FPS.

## Account and skill inventory

Check the current session before relying on any integration. Account connections, discovered skills, local Markdown instructions and development binaries have separate lifecycles.

- **Product Design** connected during recovery. The session catalog exposed audit, ideate, image-to-code, index and url-to-code skills. Use it for flow audits and prototype reviews.
- **Figma** connected successfully, its official MCP identity check passed and Figma skills became available. No Monolith design file was provided. The Craft Icons community citation is not a project file. For a future design task share the file with the connected Figma account, provide the file or node URL and confirm a metadata read before claiming access.
- **Build Web Apps** was described as frontend implementation and browser-testing guidance. No exact entry appeared in the available plugin or skill catalogs. If available later, search that exact name in Settings → Plugins, confirm its publisher and purpose, then connect it and check the next session. Otherwise recover the original manifest or plugin ID. Sites and similarly named offerings do not establish a match.
- If changing accounts, use [Plugins](https://chatgpt.com/plugins) to connect **Product Design** and **Figma** by exact name. Complete Figma authorization and verify the intended file separately. Repository setup cannot grant access.
- **Impeccable**, **Better Design** and **Frontend Codex Skills** were absent from the starting session catalog. Their recovered files are local skills. Start a new repository session to pick up the Impeccable link on clients supporting repository skills. If discovery is unavailable, read the relevant pinned `SKILL.md` explicitly. No global skill installation is assumed. Apply [Monolith standards](../DESIGN.md) to native work. Browser guidance cannot establish Roblox behavior.
