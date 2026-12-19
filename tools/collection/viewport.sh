#!/usr/bin/env bash
# Optional RUR viewport worker. Run from the repo root on x86-64 Linux.
set -euo pipefail
dir=.dev-tools/prism/object
mkdir -p "$dir"
asset=r-object-0.31.0-linux-x86_64.zip
digest=726d1536c25bc637069be721a8c36a68878002093a0fe779d783b55a11b5aa09
if ! [[ -f "$dir/$asset" ]]; then
  curl -fsSL --retry 2 "https://github.com/Anime-Vanguards/r-object/releases/download/v0.31.0/$asset" -o "$dir/$asset.part"
  mv "$dir/$asset.part" "$dir/$asset"
fi
echo "$digest  $dir/$asset" | sha256sum -c -
unzip -oq "$dir/$asset" -d "$dir"
chmod +x "$dir/r-object"
