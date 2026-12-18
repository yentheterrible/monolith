#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != Linux || "$(uname -m)" != x86_64 ]]; then
    echo 'The pinned Linux toolset requires x86-64 Linux.' >&2
    exit 1
fi

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
cache="$PWD/.dev-tools"
mkdir -p "$cache"
scratch="$(mktemp -d "$cache/install.XXXXXXXX")"
trap 'rm -rf -- "$scratch"' EXIT

download() {
    curl --fail --silent --show-error --location --retry 3 "$1" --output "$2"
}

# Verify extracted files too. An executable bit and a stale release marker are insufficient.
verify_file() {
    local entry
    [[ -s "$cache/$1" ]] || return 1
    entry=$(awk -v path="$1" '$2 == path' tools/native-linux.sha256)
    (cd "$cache" && sha256sum --check --status <<< "$entry")
}

install_release() {
    local name="$1" repository="$2" version="$3" asset="$4" digest="$5"
    shift 5
    local destination="$cache/$name" staging="$scratch/$name" binary source ready=1
    if [[ ! -f "$destination/.linux-release" || "$(<"$destination/.linux-release")" != "$digest" ]]; then
        ready=0
    fi
    for binary in "$@"; do
        [[ -x "$destination/$binary" ]] && verify_file "$name/$binary" || ready=0
    done
    if (( ready )); then
        return
    fi

    echo "Installing $name $version"
    mkdir -p "$staging/extracted" "$destination"
    download "https://github.com/$repository/releases/download/$version/$asset" "$staging/$asset"
    printf '%s  %s\n' "$digest" "$staging/$asset" | sha256sum --check --quiet
    unzip -q "$staging/$asset" -d "$staging/extracted"
    for binary in "$@"; do
        source="$(find "$staging/extracted" -type f -name "$binary" -print -quit)"
        if [[ -z "$source" ]]; then
            echo "$binary is missing from $asset" >&2
            exit 1
        fi
        install -m 0755 "$source" "$staging/$binary"
        mv -f -- "$staging/$binary" "$destination/$binary"
    done
    printf '%s\n' "$digest" > "$staging/release"
    mv -f -- "$staging/release" "$destination/.linux-release"
}

install_release luau luau-lang/luau 0.749 luau-ubuntu.zip f568cabf32f3ab69ce164de023cc0a089027092395b03ac66ec7093570f11bc4 luau luau-compile
install_release luau-lsp JohnnyMorganz/luau-lsp 1.70.1 luau-lsp-linux-x86_64.zip 1a2ea1ae4f98f8946cefd970a4b54853e11ab4775e6932faa7f60cf920346567 luau-lsp
install_release stylua JohnnyMorganz/StyLua v2.6.0 stylua-linux-x86_64.zip a485f72bbfa22e4642e77a84b5edc2611a5cab7477b34e2e709dd8f78e919895 stylua
install_release selene Kampfkarren/selene 0.33.0 selene-0.33.0-linux.zip 713a9c35758e51ca008a00f6fdc2bdfe36504a04212f06e63013fa5a6fe41168 selene
install_release ree Anime-Vanguards/roblox-engine-emulator v0.21.0 ree-0.21.0-linux-x86_64.zip 034617bf44eb4a6284c7f6cc3e85c427620cc55ba1056518cf7a1147ccf744de ree
install_release rojo rojo-rbx/rojo v7.6.1 rojo-7.6.1-linux-x86_64.zip a9542a713036897fdbd0173e7a105ea409658333133c949025fcb6f1a7ca909d rojo
install_release rur Anime-Vanguards/roblox-ui-renderer v0.21.0 rur-native-0.21.0-linux-x86_64.zip f66023be5c894c97cb04085bbdf154927f70fa02460dd978d2853720c9797b2f rur-native

if ! verify_file roblox-1.70.1.d.luau; then
    download 'https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/1.70.1/scripts/globalTypes.d.luau' "$scratch/roblox.d.luau"
    mv -f -- "$scratch/roblox.d.luau" "$cache/roblox-1.70.1.d.luau"
fi

(cd "$cache" && sha256sum --check --quiet ../tools/native-linux.sha256)
