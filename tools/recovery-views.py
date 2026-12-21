"""Run python3 tools/recovery-views.py before or after from the repository root."""
import json
import subprocess
import sys
from pathlib import Path

renderer = "tools/roblox-ui-renderer/rur-native.exe" if sys.platform == "win32" else ".dev-tools/rur/rur-native"
if sys.argv[1:] not in (["before"], ["after"]):
    raise SystemExit("Choose before or after")
root = Path(".dev-tools/recovery") / sys.argv[1]


def shot(name, story, size, touch=False, film=False, **controls):
    dest = root / name
    dest.mkdir(parents=True, exist_ok=True)
    project = "examples/film.project.json" if film else "showcase.project.json"
    args = [renderer, "render", "--offline", "--rojo", project, "--story",
            f"examples/{story}.story.luau", "--viewport", size, "--scale", "2",
            "--dir", str(dest), "--time", "1.55", "--controls", json.dumps(controls)]
    if touch:
        args.extend(["--mode", "play", "--device", "touch", "--all-layers", "1", "--topbar-inset", "58"])
    if name.startswith("End-"):
        args.extend(["--actions", "tests/long-dialog-scroll.actions.json"])
    report = json.loads(subprocess.check_output(args))
    if report.get("renderErrors") or not (dest / "render.png").is_file():
        raise RuntimeError(name)


for app, size in [("Spectre", "868x538"), ("Ascend", "948x608"),
                  ("Velocity", "808x468"), ("Universal", "728x528")]:
    for state in ["Main", "Second", "Detail"]:
        shot(f"{app}-{state}", "film/" + app, size, film=True, **({state: True} if state != "Main" else {}))
shot("SignalDesk", "SignalDesk", "1000x640")
for page in "Controls Data Layout Media Feedback Inputs Selection".split():
    shot(page, "Applications", "1120x760", Application="Components", Page=page)
for pack in "Lucide Solar Gravity Craft Aliases".split():
    shot(pack, "IconProviders", "1040x720", Pack=pack)
for size in "320x568 390x844 430x932 480x720 568x320 600x340 640x360 667x375 740x360 812x375 844x390 852x393 932x430 1024x768 1180x820 1366x966".split():
    for name, story in [("Start", "LongDialog"), ("End", "LongDialog"),
                        ("Menu", "DropdownOpen"), ("Palette", "CommandPalette")]:
        shot(name + "-" + size, story, size, touch=True)
