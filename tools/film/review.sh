#!/usr/bin/env bash
set -euo pipefail
source tools/cloud-env.sh
case "$1" in
Spectre) viewport=868x538 ;;
Ascend) viewport=948x608 ;;
Velocity) viewport=808x468 ;;
Universal) viewport=728x528 ;;
Brand) viewport=360x360 ;;
*) exit 2 ;;
esac
dest=".dev-tools/film/${2:-$1}"
mkdir -p "$dest"
shift_args=2
.dev-tools/rur/rur-native render --offline --rojo examples/film.project.json --story "examples/film/$1.story.luau" --dir "$dest" --viewport "$viewport" --scale "${SCALE:-1}" "${@:3}" > "$dest/report.json"
