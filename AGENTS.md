# Monolith development

Monolith ships as a native Roblox Luau library. Use the native stories for visual review. The HTML preview is a visual reference.

Use the pinned tools and commands in [Native development checks](docs/native-development.md). Run StyLua, Selene, Luau compilation, Luau LSP, the Roblox Engine Emulator runtime fixture, and Roblox UI Renderer captures for native changes. For visual changes, inspect the captures and record which behavior was verified in the emulator and which was verified in Studio. Rebuild the standalone distribution when library source changes.

Use the [native foundation review](docs/native-visual-review.md) for design decisions. After each significant native UI change, compare a new capture with the intended reference at a comparable scale and inspect an applicable interactive state. Correct visible defects and render again. Record remaining limitations and keep the review focused on the smallest set of components that demonstrates the change.
