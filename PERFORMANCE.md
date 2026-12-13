# Switchboard 0.4.0 vs Omarchy 4.6.1

In this isolated comparison, Switchboard took 1–2 ms longer to set up synchronously and used about 3 MiB more process memory before first open. Both menus reached QML reveal readiness in roughly the same time. Treat small differences as noise, not a speed ranking.

## Reproduce

On Omarchy with Python 3, Quickshell and Sway installed, run from the checkout:

```sh
bash tests/compatibility.sh
for run in 1 2 3; do python tests/benchmark.py || break; done
```

Each run creates a temporary home, private Wayland socket and headless Sway compositor. It starts a separate Quickshell process for each dock, stock first. No plugins are enabled. The fixture disables dock blur commands, uses the system desktop entries and Omarchy's app ranking, and stubs icon/version refresh. The stock grid is reused; Switchboard's menu is constructed and destroyed each cycle. Timing starts with a compiled component, not at shell startup.

The fixture models one focused monitor at 1x, with focus arriving one event turn after screen geometry. This deliberately exercises the readiness race; the stock warning count is **not** an estimate of its frequency in everyday use. Wayland surface mapping and QML rendering run on headless Sway at 1920×1080 with software rendering. No real Hyprland monitor IPC, user applications, windows, search history or network traffic are needed.

## Results

Three paired runs with 31 visible apps each. Each run used five warm-up cycles and 50 timed open/search/close cycles. Times are **median / p95 in milliseconds** within each run. Process RSS is in MiB. The 25-cycle sample is taken immediately after initiating close, before deferred destruction; the final sample follows three idle seconds.

| Dock | Open call | Reveal ready | Five searches | RSS before / 25 / 55 | Scale loops |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stock 1 | 4 / 5 | 12 / 17 | 10 / 11 | 72.64 / 102.10 / 86.38 | 55 |
| Switchboard 1 | 5 / 6 | 11 / 13 | 9 / 10 | 75.62 / 109.68 / 85.81 | 0 |
| Stock 2 | 4 / 5 | 12 / 14 | 9 / 11 | 72.67 / 109.93 / 86.21 | 55 |
| Switchboard 2 | 5 / 6 | 10 / 12 | 9 / 11 | 75.59 / 111.47 / 87.73 | 0 |
| Stock 3 | 4 / 5 | 12 / 20 | 10 / 11 | 72.62 / 109.98 / 86.34 | 55 |
| Switchboard 3 | 6 / 7 | 12 / 19 | 9 / 10 | 75.90 / 110.17 / 86.29 | 0 |

- **Reveal ready** includes the open call, ending when `contentRevealed` is set. It does not measure when pixels reach a physical screen.
- **Five searches** is the combined synchronous cost of `t`, `te`, `ter`, `term`, `terminal`, not five rendered frames. The clock has millisecond resolution.
- **Idle CPU** was below `/proc` tick resolution in all six three-second samples. This does not establish zero CPU usage. RSS includes Qt, Quickshell and shared libraries, not just plugin allocations.
- **Limits:** short runs do not rule out long-term memory growth. Test fractional scaling, multiple monitors, large libraries and real GPU presentation separately. Do not extrapolate these numbers to another machine.
