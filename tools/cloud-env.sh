# Source from Bash in the repository root. Setup shells do not own future shells.
monolith_env() {
    local root="$PWD/.dev-tools" mesa="$PWD/.dev-tools/mesa/usr"
    [[ -f tools/check-native.ps1 ]] || { echo 'Run from the Monolith repository root.' >&2; return 1; }
    export XDG_CACHE_HOME="$root/cache" XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data"
    export XDG_RUNTIME_DIR="$root/runtime"
    mkdir -p -m 700 "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR" || return 1
    export RUR_ROBLOX_CONTENT="$root/studio/version-1c723b482cbb4ba4/content"
    if ! command -v pwsh >/dev/null && [[ -x "$root/pwsh/pwsh" ]]; then
        export PATH="$root/pwsh:$PATH"
    fi
    if [[ -f "$mesa/share/vulkan/icd.d/lvp_icd.json" && -z ${VK_DRIVER_FILES:-} && -z ${VK_ICD_FILENAMES:-} ]]; then
        export VK_DRIVER_FILES="$mesa/share/vulkan/icd.d/lvp_icd.json"
        export LD_LIBRARY_PATH="$mesa/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    fi
}
monolith_env
