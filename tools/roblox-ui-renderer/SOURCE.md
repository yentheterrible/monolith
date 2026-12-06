# Corresponding Source

This rur-native binary is distributed under GPL-3.0-or-later.

Source: https://github.com/Anime-Vanguards/roblox-ui-renderer/tree/771f6cb3e48030a8b28e30dc97400b8f7c8b17e6
Commit: 771f6cb3e48030a8b28e30dc97400b8f7c8b17e6 (version v0.21.0)
GitHub source archive: https://github.com/Anime-Vanguards/roblox-ui-renderer/archive/771f6cb3e48030a8b28e30dc97400b8f7c8b17e6.tar.gz
For a dry run or the canary, the commit above identifies the source; the version tag may not exist yet, or name an older commit.

Rust crates are pinned by native/Cargo.lock. Crates.io packages include their SHA-256 checksums there.
Git dependencies (including their vendored sources):
- https://github.com/Anime-Vanguards/roblox-engine-emulator at 92eb5c5fcc26a3613db124a224ed8b0442495006
- https://github.com/Anime-Vanguards/roblox-object-renderer at 764e7d23a097c9bd557ef98eb4f22693bb5357f3
- https://github.com/Anime-Vanguards/roblox-object-renderer at 29328df2a776d450acd808ca787fdcb0758858ac

FreeType 2.14.2: the exact SHA-256-checked freetype-2.14.2.tar.gz used for the build is attached to this release.

Rebuild with Rust 1.90.0 and a C++ toolchain: npm ci; node tools/native-app/build.mjs --prepare; then, in native/, cargo build --profile dist --locked --bin rur-native --target <triple>.
Set RUR_RELEASE_BUILD=1 for that cargo build, which makes the binary use standalone defaults, and set RUR_FREETYPE_SRC to the prepared freetype-2.14.2 directory. The public default features are used.
Target triples: x86_64-pc-windows-msvc, x86_64-unknown-linux-gnu, aarch64-apple-darwin. On Windows set RUSTFLAGS=-C target-feature=+crt-static before building, to include the C runtime. See .github/workflows/release.yml at that commit for system build packages.
