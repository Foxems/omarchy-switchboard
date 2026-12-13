"""Compare stock and Switchboard in a private, headless Wayland session."""
import json
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import tempfile
import time


repo = Path(__file__).resolve().parents[1]
shell = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "shell"


def instrument(path, old, new, count=1):
    text = path.read_text()
    if text.count(old) != count:
        raise RuntimeError(f"Review instrumentation for {path.name}: {old}")
    path.write_text(text.replace(old, new))


def snapshot(pid):
    proc = Path("/proc") / str(pid)
    ticks = (proc / "stat").read_text().split()[13:15]
    rss = (proc / "status").read_text().split("VmRSS:")[1].split()[0]
    return time.monotonic(), sum(map(int, ticks)) / os.sysconf("SC_CLK_TCK"), int(rss) / 1024


def run(work, env, name):
    base = work / name
    plugin = base / "plugin"
    shutil.copytree(shell / "Commons", base / "Commons")
    shutil.copytree(shell / "Ui", base / "Ui")
    shutil.copy(shell / "services/AppSearch.js", base)
    shutil.copy(repo / "tests/Benchmark.qml", base / "shell.qml")
    source = shell / "plugins/dock" if name == "stock" else repo
    plugin.mkdir()
    for pattern in ("*.js", "*.qml"):
        for item in source.glob(pattern):
            shutil.copy(item, plugin)
    if name != "stock":
        shutil.copytree(repo / "i18n", plugin / "i18n")
    # Never change dock configuration, blur or the real compositor.
    instrument(plugin / "Dock.qml", 'Util.execDetached("omarchy-dock sync-glass")', "void 0", 2)
    if name == "stock":
        instrument(plugin / "Dock.qml", "  AppGrid {", "  property alias benchGrid: appGrid\n  AppGrid {")
        instrument(plugin / "AppGrid.qml", "  OverlayWindow {", "  property alias benchOverlay: panel\n  OverlayWindow {")
    else:
        instrument(plugin / "Menu.qml", "  id: root", "  id: root\n  property alias benchOverlay: overlay\n  property alias benchBoard: board")
    # Sway supplies the layer surface, not Hyprland IPC. Model a single focused
    # monitor with matching scale; keep the real readiness and mapping logic.
    for path in [base / "Ui/OverlayWindow.qml", plugin / "LauncherWindow.qml"]:
        if not path.exists():
            continue
        instrument(path, "var monitors = Hyprland.monitors.values", "var monitors = [window.testMonitor]")
        instrument(path, "Hyprland.focusedMonitor", "window.testFocus")
        instrument(path, "  id: window", """  id: window
  property var testFocus: null
  Connections {
    target: window
    function onGeometryReadyChanged() {
      if (window.geometryReady) Qt.callLater(() => window.testFocus = window.testMonitor)
      else window.testFocus = null
    }
  }
  property QtObject testMonitor: QtObject {
    property string name: window.screen?.name || ""
    property real scale: 1
    property var lastIpcObject: ({})
  }""")
    with subprocess.Popen(["qs", "--no-color", "-p", str(base)], env=dict(env, BENCH_CASE=name),
                          stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) as child:
        result = None
        loops = 0
        for line in child.stdout:
            if "Binding loop" in line and "scaleReady" in line:
                loops += 1
            elif "qml: START" in line:
                before = snapshot(child.pid)
            elif "qml: MIDPOINT" in line:
                midpoint = snapshot(child.pid)
            elif "qml: RESULT " in line:
                result = json.loads(line.split("RESULT ")[1])
            elif "qml: IDLE" in line:
                idle = snapshot(child.pid)
                time.sleep(3)
                after = snapshot(child.pid)
            elif "ERROR" in line or "WARN qml" in line or "WARN scene" in line:
                print(line.rstrip())
        if child.wait() or not result:
            raise RuntimeError(f"{name} failed")
    print(name, "apps", result["apps"], "scale loops", loops)
    for metric in ["open", "reveal", "search"]:
        values = result[metric]
        print(metric, "median/p95 ms:", statistics.median(values), sorted(values)[47])
    print("RSS MiB before, at 25, after 55 cycles:", *(round(s[2], 2) for s in [before, midpoint, after]))
    print("closed CPU %:", round(100 * (after[1] - idle[1]) / (after[0] - idle[0]), 2))
    if name != "stock" and loops:
        raise RuntimeError("Switchboard scale readiness regression")


with tempfile.TemporaryDirectory(dir="/tmp") as directory:
    work = Path(directory)
    env = {k: os.environ[k] for k in ["PATH", "LANG", "USER", "OMARCHY_PATH"] if k in os.environ}
    env.update(HOME=directory, XDG_RUNTIME_DIR=directory, WLR_BACKENDS="headless", WLR_RENDERER="pixman",
               QT_QUICK_BACKEND="software", QT_QPA_PLATFORM="wayland", XDG_CACHE_HOME=directory)
    config = work / "config"
    config.write_text("output * mode 1920x1080\n")
    with subprocess.Popen(["sway", "-c", str(config)], env=env, stderr=subprocess.DEVNULL) as compositor:
        try:
            for _ in range(100):
                sockets = [p for p in work.glob("wayland-*") if p.is_socket()]
                if sockets:
                    break
                time.sleep(0.05)
            if not sockets:
                raise RuntimeError("Headless Sway did not start")
            env["WAYLAND_DISPLAY"] = sockets[0].name
            for case in ("stock", "switchboard"):
                run(work, env, case)
        finally:
            compositor.terminate()
