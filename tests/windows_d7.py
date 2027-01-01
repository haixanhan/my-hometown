"""Exercise only the supplied Windows build, with an empty APPDATA."""
import argparse
import ctypes as c
from ctypes import wintypes as w
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
from PIL import Image, ImageChops

user = c.windll.user32
user.SetProcessDpiAwarenessContext(c.c_void_p(-4))
sizes = [(640, 360), (1280, 720), (1920, 1080), (2560, 1440),
         (1920, 1200), (2560, 1080)]


def require(condition, message):
    if not condition:
        raise RuntimeError(message)


def luminance(rgb):
    def linear(channel):
        value = channel / 255
        return value / 12.92 if value <= .04045 else ((value + .055) / 1.055) ** 2.4
    return sum(linear(c) * weight for c, weight in zip(rgb, (.2126, .7152, .0722)))


def check_beta_text(folder):
    # Sample the solid fill and glyph interiors, excluding text antialiasing.
    regions = {
        "menu-640x360": [
            ("Beta", (535, 336, 633, 353), "103b38", "ffe4a4"),
            ("New", (31, 137, 120, 161), "f5c574", "182825"),
            ("Continue disabled", (31, 176, 116, 195), "293b3e", "b2c2b8"),
        ],
        "new": [
            ("Quest", (17, 14, 142, 30), "244044", "fad18a"),
            ("Goal", (17, 34, 142, 47), "244044", "e3ebd1"),
            ("Prompt", (285, 219, 372, 236), "244044", "fff4d6"),
        ],
    }
    for name, areas in regions.items():
        with Image.open(folder / (name + ".png")) as source:
            image = source.convert("RGB")
        for label, box, bg, fg in areas:
            colors = {bytes(rgb).hex(): n for n, rgb in image.crop(box).getcolors(5000)}
            require(colors.get(bg, 0) >= 500 and colors.get(fg, 0) >= 20, label + " missing paint")
            low, high = sorted(luminance(bytes.fromhex(c)) for c in (bg, fg))
            ratio = (high + .05) / (low + .05)
            print(label, f"{ratio:.2f}:1")
            require(ratio >= 4.5, label + " contrast")


def window(proc):
    matches = []

    @c.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
    def visit(hwnd, _):
        owner = w.DWORD()
        user.GetWindowThreadProcessId(hwnd, c.byref(owner))
        if owner.value == proc.pid and rect(hwnd)[2:] == (640, 360):
            matches.append(hwnd)
        return True

    for _ in range(600):
        require(proc.poll() is None, f"Early exit {proc.returncode}")
        user.EnumWindows(visit, 0)
        if matches:
            user.ShowWindow(matches[0], 4)
            return matches[0]
        time.sleep(.1)
    raise RuntimeError("No Godot window")


def rect(hwnd, client=True):
    box = w.RECT()
    method = user.GetClientRect if client else user.GetWindowRect
    require(method(hwnd, c.byref(box)), "Window closed")
    return box.left, box.top, box.right - box.left, box.bottom - box.top


def resize(hwnd, width, height):
    for _ in range(4):
        if user.IsIconic(hwnd) or user.IsZoomed(hwnd):
            user.ShowWindow(hwnd, 9)
            time.sleep(.5)
        _, _, ow, oh = rect(hwnd, False)
        _, _, cw, ch = rect(hwnd)
        require(user.SetWindowPos(hwnd, 0, 0, 0, width + ow - cw, height + oh - ch, 0x16),
                "SetWindowPos failed")
        time.sleep(.7)
        if rect(hwnd)[2:] == (width, height):
            break
    require(rect(hwnd)[2:] == (width, height), str(rect(hwnd)))


def click(hwnd, x, y):
    _, _, width, height = rect(hwnd)
    scale = min(width // 640, height // 360)
    target = (width // 2 + (x - 320) * scale) | ((height // 2 + (y - 180) * scale) << 16)
    for msg, button in [(0x200, 0), (0x201, 1), (0x202, 0)]:
        require(user.PostMessageW(hwnd, msg, button, target), "Mouse input")
        time.sleep(.09)
    time.sleep(1)


def capture(hwnd, folder, name):
    _, _, width, height = rect(hwnd)
    gdi = c.windll.gdi32
    dc = user.GetDC(hwnd)
    memory = gdi.CreateCompatibleDC(dc)
    bitmap = gdi.CreateCompatibleBitmap(dc, width, height)
    previous = gdi.SelectObject(memory, bitmap)
    try:
        require(user.PrintWindow(hwnd, memory, 3), "PrintWindow")
        pixels = c.create_string_buffer(width * height * 4)
        require(gdi.GetBitmapBits(bitmap, len(pixels), pixels) == len(pixels), "Pixels")
        frame = Image.frombytes("RGB", (width, height), pixels.raw, "raw", "BGRX")
    finally:
        gdi.SelectObject(memory, previous)
        gdi.DeleteObject(bitmap)
        gdi.DeleteDC(memory)
        user.ReleaseDC(hwnd, dc)
    frame.save(folder / (name + ".png"))
    factor = min(width // 640, height // 360)
    x, y = (width - 640 * factor) // 2, (height - 360 * factor) // 2
    require(frame.getbbox() == (x, y, width - x, height - y), str(frame.getbbox()))
    return frame.crop((x, y, width - x, height - y)).resize((640, 360), 0)


def exercise(exe, folder, resume, observe=False):
    info = subprocess.STARTUPINFO()
    info.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    info.wShowWindow = subprocess.SW_HIDE
    proc = subprocess.Popen([str(exe), "--resolution", "640x360", "--print-fps",
                             "--verbose", "--log-file", str(folder / f"run-{resume}.log")],
                            cwd=exe.parent, env=dict(os.environ, APPDATA=str(folder)),
                            startupinfo=info)
    try:
        hwnd = window(proc)
    except Exception:
        if proc.poll() is None:
            proc.terminate()
        raise
    try:
        time.sleep(5)
        if user.IsIconic(hwnd):
            user.ShowWindow(hwnd, 9)
            time.sleep(1)
        if not resume:
            reference = None
            for width, height in sizes:
                resize(hwnd, width, height)
                click(hwnd, 100, 255)
                image = capture(hwnd, folder, f"{width}x{height}")
                require(image.getpixel((200, 15)) == (28, 53, 57), "Settings panel")
                if reference is None:
                    reference = image
                else:
                    require(not ImageChops.difference(reference, image).getbbox(), "Scaling")
                click(hwnd, 410, 324)
                menu = capture(hwnd, folder, f"menu-{width}x{height}")
                require(menu.getpixel((200, 15)) != (28, 53, 57), "Back button")
                print(width, height, "OK", flush=True)
            resize(hwnd, 640, 360)
        click(hwnd, 105, 185 if resume else 150)
        if not resume:
            time.sleep(1)
            click(hwnd, 560, 24)
        # The release executable buffers logs until exit. Read the samples afterwards.
        time.sleep(20 if observe else 3)
        capture(hwnd, folder, "continue" if resume else "new")
    finally:
        user.PostMessageW(hwnd, 0x10, 0, 0)
        require(proc.wait(timeout=20) == 0, "Exit")
    log = (folder / f"run-{resume}.log").read_text(encoding="utf-8")
    require("Outdoor world ready." in log and "ERROR:" not in log, "Game startup")
    if observe:
        samples = [int(line.split()[2]) for line in log.split("Outdoor world ready.")[-1].splitlines()
                   if line.startswith("Project FPS: ")]
        print("Startup and outdoor FPS", samples, flush=True)
        require(len(samples) >= 16, "Too few one-second samples")
        print("Last 15 seconds", samples[-15:], flush=True)


def verify_checkpoint(initial, restored):
    for key in ("inventory", "wallet_balance", "world_id"):
        require(initial[key] == restored[key], f"Continue changed {key}")
    before = (initial["life"]["day"] - 1) * 1440 + initial["time_minutes"]
    after = (restored["life"]["day"] - 1) * 1440 + restored["time_minutes"]
    require(0 < after - before < 30, "Clock")
    if initial["quests"] == restored["quests"]:
        return
    # Q06 may appear during the outdoor observation. Verify the exact trigger,
    # duration and cooldown before comparing all remaining fields unchanged.
    old = initial["quests"]["vertical_slice"]["encounters"]
    new = restored["quests"]["vertical_slice"]["encounters"]
    trigger = old["next_wallet"]
    require("q06" not in initial["quests"]["vertical_slice"]["records"] and
            before < trigger <= after and 420 <= trigger % 1440 < 1080,
            f"Unexpected quest change outside Q06 window: {old} -> {new}")
    require(new["wallet_until"] == trigger + 140 and
            40 <= new["next_wallet"] - new["wallet_until"] <= 125, "Invalid Q06 refresh")
    expected = json.loads(json.dumps(initial["quests"]))
    expected["vertical_slice"]["encounters"].update(
        wallet_until=new["wallet_until"], next_wallet=new["next_wallet"])
    require(expected == restored["quests"], "Unexpected quest changes beyond Q06 timer")
    print("Verified Q06 timer", before, trigger, after, old, new)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exe", type=Path)
    parser.add_argument("--beta", action="store_true", help="Verify D10 save isolation")
    parser.add_argument("--observe", action="store_true", help="Observe gameplay for 15s after loading")
    parser.add_argument("--checkpoint", type=Path, help="Copy a test save to a fresh profile and only run Continue")
    args = parser.parse_args()
    build = args.exe.resolve(strict=True)
    profile = Path(tempfile.mkdtemp(prefix="d7-test-"))
    print(profile, flush=True)
    save = profile / "Godot/app_userdata/MyHomeTown/savegame.json"
    if args.beta:
        normal = save
        normal.parent.mkdir(parents=True)
        normal.write_bytes(b"untouched")
        save = normal.parents[1] / "MyHomeTown-Beta10/savegame.json"
    if args.checkpoint:
        save.parent.mkdir(parents=True)
        save.write_bytes(args.checkpoint.read_bytes())
    else:
        exercise(build, profile, False, args.observe)
    initial = json.loads(save.read_text(encoding="utf-8"))
    (profile / "before-continue.json").write_bytes(save.read_bytes())
    exercise(build, profile, True, args.observe)
    restored = json.loads(save.read_text(encoding="utf-8"))
    verify_checkpoint(initial, restored)
    if args.beta:
        require(normal.read_bytes() == b"untouched" and list(normal.parent.iterdir()) == [normal],
                "Beta changed the normal profile")
        if not args.checkpoint:
            check_beta_text(profile)
        print("D10 profile isolated")
    print("Restored", len(restored["quests"].get("main_story", {}).get("responses", {})),
          "responses, balance", restored["wallet_balance"])
    print("Windows D7 failures: 0")
