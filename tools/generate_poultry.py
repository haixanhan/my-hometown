"""Native 32x24 garden birds. Right-facing, feet or waterline at (16,21)."""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets/characters/garden_fowl.png"
INK, RUST, GOLD, SUN = "#392438", "#9d4624", "#ff9c25", "#ffe584"


def bird(row, frame):
    tile = Image.new("RGBA", (32, 24))
    d = ImageDraw.Draw(tile)
    duck, swim, small = row >= 3, row >= 5, row in (2, 4, 6)
    rooster = row == 0
    bob = (0, 1, 0, 0, 1, 0, 0, 0)[frame]
    dip = (0, 0, 0, 0, 0, 0, 1, 2)[frame]
    x = 15
    y = (17 if small else 14) + (1 if swim else 0) - bob
    if small:
        shade, mid, light = "#d7782d", "#ffbc36", "#fff28c"
    elif duck:
        shade, mid, light = "#9998aa", "#e5e1db", "#fffce6"
    elif rooster:
        shade, mid, light = "#772c27", "#c44b20", "#ffae37"
    else:
        shade, mid, light = "#924032", "#dc7833", "#ffcd78"
    # Out-of-phase legs with a planted foot and a raised, bent foot.
    if not swim:
        for side in (-1, 1):
            swing = side * (3, 1, -2, -3, -1, 2, 0, 0)[frame]
            heel = x + 2 * side + (swing // 2 if small else swing)
            step = 21 - (2 if side * (0, 1, 1, 0, -1, -1, 0, 0)[frame] > 0 else 0)
            d.line((x + 2 * side, y, heel, step, heel + 2, step), INK, 2)
            d.line((heel, step, heel + (3 if duck else 2), step), GOLD)
    if rooster:
        d.polygon([(13, y), (7, y-10), (2, y-11), (6, y-5), (1, y-6),
                   (4, y), (2, y+2), (10, y+3)], "#194557", INK)
        d.line((4, y-9, 7, y-7, 10, y-2), "#42b8a5")
        d.line((3, y-4, 7, y-1, 5, y+1), "#298991")
    elif not small:
        tip = y - (5 if duck else 8)
        d.polygon([(12, y-2), (4, tip), (6, y), (10, y+3)], mid, INK)
        d.line((6, tip+2, 10, y-2), light)
    w, h = (6, 4) if small else (9, 6)
    d.ellipse((x-w, y-h, x+w, y+h), shade, INK)
    d.ellipse((x-w+2, y-h+1, x+w-1, y+h-2), light)
    wing = y + (1 if frame in (2, 5) else 0)
    d.ellipse((x-w+1, wing-h+2, x+2, wing+h-2), mid, shade)
    d.line((x-w+3, wing-1, x-2, wing-2), light)
    if not small:
        d.line((10, wing+1, 14, wing+2), shade)
    r = 3 if small else 4
    cx = x + (4 if small else 6) + dip
    cy = y - (3 if small else 6) + dip * (1 if small else 3)
    if not small:
        d.line((20, y, cx, cy), INK, 8)
        d.line((20, y, cx, cy), light, 6)
    d.ellipse((cx-r, cy-r, cx+r, cy+r), light, INK)
    if not duck and not small:
        for i in range(3 if rooster else 2):
            top = cy - r - (2 if i == 1 and rooster else 1)
            d.rectangle((cx-3+i*2, top, cx-2+i*2, cy-r+1), "#d92332")
            d.point((cx-3+i*2, top), "#ff7970")
        d.rectangle((cx+1, cy+3, cx+2, cy+4), "#d92934")
    if dip == 2:
        d.polygon([(cx+1, cy+r-1), (cx+r, cy+r-2), (cx+r-1, 21)], GOLD, RUST)
    elif duck:
        d.rounded_rectangle((cx+r-1, cy, cx+r+(2 if small else 4), cy+2), 1, GOLD, RUST)
        d.line((cx+r, cy, cx+r+2, cy), SUN)
    else:
        d.polygon([(cx+r-1, cy-1), (cx+r+2, cy+1), (cx+r-1, cy+2)], GOLD, RUST)
        d.point((cx+r, cy), SUN)
    d.rectangle((cx+1, cy-1, cx+2, cy), INK)
    d.point((cx+1, cy-1), "#ffffff")
    if swim:
        d.rectangle((0, 20, 31, 23), (0, 0, 0, 0))
        d.line((x-w+1, 20, x+w-1, 20), "#7cd1cf")
        d.line((x-w+frame%3, 20, x-w+3+frame%3, 20), "#e9ffeb")
    return tile


if __name__ == "__main__":
    sheet = Image.new("RGBA", (8 * 32, 7 * 24))
    for row in range(7):
        for frame in range(8):
            tile = bird(row, frame)
            left, top, right, bottom = tile.getbbox()
            assert left >= 1 and top >= 1 and right < 32 and bottom < 24, (row, frame)
            sheet.paste(tile, (frame * 32, row * 24))
    sheet.save(OUT)
    print("Garden fowl: 7 rows, 8 poses each.")
