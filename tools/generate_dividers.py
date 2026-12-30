"""Bake the town's closed crossings from the compiled perimeter, at native scale."""
import argparse
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "assets/block"
PROPS = Image.open(ART / "street_props.png").convert("RGBA")
OUTPUT = ART / "dividers.png"
# Keep in sync with AreaManager._draw_dividers. Each strip ends at the path edge.
COLUMN, ROW, FOOT = 96, 104, 92
SHADE = (44, 32, 47, 73)
INK = "#402e36"


def plant(image, slot, x, y):
    """Use the original street props' foot anchor and upper-left light."""
    left, top = slot % 8 * 96, slot // 8 * 96
    frame = PROPS.crop((left, top, left + 96, top + 96))
    image.alpha_composite(frame, (x - 48, y - 92))


def outcrop(d, rng, x, y, w, h):
    """Weathered karst. Coordinates are percentages of one rock face."""
    def face(color, *points):
        d.polygon([(x + a*w//100, y - b*h//100) for a, b in points], color)

    face(INK, (-100, 7), (-73, 45), (-64, 47), (-51, 79), (-18, 98),
         (27, 96), (56, 78), (70, 46), (85, 35), (100, 8), (55, 0), (-60, 1))
    face("#69504a", (-94, 8), (-65, 44), (-45, 78), (20, 90), (52, 75),
         (68, 38), (80, 33), (91, 10), (44, 4), (-54, 5))
    face("#ae8058", (-88, 11), (-58, 46), (-42, 76), (16, 86), (4, 59),
         (-9, 53), (-16, 29), (-36, 21), (-35, 10))
    face("#e9b671", (-74, 24), (-41, 69), (-19, 72), (-37, 60), (-47, 41))
    face("#93644b", (-42, 27), (-25, 55), (3, 64), (-21, 50), (-25, 38))
    face("#433943", (-11, 8), (11, 51), (36, 65), (33, 46), (22, 42),
         (27, 25), (53, 14), (53, 6))
    face("#8e705a", (29, 43), (49, 61), (60, 40), (49, 46), (45, 30))
    face("#493740", (-84, 10), (-33, 16), (-8, 32), (-22, 14), (-19, 8))
    for _ in range(w):
        a = rng.randint(x-w//2, x+w//2)
        b = rng.randint(y-2*h//3, y-5)
        d.line((a, b, a+rng.randint(1, 3), b-1), "#ce985f" if a < x else "#4c3941")
    # Moss breaks the silhouette, hanging down the shaded clefts.
    for a in range(x-w//2, x+w//2+1, 2):
        b = y-h + (a-x)**2*h//(w*w) + rng.randint(0, 2)
        d.line((a, b, a+1, b+rng.randint(h//5, h//3)), "#334035", 3)
        d.line((a, b, a+1, b+h//6), "#56672e", 3)
        d.line((a-1, b, a+1, b+2), "#8b9b3c" if a < x else "#677f32", 3)
        d.line((a-1, b-1, a+1, b-1), "#dcd865" if a < x else "#99a740")
        if rng.randrange(4) == 0:
            d.line((a, b+2, a+1, b+h//4), "#a6af3c")


def channel(image, rng, length):
    """A winding tributary of the riverside with narrow shelves and reed beds."""
    d = ImageDraw.Draw(image)
    banks = []
    for y in range(length):
        t = min(1, (y+4)/24, (length+3-y)/24)
        x = 48 + int((5*math.sin(y/45) + 2*math.sin(y/13))*t)
        w = int((10 + 3*math.sin(y/31) + math.sin(y/5))*t)
        banks.append((x-w-4, x+w+4))
        d.line((x-w-5, y, x+w+6, y), "#6c693e")
        d.line((x-w-3, y, x+w+4, y), "#704938")
        d.line((x-w-2, y, x+w+2, y), "#294f54")
        d.line((x-w+1, y, x+w, y), "#426f71")
        for sign in (-1, 1):
            bank = x + sign*w
            d.point((bank, y), "#568685")
            d.line((bank+sign*3, y, bank+sign*4, y), "#b08c50" if sign == 1 else "#95703e")
            if y % 6 < 4:
                d.point((bank+sign*5, y), "#c1bc55")
        if w >= 6 and rng.randrange(5) == 0:
            a = rng.randint(x-w+1, x+w-6)
            d.line((a, y, a+rng.randint(2, 5), y), rng.choice(["#78a99a", "#538889", "#649593"]))
        if y > 22 and rng.randrange(18) == 0:
            a = x + rng.choice([-1, 1]) * (w+4)
            for dx in (-5, -3, 0, 2, 5):
                b = y - rng.randint(6, 15)
                d.line((a, y, a+dx, b), "#425336", 2)
                d.line((a-1, y-3, a+dx-1, b), "#a6b044")
                if dx == 2:
                    d.line((a+dx, b, a+dx, b-4), "#9a5633", 2)
                    d.point((a+dx-1, b-4), "#ffe597")
    return banks


def rail(d, x, y, vertical, n):
    """Short runs of honey-coloured split bamboo, lashed at the posts."""
    if vertical:
        d.rectangle((x-2, y, x+2, y+n-1), INK)
        d.rectangle((x-1, y, x+1, y+n-1), "#a45932")
        d.line((x-1, y, x-1, y+n-1), "#f2bc63")
        for a in range(y+4, y+n-1, 17):
            d.rectangle((x-3, a-4, x+3, a+1), INK)
            d.rectangle((x-2, a-3, x+2, a), "#bb753c")
            d.line((x-2, a-3, x+1, a-3), "#ffda87")
    else:
        for b in (y-12, y-5):
            d.rectangle((x, b, x+n-1, b+3), INK)
            d.line((x, b+1, x+n-1, b+1), "#ffcf78")
            d.line((x, b+2, x+n-1, b+2), "#a66037")
        for a in range(x+3, x+n-2, 10):
            d.rectangle((a-2, y-16, a+2, y), INK)
            d.rectangle((a-1, y-15, a+1, y-2), "#ba6736")
            d.line((a-1, y-15, a-1, y-2), "#f7bd60")
            d.line((a-1, y-15, a+1, y-15), "#ffe29d")
            for b in (y-12, y-5):
                d.line((a-1, b+2, a+1, b), "#633a30")


def undergrowth(image, rng, start, end, rocky):
    """Small clumps of ground cover soften the edges of north-south runs."""
    d = ImageDraw.Draw(image)
    s = start + 9
    while s < end-5:
        drift = round(4*math.sin(s/17))
        radius = rng.randint(7, 11) if not rocky else rng.randint(10, 16)
        for _ in range(radius):
            x = 48 + drift + rng.randint(-radius, radius)
            y = s + rng.randint(-3, 3)
            d.ellipse((x-3, y-3, x+3, y+1), "#3c402b")
            d.ellipse((x-3, y-4, x+2, y-1), "#61752e" if x < 50 else "#47562c")
            d.line((x-2, y-4, x, y-4), rng.choice(["#c5c745", "#99ad39", "#829437"]))
            d.point((x-3, y-3), "#aab93c")
        s += rng.randint(6, 13) if not rocky else rng.randint(10, 21)


def habitat(x, y, vertical):
    # World pixels. A single wall can continue past several T-junctions.
    if vertical:
        if x == 0:
            if y < 0:
                return "ridge"
            return "school" if y < 1024 else "park"
        if y < -96:
            return "stream"
        return "market" if y < 800 else "station"
    if y == -96:
        return "river"
    if y == 800:
        return "station"
    if y == 0:
        return "grove" if x < 0 else "orchard"
    return "park" if x < 0 else "alley"


# Species in small, uneven groups. Empty slots expose low plants and rails.
TREES = {
    "ridge": [64, 37, None, 64, None],
    "stream": [67, None, 34, None, 35],
    "river": [35, 67, None, 66, None, 35, None],
    "grove": [37, 65, 64, None, 33, 34],
    "orchard": [33, None, 66, 65, None, 67],
    "school": [68, None, None, 64, None],
    "park": [37, 64, None, 36, None, 64],
    "market": [None, 65, None, None, 66],
    "station": [64, None, None, 68, None, None],
    "alley": [None, 65, None, 64, None, None],
}


def strip(x, y, vertical, length):
    rng = random.Random(x * 65537 + y)
    image = Image.new("RGBA", (COLUMN, length) if vertical else (length, ROW))
    d = ImageDraw.Draw(image)

    def kind(s):
        return habitat(x if vertical else x+s, y+s if vertical else y, vertical)

    def point(s, offset=0):
        return (48+offset, s) if vertical else (s, FOOT+offset)

    # A narrow, irregular continuous root line marks the exact impassable edge.
    for s in range(length):
        r = round(4 + math.sin(s/13) + math.sin(s/5))
        d.line((*point(s, -r), *point(s, r+3)), SHADE)
        d.line((*point(s, -r), *point(s, r)), "#55552e")
        d.line((*point(s, -r), *point(s, r-2)), "#748237")
        if rng.randrange(4) == 0:
            d.line((*point(s, -r), *point(s, -r+2)), "#afaf4e")
    stream_end = min(length, -96-y) if vertical and x == 1536 else 0
    banks = channel(image, rng, stream_end) if stream_end > 0 else []
    if vertical:
        undergrowth(image, random.Random(x+y), max(0, stream_end), length, kind(0) == "ridge")
    for s in range(0, length, 104):
        if kind(s) in ("station", "alley", "market", "school", "orchard", "river"):
            rail(d, *point(s), vertical, min(length-s, rng.randint(72, 104)))

    # The highest knolls sit between the paddy plots and the school grounds.
    peaks = []
    if kind(0) == "grove":
        a = 85
        while a < min(length, -x)-60:
            peaks.append(a)
            outcrop(d, rng, a-23, FOOT-3, 24, 46)
            outcrop(d, rng, a, FOOT, 31, rng.randint(65, 81))
            outcrop(d, rng, a+26, FOOT+1, 22, 31)
            a += rng.randint(174, 251)
    s = 0
    while s < length:
        zone = kind(s)
        if zone == "ridge" and 54 <= s < length-4 and rng.randrange(4):
            outcrop(d, rng, *point(s, rng.randint(-6, 6)), rng.randint(15, 24), rng.randint(22, 50))
            plant(image, rng.choice([70, 71, 102]), *point(s, rng.choice([-9, 8])))
        if s > length - (5 if vertical else 21):
            break
        if zone == "stream":
            if s > 26:
                plant(image, rng.choice([70, 71, 121]), rng.choice(banks[s]), s)
        elif s >= (32 if vertical else 21):
            flowers = zone in ("market", "school", "alley", "park")
            slot = rng.choice([102, 102, 70, 71, 121, 69 if flowers else 102, 103 if flowers else 43])
            if zone == "ridge":
                slot = rng.choice([70, 71, 102])
            if vertical and slot in (102, 103):
                slot = 69 if flowers else 70
            plant(image, slot, *point(s, rng.randint(-4, 4)))
        s += rng.randint(14, 27) if zone in ("grove", "park") else rng.randint(22, 38)

    s = 90 if vertical else 40
    i = rng.randrange(5)
    while s <= length - (6 if vertical else 39):
        zone = kind(s)
        species = TREES[zone]
        slot = species[i % len(species)]
        if any(abs(s-a) < 39 for a in peaks):
            slot = None
        if vertical and any(-4 <= y+s-junction <= 68 for junction in (-96, 0, 800, 1024)):
            slot = None  # Leave room where the horizontal runs meet the trunk line.
        if slot is not None:
            a, b = (rng.choice(banks[s]), s) if zone == "stream" else point(s, rng.randint(-4, 4))
            shadow = Image.new("RGBA", (33, 9))
            ImageDraw.Draw(shadow).ellipse((0, 0, 32, 8), SHADE)
            image.alpha_composite(shadow, (a-10, b-3))
            plant(image, slot, a, b)
        i += 1
        s += rng.randint(49, 78) if zone != "grove" else rng.randint(36, 51)
    return image


def bake():
    index = json.loads((ROOT / "data/world/chunks/index.json").read_text(encoding="utf8"))
    axes = set()
    for seam in index["seams"]:
        a, b = seam["edge"]
        vertical = a[0] == b[0]
        axes.add((vertical, int(a[0 if vertical else 1] * index["tile_size"])))
    columns, rows = [], []
    for wall in index["perimeter"]:
        x, y = [int(v)+1 for v in wall["position"]]
        w, h = [int(v)-2 for v in wall["size"]]
        vertical = w == 0
        if (vertical, x if vertical else y) in axes:
            (columns if vertical else rows).append((x, y, w+h))
    split = len(columns)*COLUMN
    atlas = Image.new("RGBA", (split+max(r[2] for r in rows),
                              max(len(rows)*ROW, max(c[2] for c in columns))))
    for vertical, items in [(True, columns), (False, rows)]:
        for i, (x, y, length) in enumerate(sorted(items)):
            piece = strip(x, y, vertical, length)
            # Every pixel along the wall must remain visually marked.
            edge = (48, 0, 49, length) if vertical else (0, FOOT, length, FOOT+1)
            assert piece.crop(edge).getchannel("A").getextrema()[0] > 0
            atlas.paste(piece, (i*COLUMN, 0) if vertical else (split, i*ROW))
    print(f"{len(columns)} columns + {len(rows)} rows, {atlas.size}, {len(index['seams'])} crossings")
    return atlas


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    image = bake()
    if parser.parse_args().check:
        with Image.open(OUTPUT) as saved:
            if saved.size != image.size or saved.tobytes() != image.tobytes():
                raise SystemExit("Rebuild dividers.png")
    else:
        image.save(OUTPUT)
