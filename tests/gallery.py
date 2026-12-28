"""Render the README gallery offscreen from made-up apps. Never opens the live plugin.

GALLERY_OUT picks another folder. THEME=<name> picks an installed theme,
ROUNDING=<px> rounds the corners, and FILM=1 saves PNG frames of the transitions
instead of pages.
"""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile


repo = Path(__file__).resolve().parents[1]
system = Path(os.environ.get("OMARCHY_PATH", "/usr/share/omarchy"))
theme, film = os.environ.get("THEME"), os.environ.get("FILM")
if film and "GALLERY_OUT" not in os.environ:
    raise SystemExit("Set GALLERY_OUT for the frames")
out = Path(os.environ.get("GALLERY_OUT", repo / "assets"))
with tempfile.TemporaryDirectory() as directory:
    work = Path(directory)
    for name in ("Commons", "Ui"):
        shutil.copytree(system / "shell" / name, work / name)
    shutil.copytree(repo / "i18n", work / "plugin/i18n")
    shutil.copy(repo / "manifest.json", work / "plugin")
    for pattern in ("*.js", "*.qml"):
        for source in repo.glob(pattern):
            shutil.copy(source, work / "plugin")
    shutil.copy(repo / "tests/Gallery.qml", work / "shell.qml")
    if theme:
        current = work / ".local/state/omarchy/current/theme"
        mine = Path.home() / ".config/omarchy/themes" / theme
        shutil.copytree(mine if mine.exists() else system / "themes" / theme, current, ignore=shutil.ignore_patterns("backgrounds"))
    home = Path.home()
    env = dict(os.environ, HOME=directory, QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software", LANG="en_US.UTF-8",
               QT_SCALE_FACTOR=os.environ.get("QT_SCALE_FACTOR", "1.5"), XDG_CONFIG_HOME=directory, XDG_CACHE_HOME=directory,
               XDG_DATA_HOME=str(home / ".local/share"), SHOTS=directory,
               VERSION=json.loads((repo / "manifest.json").read_text())["version"])
    for name in ("WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE"):
        env.pop(name, None)
    result = subprocess.run(["qs", "--no-color", "-p", directory], env=env, timeout=40, text=True,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    if "Gallery ready" not in result.stdout or "WARN qml" in result.stdout or "WARN scene" in result.stdout:
        raise SystemExit(result.stdout)
    out.mkdir(parents=True, exist_ok=True)
    for shot in sorted(work.glob("*.png")):
        if film:
            shutil.copy(shot, out)
        # Pages the README does not show are only rendered for a look elsewhere.
        elif "GALLERY_OUT" in os.environ or (out / f"{shot.stem}.webp").exists():
            subprocess.run(["magick", shot, "-define", "webp:lossless=true", out / f"{shot.stem}.webp"], check=True)
    if film:
        print("\n".join(line.split("qml: ")[1] for line in result.stdout.splitlines() if "qml: frame" in line))
