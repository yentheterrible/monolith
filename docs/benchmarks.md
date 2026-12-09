# Offline comparison with WindUI

The comparison used the Monolith development bundle and WindUI 1.6.66 from `d2c9bac5f96f997418d680d19cb759892542e492` on the same Windows machine. Both libraries ran in Roblox Engine Emulator 0.21.0, offline, at 60 virtual frames per second. Each library and workload ran eight times in fresh processes with alternating library order. The mixed-control fixture cycles through buttons, toggles, and sliders. The dropdown fixture constructs and opens one 1,000-option menu.

| Workload | Monolith instances | WindUI instances | Monolith wall time, median / p95 | WindUI wall time, median / p95 |
| --- | ---: | ---: | ---: | ---: |
| Empty window | 88 | 91 | — | — |
| 25 mixed controls | 455 | 944 | 70 / 75 ms | 119 / 158 ms |
| 100 mixed controls | 1,830 | 3,794 | 89 / 105 ms | 422 / 485 ms |
| 300 mixed controls | 5,500 | 11,400 | 147 / 165 ms | 3,114 / 3,591 ms |
| 1,000-option dropdown, constructed and open | 79 | 10,048 | 80 / 133 ms | 10,696 / 12,794 ms |

Counts are changes in `PlayerGui:GetDescendants()` relative to the relevant fixture stage. Window counts include the framework roots. Control counts remove the window and tab setup. Dropdown counts include the trigger and menu. WindUI allocates its options at construction and adds zero descendants on opening. Monolith puts 58 descendants into the popup when it opens. Both returned to their starting instance count after destruction and one second of emulator time. That check measures GUI descendants, so it cannot establish memory or connection retention.

Wall time covers the whole emulator process, including startup, file mounting, library execution, virtual frames, and teardown. The pinned emulator's in-script clock did not resolve the sub-frame phases, so initialization, open latency, and individual control timings are unavailable. With eight samples, the nearest-rank p95 is the largest sample. These results describe the offline fixture. Live client FPS, memory, idle CPU, repeated warm cycles, multiple-window parity, large searchable collections, theme latency, and real mobile interaction still require measurement.

```powershell
pwsh -File tools/compare-native.ps1 -WindUI path/to/windui/dist/main.lua -Samples 8
```

The script writes individual engine reports, `samples.json`, and `summary.csv` to `.dev-tools/comparison/`.
