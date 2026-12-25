"""Launch the real gameplay preview with a disposable Godot user directory."""
import argparse
import os
from pathlib import Path
import subprocess
import sys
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
    mode.add_argument("--regions", action="store_true", help="Capture one lap of nine regions, interiors and Maximum")
    args = parser.parse_args()
    project = Path(__file__).resolve().parents[1]
    cmd = [args.godot, "--path", str(project), "--scene", "res://tests/festival_visual_preview.tscn"]
    if args.regions:
        cmd += ["--resolution", "640x360", "--fixed-fps", "60", "--", "regions"]
    elif args.stress:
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
        marker = None
        if args.f5:
            marker = "F5 party smoke failures: 0"
        elif args.regions or args.stress:
            marker = "STRESS "
        elif (args.capture or args.check) and not args.f4:
            marker = "Festival preview OK."
        if marker and not args.check:
            cmd[1:1] = ["--windowed", "--disable-vsync"]
        result = subprocess.run(cmd, env=env, check=False,
                                stdout=subprocess.PIPE if marker else None,
                                stderr=subprocess.STDOUT if marker else None,
                                timeout=360 if args.f5 else (120 if args.check or args.capture or args.regions or args.benchmark else None))
        if marker:
            output = result.stdout.decode("utf-8", errors="replace")
            sys.stdout.buffer.write(result.stdout)
            sys.stdout.flush()
            if marker not in output or "SCRIPT ERROR:" in output:
                print("Incomplete festival run, expected", marker)
                return result.returncode or 1
        return result.returncode


if __name__ == "__main__":
    raise SystemExit(main())
