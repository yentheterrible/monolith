# Monolith development

- Run commands from the repository root. Keep generated dependencies, local reference checkouts, and capture output under ignored `.dev-tools/`.
- Preserve the Roblox package in `src/` and standalone distribution in `dist/Monolith.luau`. Run `node tools/bundle.mjs` after source changes and `node tools/bundle.mjs --check` to verify the distribution.
- Follow [cloud setup](docs/cloud-development.md) or [Windows setup](docs/native-development.md). Run the complete native check suite before claiming a runtime or visual check passed.
- Use `examples/` stories and `tests/` fixtures for source and bundle behavior. Review desktop and compact captures for clipping, contrast, text legibility, input, and overlay placement. Record which views and interactions were actually checked.
- Keep third-party references out of runtime and distribution. Record confirmed upstream URLs and pinned revisions in the cloud setup guide.
