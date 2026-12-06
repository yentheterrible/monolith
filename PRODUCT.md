# Monolith

<!-- impeccable:product-schema 1 -->

## Platform

Roblox client UI on desktop, touch devices, and consoles. Native Luau and Roblox Instances form the runtime. Developers install Monolith as a module and mount it in their own experience.

## Users and purpose

Roblox developers use Monolith to build settings screens, tool panels, and other application-style interfaces. Players need to find a setting, understand its effect, and change it with the input method they already use. The library is independent of gameplay and requires no external service for its core features.

## Product principles

- A developer can assemble a window with a small, typed API and extend it without changing the library internals.
- One settings row can hold multiple coordinated controls. Search can move a player straight to the relevant setting.
- State, input, and resources have clear owners. Closing a window or replacing a component releases its resources.
- Keyboard, touch, and gamepad share the same controls and state. The layout adapts to the viewport and text scale.
- Release builds come from the modular source. Benchmarks and verification results accompany claims about performance or coverage.

## First surface

Appearance is the proposed first showcase page. It exercises grouped settings, compound rows, theme changes, and navigation to a specific setting from search. Read [the design foundation](DESIGN.md) and [the architecture and development checklist](docs/architecture.md) for the draft contract.
