"""Launch the real gameplay preview with a disposable Godot user directory."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--capture", action="store_true")
    mode.add_argument("--check", action="store_true")
    parser.add_argument("--f4", action="store_true")
    parser.add_argument("--f5", action="store_true")
    mode.add_argument("--benchmark", action="store_true")
    mode.add_argument("--stress", action="store_true")
    args = parser.parse_args()
    project = Path(__file__).resolve().parents[1]
    cmd = [args.godot, "--path", str(project), "--scene", "res://tests/festival_visual_preview.tscn"]
    if args.stress:
        cmd += ["--resolution", "1280x720", "--", "stress"]
    elif args.benchmark:
        cmd += ["--resolution", "640x360", "--", "benchmark"]
    elif args.f5:
        cmd = [args.godot, "--path", str(project), "--fixed-fps", "30", "--resolution", "640x360",
               "--script", "tests/festival_party_smoke.gd"]
        if args.check:
            cmd.append("--headless")
    elif args.check:
        cmd += ["--headless", "--fixed-fps", "60", "--", "check"]
    elif args.f4:
        movie = project / "docs/screenshots/mid_autumn/f4.avi"
        cmd += ["--resolution", "640x360", "--fixed-fps", "24", "--write-movie", str(movie), "--", "f4"]
    elif args.capture:
        cmd += ["--resolution", "640x360", "--fixed-fps", "60", "--", "capture"]
    with tempfile.TemporaryDirectory(prefix="story-test-" if args.f5 else "festival-test-") as profile:
        env = dict(os.environ, APPDATA=profile, XDG_DATA_HOME=profile,
                   MYHOMETOWN_FESTIVAL_TEST_ROOT=profile, MYHOMETOWN_STORY_TEST_ROOT=profile)
        return subprocess.run(cmd, env=env, check=False,
                              timeout=360 if args.f5 else (120 if args.check or args.capture or args.benchmark else None)).returncode


if __name__ == "__main__":
    raise SystemExit(main())
