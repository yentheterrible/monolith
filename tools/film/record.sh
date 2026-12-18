#!/usr/bin/env bash
set -euo pipefail
source tools/cloud-env.sh
case "$1" in
Spectre) viewport=868x538; frames=204 ;;
Ascend) viewport=948x608; frames=216 ;;
Velocity) viewport=808x468; frames=216 ;;
Universal) viewport=728x528; frames=216 ;;
*) exit 2 ;;
esac
out=".dev-tools/film/$1-motion"
node tools/film/replay.cjs "$1"
mkdir -p "$out"
.dev-tools/rur/rur-native --headless --offline --rojo examples/film.project.json --story "examples/film/$1.story.luau" \
 --benchmark "$frames" --save-frames --dt 0.016666666666666666 --warmup 0 --scale "${SCALE:-3}" --viewport "$viewport" \
 --actions ".dev-tools/film/$1.json" --controls '{"Replay":true}' --out "$out" > "$out/log" 2>&1 || { tail -c 1000 "$out/log"; exit 1; }
ffmpeg -loglevel error -y -framerate 60 -i "$out/frames/%05d.png" -frames:v "$frames" -an -c:v libx264 -preset veryfast -crf 13 -pix_fmt yuv420p -movflags +faststart "$out/$1.mp4"
