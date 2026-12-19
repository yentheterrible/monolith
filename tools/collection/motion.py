"""Sample the real Luau GUI at 60 Hz. No pointer artwork or frame interpolation."""
import hashlib,sys,subprocess as sp,json,shutil
from catalog import controls
from shoot import story, base, rur
shots={
'camera':(1,[[0,641,225],[.38,749,249,'click'],[.73,758,292,'down'],[1.4,803,292,'up'],[1.82,816,368,'down'],[2.55,770,368,'up']]),
'monitor':(5,[[0,413,243],[.45,621,200,'click'],[1.05,500,200,'click'],[1.67,372,200,'click'],[2.08,750,253,'down'],[2.68,683,253,'up']]),
'grade':(2,[[0,752,270],[.38,818,227,'click'],[.78,538,95,'down'],[1.43,635,133,'up'],[1.95,466,416,'click'],[2.52,688,519,'click']]),
'circuit':(9,[[0,681,305],[.39,535,255,'click'],[.96,535,255,'click'],[1.61,187,239,'click'],[2.35,183,336,'click']]),
'match':(14,[[0,635,228],[.36,816,229,'click'],[1.06,636,430,'click'],[1.66,835,318,'click'],[2.28,810,524,'click']]),
'trade':(19,[[0,725,465],[.44,808,531,'click'],[.95,808,531,'click'],[1.41,761,574,'click'],[2.34,614,391,'click']]),
'trails':(26,[[0,646,226],[.36,850,235,'click'],[.96,850,562,'click'],[1.62,774,562,'click'],[2.35,843,620,'click']]),
'profiles':(28,[[0,695,327],[.34,814,356,'click'],[.92,713,402,'click'],[1.63,820,402,'click'],[2.42,816,450,'click']]),
'presets':(33,[[0,636,220],[.32,831,229,'click'],[.85,788,342,'click'],[1.32,833,229,'click'],[1.78,785,379,'click'],[2.34,164,294,'click']]),
'commands':(38,[[0,680,208],[.38,844,223,'click'],[.91,'Down'],[1.52,'Return'],[2.18,540,428,'click'],[2.57,540,428,'click']]),
}


def record(key):
    i, path = shots[key]
    folder = base / key
    folder.mkdir(exist_ok=True, parents=True)
    (base.parent / "film").mkdir(exist_ok=True)
    sp.run(["node", "tools/film/replay.cjs", "collection", json.dumps(path)], check=True)
    cmd = [
        rur, "--headless", "--offline", "--rojo", "showcase.project.json", "--story", story,
        "--benchmark", "180", "--save-frames", "--dt", str(1/60), "--warmup", "0",
        "--scale", "2", "--viewport", "1000x700", "--actions", ".dev-tools/film/collection.json",
        "--controls", json.dumps(controls(i, film=True)), "--out", folder,
    ]
    print(key, flush=True)
    with (folder / "report").open("w") as out:
        sp.run(cmd, stdout=out, stderr=out, check=True)
    frames = folder / "frames"
    seen = set()
    for j in range(180):
        f = frames / f"{j:05}.png"
        seen.add(hashlib.sha256(f.read_bytes()).digest())
        scene = json.loads(f.with_suffix(".json").read_text())
        assert scene["status"] == "ok"
        assert not any(n["name"] == "Pointer" and n["visible"] for n in scene["nodes"])
    (folder / "distinct").write_text(str(len(seen)))
    sp.run([
        "ffmpeg", "-loglevel", "error", "-y", "-framerate", "60", "-i", frames / "%05d.png",
        "-frames:v", "180", "-an", "-c:v", "libx264", "-preset", "veryfast", "-crf", "12",
        "-pix_fmt", "yuv420p", "-movflags", "+faststart", folder / (key + ".mp4"),
    ], check=True)
    for j in (0, 45, 75, 110, 144, 179):
        shutil.copy(frames / f"{j:05}.json", folder / f"{j}.json")
    shutil.rmtree(frames)
    if (folder / ".frames").is_dir():
        shutil.rmtree(folder / ".frames")


if __name__ == "__main__":
    for key in sys.argv[1:] or shots:
        record(key)
