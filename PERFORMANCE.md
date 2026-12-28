# Switchboard 0.9.0 vs Omarchy 4.6.3

In this isolated comparison, Switchboard was ready in about 7 ms against 10–11 ms for the stock menu, and used about 4 MiB more process memory before first open. Treat small differences as noise, not a speed ranking.

## Reproduce

On Omarchy with Python 3, Quickshell and Sway installed, run from the checkout:

```sh
bash tests/compatibility.sh
for run in 1 2 3; do python tests/benchmark.py || break; done
```

Each run creates a temporary home, private Wayland socket and headless Sway compositor. It starts a separate Quickshell process for each dock, stock first. No plugins are enabled. The fixture disables dock blur commands, uses the system desktop entries and Omarchy's app ranking, and stubs icon/version refresh. The stock grid is reused; Switchboard's menu is constructed and destroyed each cycle. Timing starts with a compiled component, not at shell startup.

The fixture models one focused monitor at 1x, with focus arriving one event turn after screen geometry. This deliberately exercises the readiness race; the stock warning count is **not** an estimate of its frequency in everyday use. Wayland surface mapping and QML rendering run on headless Sway at 1920×1080 with software rendering. No real Hyprland monitor IPC, user applications, windows, search history or network traffic are needed.

## Results

Three paired runs with 37 visible apps each. Each run used five warm-up cycles and 50 timed open/search/close cycles. Times are **median / p95 in milliseconds** within each run. Process RSS is in MiB. The 25-cycle sample is taken immediately after initiating close, before deferred destruction; the final sample follows three idle seconds.

| Dock | Open call | Reveal ready | Five searches | RSS before / 25 / 55 | Scale loops |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stock 1 | 4 / 5 | 11 / 14 | 8 / 9 | 72.89 / 111.27 / 87.62 | 55 |
| Switchboard 1 | 3 / 4 | 7 / 9 | 8 / 9 | 76.47 / 112.30 / 88.76 | 0 |
| Stock 2 | 4 / 4 | 11 / 14 | 8 / 9 | 72.75 / 111.45 / 87.27 | 55 |
| Switchboard 2 | 3 / 4 | 7 / 8 | 7 / 9 | 76.49 / 112.41 / 88.65 | 0 |
| Stock 3 | 4 / 5 | 10 / 14 | 8 / 9 | 72.78 / 111.12 / 87.62 | 55 |
| Switchboard 3 | 3 / 4 | 7 / 8 | 8 / 9 | 76.58 / 112.24 / 88.68 | 0 |

- **Reveal ready** includes the open call, ending when `contentRevealed` is set. It does not measure when pixels reach a physical screen, nor the 140 ms fade and 220 ms rise that follow. Typing works from the first frame.
- **Five searches** is the combined synchronous cost of `t`, `te`, `ter`, `term`, `terminal`, not five rendered frames. The clock has millisecond resolution.
- **Idle CPU** was below `/proc` tick resolution in all six three-second samples. This does not establish zero CPU usage. RSS includes Qt, Quickshell and shared libraries, not just plugin allocations.
- **Limits:** short runs do not rule out long-term memory growth. Test fractional scaling, multiple monitors, large libraries and real GPU presentation separately. Do not extrapolate these numbers to another machine.
