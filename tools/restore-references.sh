#!/usr/bin/env bash
# Selected pins from bd8d8c7 tools/dev/references.json. Never run checkout hooks or install packages.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
root="$PWD/.dev-tools/references"
mkdir -p "$root"

checkout() {
    local repo="$1" pin="$2" dest="$root/${1##*/}" tmp
    if [[ ! -e "$dest" ]]; then
        tmp="$(mktemp -d "$root/.fetch.XXXXXXXX")"
        git init -q "$tmp"
        git -C "$tmp" remote add origin "https://github.com/$repo.git"
        git -C "$tmp" fetch -q --depth=1 origin "$pin"
        git -C "$tmp" -c core.hooksPath=/dev/null checkout -q --detach "$pin"
        mv -T -- "$tmp" "$dest"
    fi
    if [[ $(git -C "$dest" rev-parse HEAD) != "$pin" || -n $(git -C "$dest" status --porcelain) ]]; then
        echo "Preserved unexpected revision or local changes at $dest. Move it aside and retry." >&2
        exit 1
    fi
    echo "$repo at $pin"
}

checkout Footagesus/WindUI d2c9bac5f96f997418d680d19cb759892542e492
checkout Moddingflow/better-design c373ad7fa122b8c0d63b1be756443cc93a56e71d
checkout ElVaddy-lab/frontend-codex-skills 873a3778538427ae5ea39acd5d8c3303528559d2
checkout pbakaus/impeccable 0e75bc064dfb95799c5f21d96482c68d1f5fe0f2

# Offer one general design skill to repository-aware Codex clients. Leave overlapping
# alternatives available for explicit reading without enabling them all together.
test -s "$root/WindUI/dist/main.lua"
test -s "$root/better-design/skills/better-design/SKILL.md"
test -s "$root/impeccable/.agents/skills/impeccable/SKILL.md"
node --input-type=module <<'JS'
import { readFileSync } from 'node:fs';
const root = '.dev-tools/references/frontend-codex-skills';
const {skills} = JSON.parse(readFileSync(root + '/skills.json'));
if (new Set(skills.map(s => s.name)).size !== 10) throw Error('Unexpected frontend skill manifest');
for (const {name} of skills) {
    const file = root + '/skills/' + name + '/SKILL.md';
    if (!readFileSync(file, 'utf8').split(/\r?\n/).includes('name: ' + name)) throw Error(file);
}
JS
mkdir -p .agents/skills
link=.agents/skills/impeccable
target=../../.dev-tools/references/impeccable/.agents/skills/impeccable
if [[ ! -e "$link" && ! -L "$link" ]]; then ln -s "$target" "$link"; fi
if [[ $(readlink "$link" || true) != "$target" ]]; then
    echo "Preserved existing $link. Check it before use." >&2
fi
