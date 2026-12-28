"""Exercise Board.qml without loading a dock, a layer surface or the live plugin."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


repo = Path(__file__).resolve().parents[1]
shell = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy")) / "shell"
with tempfile.TemporaryDirectory() as directory:
    work = Path(directory)
    for name in ("Commons", "Ui"):
        shutil.copytree(shell / name, work / name)
    shutil.copytree(repo / "i18n", work / "plugin/i18n")
    version = json.loads((repo / "manifest.json").read_text())["version"]
    if f'property string runningVersion: "{version}"' not in (repo / "Dock.qml").read_text():
        raise SystemExit("Dock version must match manifest.json")
    shutil.copy(repo / "manifest.json", work / "plugin")
    for pattern in ("*.js", "*.qml"):
        for source in repo.glob(pattern):
            shutil.copy(source, work / "plugin")
    shutil.copy(repo / "tests/Smoke.qml", work / "shell.qml")
    env = dict(os.environ, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software", TEST_VERSION=version,
               XDG_CONFIG_HOME=directory, XDG_CACHE_HOME=directory, TEST_PINS=str(work / "pins.json"))
    env.pop("WAYLAND_DISPLAY", None)
    result = subprocess.run(["qs", "--no-color", "-p", directory], env=env, timeout=10,
                            text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if result.returncode or "Switchboard smoke passed" not in result.stdout or "WARN qml" in result.stdout or "WARN scene" in result.stdout:
        raise SystemExit(result.stdout)
    if json.loads((work / "pins.json").read_text()) != ["Files"]:
        raise SystemExit("The last pin edit was not saved")
    if json.loads((work / "settings.json").read_text())["currency"] != "EUR":
        raise SystemExit("Currency preference did not persist")
    print("Switchboard smoke passed")
