#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/paths.sh"

while IFS=$'\t' read -r binary version destination format url; do
  [[ "$binary" != file ]] || continue
  target="$repo/.dev-tools/$destination"
  if [[ "$binary" == ror ]]; then
    target="$infra/tools/$destination"
  fi
  if [[ "$format" == file && -s "$target" || "$format" != file && -x "$target" ]]; then
    printf 'Available %s %s\n' "$binary" "$version"
    continue
  fi

  mkdir -p "$(dirname "$target")"
  stage=$(mktemp -d "$(dirname "$target")/.install.XXXXXX")
  trap 'python3 -c "import shutil, sys; shutil.rmtree(sys.argv[1])" "$stage"' EXIT
  archive="${url##*/}"
  curl -fsSL --retry 2 --max-time 120 "$url" -o "$stage/$archive"
  case "$format" in
    file) install -m 0644 "$stage/$archive" "$target" ;;
    zip|zip-sha256)
      if [[ "$format" == zip-sha256 ]]; then
        curl -fsSL --retry 2 --max-time 120 "${url%/*}/SHA256SUMS" -o "$stage/SHA256SUMS"
        checksum=$(awk -v name="$archive" '$2 == name || $2 == "*" name {print $1}' "$stage/SHA256SUMS")
        [[ "$checksum" =~ ^[0-9a-fA-F]{64}$ ]]
        (cd "$stage" && printf '%s  %s\n' "$checksum" "$archive" | sha256sum -c -)
      fi
      unzip -p "$stage/$archive" "$binary" > "$stage/$binary"
      install -m 0755 "$stage/$binary" "$target"
      ;;
    *) printf 'Unknown package format %s\n' "$format" >&2; exit 1 ;;
  esac
  python3 -c 'import shutil, sys; shutil.rmtree(sys.argv[1])' "$stage"
  trap - EXIT
done < "$scripts/dependencies.tsv"
