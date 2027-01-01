"""One-command release from a clean, pushed main on the Windows signing PC."""
import argparse
import base64
import json
import os
import re
from pathlib import Path
import subprocess
import tempfile

from package_beta import package
from publish_beta import ROOT, git, publish, require


def run(*args, timeout=1200):
    subprocess.run(args, check=True, timeout=timeout)


def ship(engine, notes):
    os.chdir(ROOT)
    require(git("branch", "--show-current") == "main" and not git("status", "--porcelain"),
            "Start on a clean main branch")
    git("fetch", "origin", "main", "d10-landing")
    require(git("rev-parse", "HEAD") == git("rev-parse", "origin/main"), "Sync main first")
    old = Path("landing/channel.json").read_bytes().strip()
    require(old == git("show", "origin/d10-landing:channel.json").encode(), "Sync release channel")
    number = json.loads(base64.b64decode(json.loads(old)[0]))["sequence"]
    new = number + 1
    (ROOT / "build").mkdir(exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix=f"d{new}-", dir=ROOT / "build"))
    print(folder, flush=True)
    changes = []

    def change(name, before, after):
        path = Path(name)
        text = path.read_text(encoding="utf8")
        require(before in text, f"Version missing from {name}")
        path.write_text(text.replace(before, after), encoding="utf8")
        changes.append(name)

    change("scripts/main_menu.gd", f"BẢN THỬ · D{number} ", f"BẢN THỬ · D{new} ")
    change("export_presets.cfg", f'Closed Beta {number}"', f'Closed Beta {new}"')
    run(engine, "--headless", "--path", ".", "--export-release", "Windows Closed Beta",
        str(folder / "PhoNhaMinh.exe"))
    for test, prefix in [("controller", "block"), ("audio_mix", "sound"), ("pad_fishing", "story"),
                         ("festival_party", "story"), ("release_end2end", "story")]:
        profile = tempfile.mkdtemp(prefix=prefix + "-test-")
        env = dict(os.environ, APPDATA=profile)
        env[f"MYHOMETOWN_{prefix.upper()}_TEST_ROOT"] = profile
        mode = "--max-fps" if prefix == "sound" else "--fixed-fps"
        log = Path(profile) / "test.log"
        with log.open("wb") as output:
            subprocess.run([engine, "--headless", mode, "60", "--path", ".", "--script",
                            f"tests/{test}_smoke.gd"], env=env, stdout=output,
                           stderr=subprocess.STDOUT, check=True, timeout=1200)
        text = log.read_text(encoding="utf8", errors="replace").lower()
        require("failures: 0" in text and "error:" not in text, f"Check {log}")
    run("python", "-B", "tests/windows_d7.py", str(folder / "PhoNhaMinh.exe"), "--beta")
    package(folder)
    change("landing/index.html", f"D{number}", f"D{new}")
    change("landing/index.html", f"d{number}-beta", f"d{new}-beta")
    size = next(folder.glob("*.zip")).stat().st_size
    page = Path("landing/index.html")
    label = f"Game {size / 1e6:.1f} MB".replace(".", ",")
    page.write_text(re.sub(r'Game [0-9,]+ MB', label, page.read_text(encoding="utf8")), encoding="utf8")
    Path("landing/channel.json").write_bytes((folder / "channel.json").read_bytes())
    git("add", "--", *changes, "landing/channel.json")
    git("commit", "-m", f"Release D{new} beta")
    git("push", "origin", "HEAD:main")
    publish(folder, notes)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True)
    parser.add_argument("--notes", required=True)
    options = parser.parse_args()
    ship(options.godot, options.notes)
