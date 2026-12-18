#!/usr/bin/env bash
# Adapted from bd8d8c7. Only the YAML generator is built here. Lint uses the release binary.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
cache="$PWD/.dev-tools/cache"
repo="$PWD/.dev-tools/references/tooling/selene"
pin=37118d0bc7abc21d4842f41bbaa436aa34171907
for cmd in python3 cc; do
    command -v "$cmd" >/dev/null || { echo "Selene fallback requires $cmd" >&2; exit 1; }
done
mkdir -p "$cache/selene"
if [[ ! -d "$repo/.git" ]]; then git init -q "$repo"; fi
if ! git -C "$repo" cat-file -e "$pin^{commit}" 2>/dev/null; then
    git -C "$repo" fetch --depth=1 https://github.com/Kampfkarren/selene.git "$pin"
fi
work=$(mktemp -d "$cache/selene-source.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
git -C "$repo" archive "$pin" | tar -x -C "$work"
export CARGO_HOME="$cache/cargo" RUSTUP_HOME="$cache/rustup" RUSTUP_TOOLCHAIN=1.90.0
if [[ ! -x "$CARGO_HOME/bin/rustup" ]]; then
    curl -fsSL --retry 3 https://static.rust-lang.org/rustup/archive/1.28.2/x86_64-unknown-linux-gnu/rustup-init -o "$work/rustup-init"
    echo "20a06e644b0d9bd2fbdbfd52d42540bdde820ea7df86e92e533c073da0cdd43c  $work/rustup-init" | sha256sum -c -
    chmod 755 "$work/rustup-init"
    "$work/rustup-init" -y --no-modify-path --profile minimal --default-toolchain 1.90.0
fi
if ! "$CARGO_HOME/bin/rustup" which rustc >/dev/null 2>&1; then
    "$CARGO_HOME/bin/rustup" toolchain install 1.90.0 --profile minimal --no-self-update
fi
curl -fsSL --retry 2 https://raw.githubusercontent.com/CloneTrooper1019/Roblox-Client-Tracker/4b5c98b994505976bace94f57b458306d223e7f2/API-Dump.json -o "$work/API-Dump.json"
printf '%s  %s\n' 24c31b212c881c553e1ec0a7250d330a78860cd53d5520551e23ade3b5ac7474 "$work/API-Dump.json" | sha256sum -c -
python3 - "$work" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1]) / 'selene/src/roblox/generate_std.rs'
src = p.read_text()
start = src.index('const API_DUMP:')
end = src.index('pub struct RobloxGenerator',start)
src = src[:start]+src[end:]
start = src.index('let api: ApiDump = ureq::get(API_DUMP)')
end = src.index('self.write_class(',start)
src = src[:start]+'''let path = std::env::var("SELENE_ROBLOX_API_DUMP").context("missing local API dump path")?;
        let api: ApiDump = serde_json::from_reader(std::fs::File::open(path)?)
            .context("error when parsing pinned local API dump")?;

        '''+src[end:]
p.write_text(src)
PY
cd "$work"
"$CARGO_HOME/bin/cargo" build --quiet --locked --bin selene -j 2
mkdir -p "$cache/selene"
SELENE_ROBLOX_API_DUMP="$work/API-Dump.json" "$work/target/debug/selene" generate-roblox-std
install -m 0644 roblox.yml "$cache/selene/roblox.yml"
