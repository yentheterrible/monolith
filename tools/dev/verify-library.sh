#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/paths.sh"
cd "$repo"
export XDG_CACHE_HOME="$infra/cache"
node tools/bundle.mjs --check
bin="$PWD/.dev-tools/linux-x86_64"
"$bin/stylua" --check src examples tests
"$bin/selene" src examples tests
mapfile -d '' files < <(find src examples tests -name '*.luau' -print0)
"$bin/luau-compile" --null "${files[@]}" dist/Monolith.luau
out="$PWD/.dev-tools/checks-linux"
mkdir -p "$out"
fixtures=(runtime standard-components)
if [[ -f tests/core-experience.harness.luau ]]; then
  fixtures+=(core-experience)
fi
fixtures+=(performance)
for fixture in "${fixtures[@]}"; do
  case "$fixture" in
    runtime) seconds=1; marker=SourceAndBundlePassed; extra=(--mount ReplicatedStorage/RuntimeStory=tests/runtime.story.luau);;
    standard-components) seconds=3; marker=StandardComponentsPassed; extra=();;
    core-experience) seconds=3; marker=CoreExperiencePassed; extra=();;
    performance) seconds=5; marker=PerformancePassed; extra=();;
  esac
  "$bin/ree" run --offline --seconds "$seconds" --rojo tests/runtime.project.json "${extra[@]}" --harness "tests/$fixture.harness.luau" > "$out/$fixture.json"
  python3 -c 'import sys,json; raw=open(sys.argv[1]).read(); r=json.loads(raw); assert r["status"]=="ok" and r["errors"]==0 and sys.argv[2] in raw; print(sys.argv[2])' "$out/$fixture.json" "$marker"
done
"$bin/rojo" sourcemap showcase.project.json --output "$out/sourcemap.json"
"$bin/luau-lsp" analyze --formatter gnu --definitions "@roblox=$bin/roblox.d.luau" --sourcemap "$out/sourcemap.json" src examples
