#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/paths.sh"
cache="$infra/cache"
export CARGO_HOME="$cache/cargo" RUSTUP_HOME="$cache/rustup"
if [[ ! -x "$CARGO_HOME/bin/cargo" ]]; then
  mkdir -p "$cache/rust"
  cd "$cache/rust"
  url=https://static.rust-lang.org/rustup/archive/1.28.2/x86_64-unknown-linux-gnu/rustup-init
  curl -fsSL --retry 2 "$url" -o rustup-init
  curl -fsSL --retry 2 "$url.sha256" -o rustup-init.sha256
  sha256sum -c rustup-init.sha256
  chmod 755 rustup-init
  ./rustup-init -y --no-modify-path --profile minimal --default-toolchain 1.90.0
fi
work=$(mktemp -d "$cache/selene-source.XXXXXX")
cp -a "$infra/references/tooling/selene/." "$work/"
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
"$CARGO_HOME/bin/cargo" build --locked --bin selene -j 4
mkdir -p "$cache/selene"
SELENE_ROBLOX_API_DUMP="$work/API-Dump.json" "$work/target/debug/selene" generate-roblox-std
install -m 0644 roblox.yml "$cache/selene/roblox.yml"
