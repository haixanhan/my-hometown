"""Freeze matching story scripts beside a Windows PCK and test in a fresh profile."""
import argparse
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile

SCRIPTS = ("world_soak.gd", "main_story_smoke.gd", "audio_cleanup.gd")


def freeze(folder, pck_hash, source):
    folder.mkdir()
    checks = {"pck": pck_hash}
    for name in SCRIPTS:
        data = (source / name).read_bytes()
        (folder / name).write_bytes(data)
        checks[name] = sha256(data).hexdigest()
    (folder / "manifest.json").write_text(json.dumps(checks, indent=2), encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pck", type=Path)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--freeze", action="store_true", help="Archive matching tests at export time and exit")
    parser.add_argument("--five-cycles", action="store_true")
    args = parser.parse_args()
    pck = args.pck.resolve(strict=True)
    key = sha256(pck.read_bytes()).hexdigest()
    folder = pck.parent / ("soak-" + key[:12])
    if args.freeze:
        freeze(folder, key, Path(__file__).resolve().parent)
        return
    checks = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
    if checks["pck"] != key:
        parser.error("PCK differs from archived build")
    profile = Path(tempfile.mkdtemp(prefix="story-test-"))
    log = profile / "run.log"
    print(log, flush=True)
    for name in SCRIPTS:
        data = (folder / name).read_bytes()
        if checks[name] != sha256(data).hexdigest():
            parser.error("Changed archived test: " + name)
        code = data.decode("utf-8").replace("res://tests/", profile.as_posix() + "/")
        (profile / name).write_bytes(code.encode("utf-8"))
    command = [args.godot, "--resolution", "640x360", "--main-pack", str(pck),
               "--script", str(profile / "world_soak.gd")]
    if args.five_cycles:
        command.extend(["--", "--five-cycles"])
    env = dict(os.environ, APPDATA=str(profile), MYHOMETOWN_STORY_TEST_ROOT=str(profile))
    with log.open("wb") as out:
        result = subprocess.run(command, env=env, stdout=out, stderr=subprocess.STDOUT, timeout=1200)
    report = log.read_text(encoding="utf-8", errors="replace")
    cycles = re.findall(r"^cycle (\d+) failures 0\s*$", report, re.M)
    samples = re.findall(r"^sample (\d+) .*", report, re.M)
    complete = (len(cycles) == 5 if args.five_cycles else
                len(samples) >= 2 and int(samples[-1]) - int(samples[0]) >= 900_000_000)
    print(report[-450:])
    if (result.returncode or not complete or not cycles or "ERROR:" in report
            or "World soak failures: 0" not in report.splitlines()):
        raise SystemExit("Incomplete or failing run. Check " + str(log))


if __name__ == "__main__":
    main()
