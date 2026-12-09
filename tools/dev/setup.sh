#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/paths.sh"

if [[ "$(uname -sm)" != 'Linux x86_64' ]]; then
  printf 'This setup uses Linux x86_64 release binaries.\n' >&2
  exit 1
fi

bash "$scripts/install-library-tools.sh"
python3 "$scripts/restore-references.py"
python3 "$scripts/configure-skills.py"

if [[ ! -s "$infra/cache/selene/roblox.yml" ]]; then
  bash "$scripts/selene-fallback.sh"
fi
