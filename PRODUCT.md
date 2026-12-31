# Monolith

<!-- impeccable:product-schema 1 -->

## Users and purpose

Monolith is intended for standalone, executor-hosted Luau client interfaces, from compact utilities and settings to larger multi-page applications. Players should be able to find an action, understand its effect and use it with their preferred input. The host owns application logic, data and persistence. Examples use local or simulated state.

## What ships today

[The entry point](src/init.luau) reports `0.1.0-dev`. The public entry point is the [standalone Luau bundle](dist/Monolith.luau), evaluated by a host that supports `loadstring` and Roblox client APIs. The modular package is retained for development and testing. Roblox Instances form the retained GUI.

Windows support responsive navigation, categories, subtabs, search and commands. Sections compose controls, data views and custom content. Value handles expose changes, and profiles support memory storage and host-provided adapters. Dialogs, notifications, menus, tooltips, keybinds and localization support application flows. See the [quick start](README.md#getting-started), [API reference](https://monolith.yentheterrible.workers.dev/docs/controls/) and [component inventory](DESIGN.md#choose-components-by-purpose).

## Product principles

- Give developers useful defaults and explicit ownership of state, input and lifetime. Keep the public API stable and release the bundle from modular source.
- Support distinct compositions, branding and behavior without forks. Theme roles, materials, icons, wallpapers and motion should work together. Preserve the restrained Graphite default and the interaction refinement inspired by macOS and Raycast.
- Keep work proportional to what is visible or changing. Measure the relevant workload before making performance claims.

## Direction and status

This is a development build. Priorities are reliable lifecycle and input behavior, readable layouts at different sizes, accessible navigation and customization that preserves coherence. Validate keyboard, gamepad, touch, scaling, asset delivery and performance in Studio and on target hardware. Offline tests cover specific cases only. [Release evidence](docs/release-verification.md) and [current handoff](PROGRESS.md) describe remaining work.
