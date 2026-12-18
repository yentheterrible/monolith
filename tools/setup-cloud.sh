#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
[[ $(uname -sm) == 'Linux x86_64' ]] || { echo 'Use x86-64 Linux.' >&2; exit 1; }
if (( $# > 1 )) || [[ ${1:-} != '' && $1 != --references ]]; then
    echo 'Usage: bash tools/setup-cloud.sh [--references]' >&2
    exit 2
fi

# Debian/Ubuntu setup images may run as root. Ordinary tasks never need sudo.
if (( EUID == 0 )) && command -v apt-get >/dev/null; then
    missing=()
    for package in ca-certificates curl unzip git libudev1 libvulkan1 mesa-vulkan-drivers imagemagick; do
        if [[ $(dpkg-query -W -f='${db:Status-Status}' "$package" 2>/dev/null) != installed ]]; then
            missing+=("$package")
        fi
    done
    if (( ${#missing[@]} )); then
        apt-get update
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-remove "${missing[@]}"
    fi
fi
for cmd in node curl tar unzip sha256sum git; do
    command -v "$cmd" >/dev/null || { echo "Missing $cmd. See docs/cloud-development.md." >&2; exit 1; }
done
node -e 'if (+process.versions.node.split(".")[0] < 24) throw Error("Use Node 24 or newer")'
command -v magick >/dev/null || command -v compare >/dev/null || { echo 'Install ImageMagick.' >&2; exit 1; }

cache="$PWD/.dev-tools"
mkdir -p "$cache"
scratch=$(mktemp -d "$cache/bootstrap.XXXXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
fetch() {
    curl -fsSL --retry 3 "$1" -o "$scratch/$2"
    printf '%s  %s\n' "$3" "$scratch/$2" | sha256sum -c -
}

# Honor a system PowerShell. Otherwise use the upstream linux-x64 release digest.
if ! command -v pwsh >/dev/null || [[ $(command -v pwsh) == "$cache/pwsh/pwsh" ]]; then
    if [[ ! -x "$cache/pwsh/pwsh" ]] || ! (cd "$cache" && sha256sum --status -c <<< '474a7114fdefc87d51418e8893a98b20387b0e84d10333cff33604c6c658a5fa  pwsh/pwsh'); then
        fetch https://github.com/PowerShell/PowerShell/releases/download/v7.7.1/powershell-7.7.1-linux-x64.tar.gz pwsh.tar.gz a65a8c81e51dbc4d4f492c737b0a0c635444107748bfb470b04819932dde79eb
        mkdir -p "$cache/pwsh"
        tar -xzf "$scratch/pwsh.tar.gz" -C "$cache/pwsh"
        chmod +x "$cache/pwsh/pwsh"
    fi
fi

# Debian 13 non-root Cloud image. Digest from Debian's signed trixie amd64 index.
if [[ -z ${VK_DRIVER_FILES:-} && -z ${VK_ICD_FILENAMES:-} ]] && ! compgen -G '/usr/share/vulkan/icd.d/*.json' >/dev/null; then
    if [[ ! -f /etc/os-release ]] || ! (source /etc/os-release && [[ $ID == debian && $VERSION_ID == 13 ]]); then
        echo 'Install mesa-vulkan-drivers and libvulkan1, or configure VK_DRIVER_FILES.' >&2
        exit 1
    fi
    if [[ ! -d "$cache/mesa" ]] || ! (cd "$cache" && sha256sum --status -c <<'HASHES'
0004262f4dc95585492d55925face67a79a7c869ad8760b42ae01bd0bdb807a2  mesa/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so
9a6a0d616f3f2efc2d227f89653047e5330ff634b0519ffbf1b2c60dc1c0e0e7  mesa/usr/share/vulkan/icd.d/lvp_icd.json
HASHES
    ); then
        fetch https://deb.debian.org/debian/pool/main/m/mesa/mesa-vulkan-drivers_25.0.7-2+deb13u1_amd64.deb mesa.deb caf2f7d296b7522efe74e40a74bce762a3ce84c33b53b5e54e1248ac2e0a13a5
        dpkg-deb -x "$scratch/mesa.deb" "$cache/mesa"
    fi
    ldd "$cache/mesa/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so" | awk '/not found/{print; missing=1} END{exit missing}'
fi

for library in libudev.so.1 libvulkan.so.1; do
    if ! ldconfig -p | grep -F "$library " >/dev/null; then
        echo "Missing $library. Install libudev1 and libvulkan1." >&2
        exit 1
    fi
done
source tools/cloud-env.sh
node --version
pwsh -NoProfile -Command 'if ($PSVersionTable.PSVersion.Major -lt 7) { throw "PowerShell 7 required" }; $PSVersionTable.PSVersion.ToString()'
bash tools/install-native-tools-linux.sh
for tool in luau-lsp/luau-lsp stylua/stylua selene/selene ree/ree rojo/rojo rur/rur-native; do
    "$cache/$tool" --version
done
"$cache/luau/luau-compile" --null src/init.luau
pwsh -NoProfile -File tools/install-render-assets.ps1
if [[ ! -s "$RUR_ROBLOX_CONTENT/fonts/BuilderSans-Regular.otf" ||
      ! -s "$RUR_ROBLOX_CONTENT/textures/ui/Scroll/scroll-middle.png" ||
      ! -s "$RUR_ROBLOX_CONTENT/../ExtraContent/LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/Font/BuilderIcons-Regular.ttf" ]]; then
    echo 'Missing pinned Studio assets. Check tools/install-render-assets.ps1.' >&2
    exit 1
fi
if [[ ! -s "$XDG_CACHE_HOME/selene/roblox.yml" ]]; then
    "$cache/selene/selene" update-roblox-std || bash tools/selene-fallback.sh
fi
"$cache/selene/selene" src/init.luau
if [[ ${1:-} == --references ]]; then bash tools/restore-references.sh; fi
echo 'Ready. In each new Bash shell run source tools/cloud-env.sh'
