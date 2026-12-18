#!/usr/bin/env bash
set -euo pipefail
export SCALE=3
node tools/film/symbols.cjs
for name in "$@"; do
    case "$name" in
        Spectre|Ascend|Velocity|Universal) states=(main detail component mark) ;;
        Monolith) states=(mark) ;;
        *) echo "Supply one or more application names or Monolith" >&2; exit 2 ;;
    esac
    for state in "${states[@]}"; do
        for matte in 000000 FFFFFF; do
            story="$name"
            args=""
            case "$state" in
                mark) story=Brand; args=",\"Name\":\"$name\"" ;;
                detail) args=',"Detail":true' ;;
                component) args=',"Isolate":true' ;;
            esac
            bash tools/film/review.sh "$story" "$name-$state-$matte" --controls "{\"Matte\":\"$matte\"$args}"
        done
    done
done
