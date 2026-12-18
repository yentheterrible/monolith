#!/usr/bin/env bash
set -euo pipefail

if [[ $# != 2 || ! -d "$1" || ! -d "$2" ]]; then
    echo 'Usage: bash tools/compare-captures.sh BASELINE_DIRECTORY CURRENT_DIRECTORY' >&2
    exit 2
fi
baseline="$(cd -- "$1" && pwd)"
current="$(cd -- "$2" && pwd)"
if command -v magick >/dev/null; then
    compare=(magick compare)
else
    compare=(compare)
fi
if ! command -v "${compare[0]}" >/dev/null; then
    echo 'Install ImageMagick to compare capture pixels.' >&2
    exit 2
fi

shopt -s nullglob
expected=("$baseline"/*/render.png)
actual=("$current"/*/render.png)
if (( ${#expected[@]} == 0 )); then
    echo 'No baseline PNGs were found.' >&2
    exit 2
fi

status=0
for image in "${expected[@]}"; do
    path="${image#"$baseline"/}"
    if [[ ! -f "$current/$path" ]]; then
        echo "Missing capture: $path" >&2
        status=1
    elif metric=$("${compare[@]}" -metric AE "$image" "$current/$path" null: 2>&1); then
        echo "Match: $path"
    else
        echo "Comparison failed: $path ($metric)" >&2
        status=1
    fi
done
for image in "${actual[@]}"; do
    path="${image#"$current"/}"
    if [[ ! -f "$baseline/$path" ]]; then
        echo "Missing baseline: $path" >&2
        status=1
    fi
done
exit "$status"
