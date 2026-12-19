"""Draw native-resolution outdoor dressing and the seamless terrain variation texture."""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "tilesets"
SIZE = (80, 56)
COLUMNS = 6

LEAVES = ("#465e45", "#597449", "#718752", "#99a968")
STONE = ("#555e56", "#748075", "#929786", "#b1b29a")
INK = "#3d4b44"
SHADOW = (37, 49, 43, 63)

DIGITS = (
    ("111", "101", "101", "101", "111"),
    ("010", "110", "010", "010", "111"),
    ("111", "001", "111", "100", "111"),
    ("111", "001", "111", "001", "111"),
    ("101", "101", "111", "001", "001"),
    ("111", "100", "111", "001", "111"),
)


def number(draw, x, y, value, color, scale=1):
    for index, digit in enumerate(str(value)):
        for row, pattern in enumerate(DIGITS[int(digit)]):
            for column, pixel in enumerate(pattern):
                if pixel == "1":
                    px, py = x + (index * 4 + column) * scale, y + row * scale
                    draw.rectangle((px, py, px + scale - 1, py + scale - 1), fill=color)


def leaf(draw, x, y, direction, fill, glint):
    draw.polygon([(x - 3 * direction, y + 2), (x - direction, y - 1),
                  (x + 3 * direction, y - 2), (x + 2 * direction, y + 1)], fill=fill)
    draw.line((x - direction, y + 1, x + 2 * direction, y - 1), fill=glint)


def verge(draw, variant):
    rng = Random(513 + variant)
    color = ((104, 115, 72, 100), (115, 121, 77, 125), (127, 139, 82, 115))[variant]
    for index in range(24):
        x = rng.randint(9, 70)
        y = 28 + round(5 * ((x - 40) / 32) ** 2) + rng.randint(-5, 6)
        spread = rng.randint(2, 6)
        draw.polygon([(x - spread, y), (x - 1, y - 2), (x + spread, y + 1),
                      (x + 1, y + 3)], fill=color)
        if index < 11:
            draw.line((x - 3, y - 3, x, y, x + 2, y - rng.randint(3, 6)),
                      fill=LEAVES[index % 3])
        if index in (0, 3, 6, 10, 12, 14, 19):
            draw.point((x, y + 2), fill=("#b1a078", "#a2a363", "#52674c")[variant])


def litter(draw, variant):
    rng = Random(754 + variant)
    tones = ("#805d3d", "#a1784d", "#bf975c", "#76754c") if variant == 0 else (
        "#5a624a", "#767e51", "#898454", "#667447")
    for i in range(12):
        x = rng.randint(12, 68)
        y = rng.randint(18, 37) - round(abs(x - 43) * 0.15)
        direction = -1 if i % 3 else 1
        leaf(draw, x, y, direction, tones[i % 4], tones[(i + 1) % 4])
        if i % 2 == 0:
            draw.point((x + direction * 3, y + 1), fill=(61, 65, 41, 130))


def planted(draw, kind):
    bounds = {
        "tuft": [(19, 29, 9), (32, 31, 13), (52, 28, 11), (61, 30, 6)],
        "oxalis": [(16, 32, 6), (26, 35, 8), (39, 29, 12), (52, 33, 8), (66, 31, 6)],
        "sedges": [(26, 36, 13), (38, 36, 22), (51, 35, 16), (57, 36, 7)],
        "ferns": [(22, 34, 10), (39, 33, 16), (56, 38, 12)],
        "flowers": [(23, 32, 12), (35, 37, 8), (50, 33, 14), (63, 35, 10)],
        "rushes": [(18, 33, 12), (39, 35, 17), (52, 37, 24), (62, 32, 14)],
    }[kind]
    for index, (x, y, height) in enumerate(bounds):
        draw.ellipse((x - 6, y - 2, x + 10, y + 4), fill=SHADOW)
        for lean, color in ((-height // 2, LEAVES[0]), (-3, LEAVES[2]),
                            (4, LEAVES[1]), (height // 2, LEAVES[2])):
            top = y - height + abs(lean) // 2
            draw.line((x, y, x + lean // 3, y - height // 2,
                       x + lean, top), fill=color, width=1)
            if kind in ("ferns", "oxalis"):
                for step in (2, 5, 8):
                    u = x + lean * step // 9
                    v = y - (height - abs(lean) // 2) * step // 9
                    leaf(draw, u, v, -1 if step == 5 else 1, color, LEAVES[3])
            if kind in ("flowers", "oxalis") and lean in (-3, 4):
                petal = "#d5a1ac" if kind == "flowers" else "#e1d8a5"
                draw.line((x + lean - 1, top, x + lean + 1, top), fill=petal)
                draw.line((x + lean, top - 1, x + lean, top + 1), fill=petal)
                draw.point((x + lean, top), fill="#d1a061")
            if kind == "rushes" and index > 0 and lean in (-3, 4):
                draw.line((x + lean, top - 3, x + lean, top), fill="#9e8056", width=2)


def rocks(draw, variant):
    shapes = (
        ((23, 33, 10, 5), (42, 36, 7, 4), (53, 32, 4, 3)),
        ((28, 34, 12, 9), (52, 36, 8, 5)),
        ((20, 30, 7, 4), (40, 34, 15, 5), (61, 36, 5, 3)),
        ((32, 34, 11, 7), (47, 38, 7, 6), (28, 26, 5, 4)),
    )[variant]
    for index, (x, y, width, height) in enumerate(shapes):
        draw.ellipse((x - width + 1, y - 2, x + width + 5, y + 4), fill=SHADOW)
        points = [(x - width, y - 1), (x - width + 3, y - height + 2),
                  (x, y - height), (x + width - 3, y - height + 3),
                  (x + width, y + 1), (x + 1, y + 3)]
        draw.polygon(points, fill=STONE[0], outline=INK)
        draw.polygon(points[1:4] + [(x + 1, y), (x - width + 2, y - 1)], fill=STONE[2])
        draw.line((x - width + 4, y - height + 2, x, y - height, x + 3, y - height + 1), fill=STONE[3])
        draw.line((x - 3, y, x - 1, y + 1, x - 6, y + 2), fill=LEAVES[2 if index else 1])


def tread(draw, kind):
    rng = Random(kind)
    for i in range(16):
        y = 9 + i * 2
        bend = round(6 * ((y - 20) / 22) ** 2)
        for x in (29 + bend, 46 + bend):
            x += rng.randint(-2, 2)
            draw.line((x - 3, y, x + 1, y + rng.randint(0, 1)), fill=(100, 84, 58, 76))
            if i % 2 == 0:
                draw.point((x + 2, y - 1), fill=(213, 182, 132, 118))


def stepping_stones(draw):
    for x, y, w in ((17, 30, 6), (30, 29, 8), (42, 26, 7), (57, 24, 7), (68, 22, 5)):
        draw.polygon([(x - w, y), (x - w + 4, y - 5), (x + w - 2, y - 5),
                      (x + w, y - 1), (x + 1, y + 3)], fill="#918e78", outline="#6d7762")
        draw.line((x - w + 4, y - 4, x + 2, y - 4), fill="#c4b899")


def gutter(draw):
    draw.polygon([(12, 24), (65, 24), (66, 34), (11, 34)], fill="#555a50")
    draw.rectangle((14, 25, 62, 31), fill="#7b8174")
    for x in range(17, 62, 5):
        draw.line((x, 26, x - 1, 31), fill="#414d48")
    draw.line((14, 24, 62, 24), fill="#b3ac90")
    draw.line((14, 32, 64, 32), fill="#444b45")
    for x in (14, 39, 62):
        draw.point((x, 29), fill="#adb09a")


def sealed_crack(draw):
    draw.line([(12, 29), (24, 28), (33, 32), (46, 28), (62, 31), (69, 29)],
              fill=(46, 56, 61, 108), width=2)
    draw.line([(24, 28), (28, 23), (38, 22), (41, 20)], fill=(49, 64, 65, 105))
    draw.line([(24, 30), (33, 33), (45, 30), (56, 31)], fill=(124, 127, 115, 84))


def mosaic(draw, kind):
    center = (40, 28)
    edge = "#778e82" if kind == "quay" else "#8d6759"
    light = "#cdb48a" if kind == "quay" else "#dbb48c"
    points = [(19, 28), (23, 22), (38, 15), (42, 15), (57, 22),
              (61, 28), (56, 34), (41, 41), (39, 41), (24, 34)]
    draw.polygon(points, fill=edge)
    draw.polygon([(23, 28), (40, 18), (57, 28), (40, 38)], outline=light)
    for sign in (-1, 1):
        draw.polygon([(40, 26), (40 + sign * 13, 28), (40, 30)], fill=light)
        draw.polygon([(38, 28), (40, 28 + sign * 8), (42, 28)], fill=light)
    draw.rectangle((center[0] - 1, center[1] - 1, center[0] + 1, center[1] + 1), fill="#b3c1a3")


def chalk(draw):
    tone = (239, 222, 177, 163)
    for i, (x, y) in enumerate(((35, 38), (27, 31), (43, 31), (35, 24), (35, 16)), 1):
        draw.line((x - 6, y, x - 6, y - 6, x + 6, y - 7, x + 6, y, x - 6, y), fill=tone)
        number(draw, x - 1, y - 6, i, tone)
    draw.arc((28, 4, 49, 14), 180, 351, fill=tone)


def bus_mark(draw, index):
    paint = (233, 216, 159, 183)
    for y in (19, 37):
        for x in (6, 28, 53):
            draw.line((x, y, x + 14, y), fill=paint, width=2)
    number(draw, 32, 23, index, paint, 2)
    draw.polygon([(32, 31), (24, 31), (26, 28), (32, 28)], fill=paint)
    for x, y in ((11, 19), (40, 37), (58, 20), (29, 37), (33, 25)):
        draw.point((x, y), fill=(0, 0, 0, 0))


def threshold(draw, kind):
    color = "#ad775c" if kind == "brick" else "#838a80"
    for i in range(3):
        x, y = 13 + i, 23 + i * 5
        draw.polygon([(x, y), (67 - i, y), (67 - i, y + 5), (x, y + 5)],
                     fill=color, outline="#665f53")
        draw.line((x + 1, y, 65 - i, y), fill="#cbb28c")
        for joint in range(x + 6 + i * 4, 66 - i, 12):
            draw.line((joint, y + 1, joint, y + 3), fill="#7e7262")


def lilies(draw, frame):
    for index, (x, y, size) in enumerate(((23, 34, 7), (38, 31, 8), (52, 35, 5), (59, 23, 6))):
        x += frame if index % 2 else 0
        draw.line((x - size - 4, y + 4, x + size + 5, y + 4), fill=(113, 169, 154, 108))
        draw.polygon([(x - size, y - 1), (x - size + 3, y - 4), (x + size - 2, y - 4),
                      (x + size, y - 1), (x + size - 3, y + 3), (x - 3, y + 3),
                      (x, y), (x - 3, y + 1)], fill="#5f8461", outline="#3e655b")
        draw.line((x - size + 4, y - 3, x + 1, y - 3), fill="#91ac75")
        if index == 1:
            bloom = y - 5
            draw.polygon([(x - 4, bloom - 2), (x - 1, bloom - 2), (x, bloom - 5),
                          (x + 2, bloom - 2), (x + 5, bloom - 3), (x + 2, bloom + 1),
                          (x - 1, bloom + 2)], fill="#ca8e96")
            draw.line((x - 2, bloom - 1, x + 2, bloom), fill="#ecc3a3")


def ripples(draw, frame):
    for x, y, width in ((8, 19, 13), (26, 29, 16), (41, 22, 8), (58, 32, 11), (50, 38, 17)):
        shift = (frame + y) % 3 - 1
        draw.line((x + shift, y, x + width + shift, y), fill=(127, 172, 158, 135))
        draw.line((x + 4 + shift, y + 1, x + width // 2 + shift, y + 1), fill=(198, 207, 173, 87))


def cloth(draw, frame):
    for x, y in ((10, 20), (68, 19)):
        draw.ellipse((x - 2, 35, x + 7, 39), fill=SHADOW)
        draw.line((x, y, x, 38), fill="#665b4c", width=2)
        draw.line((x, y, x, 36), fill="#9d8666")
    draw.line((10, 20, 31, 24, 50, 24, 68, 19), fill="#514f43")
    for index, (x, y, tone) in enumerate(((18, 22, "#ca7765"), (29, 24, "#d8ad69"),
                                           (41, 24, "#87a292"), (54, 23, "#bc815d"))):
        lean = 2 if (frame + index) % 3 else -1
        draw.polygon([(x - 4, y), (x + 4, y), (x + lean, y + 8)], fill=tone, outline="#765b50")
        draw.line((x - 2, y + 1, x + 2, y + 1), fill="#e4be8d")


MOTIFS = (
    (verge, 0), (verge, 1), (verge, 2), (litter, 0), (litter, 1), (stepping_stones,),
    (planted, "tuft"), (planted, "oxalis"), (planted, "sedges"), (planted, "ferns"),
    (planted, "flowers"), (planted, "rushes"),
    (rocks, 0), (rocks, 1), (rocks, 2), (rocks, 3), (tread, "sand"), (tread, "earth"),
    (gutter,), (sealed_crack,), (mosaic, "plaza"), (mosaic, "quay"), (chalk,), (bus_mark, 1),
    (bus_mark, 2), (threshold, "brick"), (threshold, "stone"), (lilies, 0), (lilies, 1), (lilies, 2),
    (ripples, 0), (ripples, 1), (ripples, 2), (cloth, 0), (cloth, 1), (cloth, 2),
)


def write_dressing():
    atlas = Image.new("RGBA", (SIZE[0] * COLUMNS, SIZE[1] * 6))
    for index, (paint, *args) in enumerate(MOTIFS):
        sprite = Image.new("RGBA", SIZE)
        paint(ImageDraw.Draw(sprite), *args)
        assert sprite.getbbox() is not None
        left, top, right, bottom = sprite.getbbox()
        assert left > 0 and top > 0 and right < SIZE[0] and bottom < SIZE[1]
        atlas.paste(sprite, (index % COLUMNS * SIZE[0], index // COLUMNS * SIZE[1]))
    atlas.save(OUTPUT / "vietnam_world_dressing.png")


def write_terrain_tone():
    # Wrap the cubic interpolation at both axes. Sampling once per native pixel
    # in Godot gives continuous clusters across the compiled tile and chunk seams.
    rng = Random(711925)
    texture = Image.new("L", (128, 128))
    octaves = [(n, [[rng.randrange(256) for _ in range(n)] for _ in range(n)], weight)
               for n, weight in ((4, 0.63), (11, 0.26), (23, 0.11))]

    def sample(x, y, frequency, field):
        fx, fy = x * frequency / 128, y * frequency / 128
        ix, iy = int(fx), int(fy)
        a, b = fx - ix, fy - iy
        a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
        jx, jy = (ix + 1) % frequency, (iy + 1) % frequency
        return ((field[iy][ix] * (1 - a) + field[iy][jx] * a) * (1 - b)
                + (field[jy][ix] * (1 - a) + field[jy][jx] * a) * b)

    texture.putdata([round(sum(weight * sample(x, y, n, field) for n, field, weight in octaves))
                     for y in range(128) for x in range(128)])
    texture.save(OUTPUT / "world_terrain_tone.png")


if __name__ == "__main__":
    write_dressing()
    write_terrain_tone()
