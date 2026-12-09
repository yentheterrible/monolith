# Monolith development on Linux

Use the `khloe` branch as the development baseline. From the repository root, run:

```bash
git switch khloe
bash tools/dev/setup.sh
```

Setup requires Linux x86_64, Bash, Node.js 24, Python 3.12+, curl, unzip, and standard Linux utilities including sha256sum. The first Selene definitions build also needs a C compiler and linker. PNG pixel comparisons use ImageMagick's `compare`.

Setup uses the [tool manifest](dependencies.tsv) and [24 pinned reference snapshots](references.json). It downloads missing tools, restores missing snapshots, and indexes 19 local skill definitions, including all ten Frontend Codex Skills. It uses upstream checksums for emulator and renderer releases. Selene definitions are generated with pinned Rust and Selene source from a checksummed Roblox API dump. The setup script reuses existing files and stops if a reference directory already exists with a different pin.

Tools, references, skills, and output live under the ignored `.dev-tools/` directory by default. To reuse a previously provisioned cloud workspace, export `MONOLITH_DEV_HOME=/workspace/monolith-infra` before running setup and checks. On an empty clone, the default skill index is `.dev-tools/workspace/skills/`. Read the applicable `SKILL.md` files from that index before using them. The source snapshots are for research, plus the WindUI benchmark fixture. Product Design, Impeccable, and Build Web Apps cloud plugin availability depends on the session.

## Checks

Run these individually as needed from the repository root:

```bash
node tools/bundle.mjs --check
bash tools/dev/verify-library.sh
python3 tools/dev/verify-native.py
python3 tools/dev/verify-native.py --png --jobs 3
python3 tools/dev/verify-native.py --png --case SliderInteraction --baseline /path/to/prior/native-run
python3 tools/dev/benchmark.py --samples 8
```

The library runner checks the bundle, formatting, lint, compilation, Roblox-aware types, and emulator fixtures. The native runner reads the repository's capture matrix, checks rendered scenes and replay results, and can compare PNG pixels to a prior run. PNG and benchmark outputs are written under `${MONOLITH_DEV_HOME:-.dev-tools/workspace}/output/`. The benchmark records emulator wall time, peak process RSS, and GUI node counts. Roblox Studio and device checks are separate workflows.

Start the browser showcase with `node tools/serve-preview.mjs 4173` from this checkout. For the separate Monolith Docs repository, run `python3 -m http.server 4174 --bind 127.0.0.1 --directory public` there and open `/docs/`.
