# Offline measurements

The Windows emulator ran the same comparison harness against 8ae1ee2 and 19c6930 in alternating blocks (old, new, new, old). Each cell reports median / nearest-rank p95 milliseconds across 16 fresh processes. This includes startup, mounting, execution and teardown. With 16 samples the p95 is the maximum.

| Workload | Previous | Current | GUI descendants, previous → current |
| --- | ---: | ---: | ---: |
| Empty window and 1,000-option menu | 64.40 / 118.78 | 89.12 / 107.80 | 84 → 84 window, 79 → 53 menu including trigger |
| 25 mixed controls | 70.69 / 104.06 | 85.80 / 137.27 | 455 → 455 |
| 100 mixed controls | 96.37 / 131.59 | 98.16 / 134.81 | 1,830 → 1,830 |
| 300 mixed controls | 186.77 / 232.50 | 175.05 / 190.23 | 5,500 → 5,500 |

Eight Hub navigation tiles fell from 107 to 32 GUI descendants. The editable-image path trades initial work for fewer descendants. Forcing catalog fallback in a separate diagnostic build gave 123 tile descendants and a 74.76 ms median for the window and menu (eight runs). The small workloads warrant client profiling. These process timings cannot isolate icon creation, predict frame rate or measure GPU memory.

The source and bundle lifecycle runs both returned to zero remaining GUI descendants after ten 20-control windows, five 300-control windows and five batches of four 75-control windows. Peak counts were 445, 5,205 and 5,520. This check does not measure retained Lua objects.

## Historical offline comparison with WindUI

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
