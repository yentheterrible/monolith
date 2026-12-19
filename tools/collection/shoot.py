"""Render collection stills from the repository root after sourcing cloud-env.sh."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys

from catalog import controls, items, mobile_sizes

base = Path(".dev-tools/prism")
worker = base / "object/r-object"
if worker.exists():
    os.environ["RUR_VIEWPORT_WORKER"] = str(worker.resolve())
story = "examples/film/Collection.story.luau"
rur = ".dev-tools/rur/rur-native"


def capture(key, scale):
    mobile = key.startswith("m")
    film = key.startswith("f")
    i = int(key[1:] if mobile or film else key)
    if not 1 <= i <= len(items):
        raise ValueError(f"Unknown view {key}")
    cfg = controls(i, mobile, film)
    if i == 40 and not os.getenv("RUR_VIEWPORT_WORKER"):
        raise RuntimeError("Run bash tools/collection/viewport.sh before the lighting study")
    folder = base / ("final" if scale > 1 else "draft") / key
    folder.mkdir(parents=True, exist_ok=True)
    size = f"{cfg['Width'] + 190}x{cfg['Height'] + 164}"
    if mobile:
        size = mobile_sizes[i]
    elif film:
        size = "1000x700"
    cmd = [
        rur, "render", "--offline", "--rojo", "showcase.project.json", "--story", story,
        "--dir", folder, "--scale", str(scale), "--viewport", size, "--controls", json.dumps(cfg),
    ]
    if mobile:
        cmd += ["--device", "touch", "--mode", "play", "--topbar-inset", "58", "--all-layers", "1"]
    report = folder / "report.json"
    with report.open("w") as out, (folder / "log").open("w") as err:
        result = sp.run(cmd, stdout=out, stderr=err)
    if result.returncode or json.loads(report.read_text())["renderErrors"]:
        print("FAIL", key, (folder / "log").read_text()[-620:], flush=True)
        return False
    print("OK", key, flush=True)
    return True


if __name__ == "__main__":
    keys = sys.argv[1:] or list(map(str, range(1, len(items)+1)))
    sys.exit(0 if all([capture(k, int(os.getenv("SCALE", "1"))) for k in keys]) else 1)
