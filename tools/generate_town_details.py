"""Draw original vehicle and wall-notice atlases for the living town."""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


ASSETS = Path(__file__).resolve().parents[1] / "assets"
INK = "#29353b"
RUBBER = "#44494c"
STEEL = "#aaad9f"
SKIN = "#d4a17d"
CELL = (64, 56)


def wheel(draw, x, y, radius, frame):
    draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=RUBBER, outline=INK)
    draw.ellipse((x - radius + 2, y - radius + 2, x + radius - 2, y + radius - 2),
                 fill="#555d5a", outline=STEEL)
    draw.line((x - radius + 3, y + frame % 3 - 1, x + radius - 3, y - frame % 3 + 1), fill="#828984")
    draw.point((x, y), fill="#e1d8bb")


def person(draw, x, y, coat, face, hat, frame):
    draw.polygon([(x - 5, y + 7), (x + 4, y + 7), (x + 7, y + 14),
                  (x + 3, y + 18), (x - 5, y + 18)], fill=coat, outline=INK)
    draw.line((x - 3, y + 10, x - 4, y + 15), fill="#e7bb91")
    draw.rounded_rectangle((x - 5, y - 1, x + 5, y + 8), radius=3, fill=SKIN, outline=INK)
    draw.rectangle((x - 4, y + 2, x + 3, y + 7), fill=SKIN if face else "#54443d")
    if face:
        draw.point((x + 3, y + 5), fill=INK)
        if frame == 5:
            draw.point((x + 2, y + 5), fill=INK)
        draw.point((x + 3, y + 7), fill="#a56b55")
    draw.polygon([(x - 7, y + 2), (x - 4, y - 3), (x + 3, y - 3),
                  (x + 6, y + 1), (x + 8, y + 3), (x - 5, y + 4)], fill=hat, outline=INK)
    draw.line((x - 3, y - 1, x + 3, y - 1), fill="#e3cb95")


def bike(draw, frame, direction, cyclo):
    coat = "#b78665" if cyclo else "#67918e"
    paint = "#ab654f" if cyclo else "#6d8c66"
    pedal = (0, 3, 4, 0, -3, -4)[frame]
    if direction == 0:
        rear, front = (12, 48) if cyclo else (15, 46)
        draw.ellipse((rear - 8, 44, front + 8, 52), fill="#273d375f")
        wheel(draw, rear, 43, 7, frame)
        wheel(draw, front, 43, 7, frame + 1)
        draw.line((rear, 43, 23, 32, 35, 33, 28, 44, rear, 43), fill=paint, width=3)
        draw.line((28, 44, 34, 34, front, 43, front - 5, 30, front + 2, 28), fill=STEEL, width=2)
        draw.line((20, 31, 28, 31), fill=INK, width=3)
        x = 20 if cyclo else 27
        draw.line((x, 35, x + 5 + pedal, 37, x + 6, 46 - abs(pedal) // 2), fill=INK, width=4)
        draw.line((x, 36, x + 4 + pedal, 38, x + 5, 44 - abs(pedal) // 2), fill="#5d6771", width=2)
        if cyclo:
            draw.line((35, 19, 35, 40, 52, 40, 53, 22), fill=INK, width=2)
            draw.polygon([(30, 30), (54, 30), (55, 39), (50, 44),
                          (35, 43), (32, 37)], fill="#7a9991", outline=INK)
            draw.line((36, 39, 51, 40), fill="#c9c6a1", width=2)
            draw.polygon([(30, 24), (32, 18), (42, 15), (50, 17), (55, 24),
                          (53, 30), (32, 29)], fill="#dab671", outline=INK)
            draw.line((35, 20, 43, 18, 51, 22), fill="#edd39b")
            draw.line((32, 28, 53, 28), fill="#9d604c", width=2)
        person(draw, x, 14 + (frame % 3 == 1), coat, True, "#d5b983" if cyclo else "#b7bc95", frame)
        draw.line((x + 4, 26, x + 7, 30, 37 if cyclo else 43, 29), fill=INK, width=3)
        draw.line((x + 5, 26, x + 8, 29, 37 if cyclo else 43, 28), fill=SKIN)
        return
    front = direction == 1
    draw.ellipse((19 if cyclo else 23, 45, 45 if cyclo else 41, 52), fill="#273d375f")
    draw.rounded_rectangle((28, 30, 35, 50), radius=3, fill=RUBBER, outline=INK)
    draw.line((30, 33, 30, 47), fill=STEEL)
    draw.line((23, 30, 40, 30), fill=INK, width=3)
    for side in (-1, 1):
        draw.line((32 + side * 5, 30, 32 + side * 7, 37 + side * pedal,
                   32 + side * 7, 43 + side * pedal), fill="#545d66", width=3)
    if cyclo:
        for x in (20, 43):
            draw.rounded_rectangle((x - 2, 30, x + 3, 48), radius=2, fill=RUBBER, outline=INK)
        draw.polygon([(20, 24), (23, 20), (40, 20), (45, 26), (43, 46),
                      (20, 46)], fill="#799690", outline=INK)
    person(draw, 32, 11 if cyclo and front else 8, coat, front, "#d4b783", frame)
    if cyclo:
        y = 27 if front else 17
        draw.rounded_rectangle((19, y, 45, y + 12), radius=4, fill="#d8b674", outline=INK)
        draw.line((23, y + 3, 41, y + 3), fill="#f0d298")
        draw.line((21, y + 10, 43, y + 10), fill="#a26853")
    draw.rectangle((29, 45, 34, 47), fill="#ffe0a3" if front else "#bc705b")


def car(draw, frame, direction):
    body, side, edge = "#788b84", "#4e6a68", "#b4bba2"
    if direction == 0:
        draw.ellipse((3, 38, 61, 51), fill="#253a3569")
        draw.polygon([(3, 29), (7, 23), (17, 19), (23, 11), (40, 11), (49, 19),
                      (59, 24), (61, 37), (56, 44), (7, 44), (3, 40)], fill=body, outline=INK)
        draw.polygon([(5, 34), (60, 32), (60, 38), (55, 44), (8, 44), (5, 40)], fill=side)
        draw.polygon([(20, 19), (25, 13), (39, 13), (46, 20),
                      (43, 25), (19, 24)], fill="#476164", outline=INK)
        draw.line((32, 14, 32, 24), fill=INK, width=2)
        draw.line((23, 16, 32, 16, 41, 18), fill="#a1b8ac")
        draw.line((8, 31, 53, 29), fill=edge)
        draw.line((34, 25, 33, 39), fill="#425f5f")
        draw.line((27, 30, 30, 30), fill="#d1cdad")
        draw.line((40, 29, 43, 29), fill="#d1cdad")
        draw.rectangle((57, 27, 60, 31), fill="#ffe6a8")
        draw.rectangle((4, 29, 7, 33), fill="#d97868")
        for x in (14, 50):
            wheel(draw, x, 43, 6, frame)
        return
    front = direction == 1
    draw.ellipse((12, 41, 52, 53), fill="#253a3569")
    for x in (15, 43):
        draw.rounded_rectangle((x, 26, x + 6, 49), radius=2, fill=RUBBER, outline=INK)
    draw.polygon([(14, 45), (13, 31), (18, 18), (20, 9), (43, 9),
                  (47, 19), (51, 32), (50, 46), (46, 50), (18, 50)], fill=body, outline=INK)
    y = 22 if front else 32
    draw.rounded_rectangle((18, y, 46, y + 9), radius=3, fill="#465f63", outline=INK)
    draw.line((21, y + 2, 41, y + 2), fill="#a1b8ac")
    draw.rounded_rectangle((22, 11, 42, 19), radius=3, fill=edge, outline="#657970")
    draw.line((16, 35, 17, 43), fill=edge)
    draw.line((47, 35, 47, 43), fill=edge)
    draw.rectangle((17, 43, 47, 48), fill=side)
    for x in (17, 42):
        draw.rectangle((x, 42, x + 5, 45), fill="#ffdf99" if front else "#ce705f")
    draw.rectangle((29, 46, 35, 48), fill="#e9dbc0")


def vendor(draw, frame, direction):
    if direction == 0:
        draw.ellipse((5, 43, 59, 52), fill="#253a3569")
        wheel(draw, 33, 44, 6, frame)
        wheel(draw, 51, 44, 6, frame)
        y = 12 + (frame % 3 == 1)
        walk = (0, 2, 3, 0, -2, -3)[frame]
        draw.line((12, 32, 10 + walk, 47), fill=INK, width=4)
        draw.line((15, 32, 16 - walk, 46), fill="#556268", width=4)
        person(draw, 14, y, "#ac8587", True, "#d4b47b", frame)
        draw.line((19, 25, 22, 32, 31, 32), fill=SKIN, width=2)
        box = (29, 17, 56, 40)
    else:
        draw.ellipse((15, 43, 49, 52), fill="#253a3569")
        for x in (19, 45):
            wheel(draw, x, 44, 5, frame)
        person(draw, 32, 6 if direction == 1 else 19, "#ac8587", direction == 1, "#d4b47b", frame)
        box = (19, 20 if direction == 1 else 9, 46, 42 if direction == 1 else 31)
    x, y, right, bottom = box
    draw.rectangle(box, fill="#9aafb0", outline=INK)
    draw.rectangle((x + 2, y + 2, right - 2, bottom - 7), fill="#5c797d", outline="#bfd1c2")
    for offset in (4, 10, 16):
        draw.rounded_rectangle((x + offset, bottom - 15, x + offset + 5, bottom - 10),
                               radius=2, fill="#d7a65f", outline="#9c6447")
    draw.line((x + 4, y + 5, x + 7, y + 3), fill="#d8ddd1")
    draw.rectangle((x + 1, bottom - 7, right - 1, bottom - 1), fill="#aa735a")
    draw.line((x + 2, bottom - 5, right - 2, bottom - 5), fill="#d0a078")
    draw.polygon([(x - 2, y), (x + 1, y - 6), (right - 1, y - 6),
                  (right + 2, y)], fill="#8a5e53", outline=INK)
    for offset in (6, 14, 22):
        draw.line((x + offset, y - 5, x + offset, y - 1), fill="#cfaa76", width=3)


def write_vehicles():
    atlas = Image.new("RGBA", (CELL[0] * 6, CELL[1] * 12))
    for kind in range(4):
        for direction in range(3):
            for frame in range(6):
                tile = Image.new("RGBA", CELL)
                draw = ImageDraw.Draw(tile)
                if kind < 2:
                    bike(draw, frame, direction, kind == 1)
                elif kind == 2:
                    car(draw, frame, direction)
                else:
                    vendor(draw, frame, direction)
                atlas.paste(tile, (frame * CELL[0], (kind * 3 + direction) * CELL[1]))
    atlas.save(ASSETS / "characters" / "town_traffic.png")


def write_notices():
    atlas = Image.new("RGBA", (58 * 3, 33))
    rng = Random(47)
    for index, (paper, trim) in enumerate((("#d6ccb0", "#a36c53"), ("#bdc1a3", "#6c8b7d"), ("#dbc291", "#9e7054"))):
        tile = Image.new("RGBA", (58, 33))
        draw = ImageDraw.Draw(tile)
        draw.polygon([(1, 6), (55, 5), (56, 25), (54, 28), (8, 29), (0, 27)],
                     fill="#65574f96")
        draw.polygon([(2, 5), (55, 4), (55, 24), (52, 27), (6, 27), (2, 25)],
                     fill=paper, outline="#8b8068")
        draw.line((5, 7, 49, 6), fill=trim)
        draw.line((8, 24, 47, 24), fill=trim)
        draw.polygon([(51, 27), (51, 23), (55, 24)], fill="#f0dcb2")
        draw.line((1, 9, 4, 3, 9, 3, 6, 7), fill="#d7caa393", width=2)
        for _ in range(17):
            x, y = rng.randrange(6, 52), rng.randrange(8, 25)
            draw.point((x, y), fill=trim + "54")
        atlas.paste(tile, (index * 58, 0))
    atlas.save(ASSETS / "tilesets" / "wall_notices.png")


def write_hud_icons():
    atlas = Image.new("RGBA", (60, 12))
    symbols = [Image.new("RGBA", (12, 12)) for _ in range(5)]
    ink, gold, pale = "#233437", "#ecbe73", "#fff0c6"
    sun, moon, rain, wallet, energy = map(ImageDraw.Draw, symbols)
    sun.ellipse((3, 3, 8, 8), fill=gold)
    for start, end in (((5, 0), (5, 1)), ((5, 10), (5, 11)), ((0, 5), (1, 5)), ((10, 5), (11, 5)),
                       ((1, 1), (2, 2)), ((9, 2), (10, 1)), ((9, 9), (10, 10)), ((1, 10), (2, 9))):
        sun.line((start, end), gold)
    moon.polygon([(6, 1), (3, 2), (1, 5), (2, 8), (4, 10), (8, 10),
                  (10, 8), (7, 8), (5, 6), (5, 3)], fill="#e6dda8")
    moon.point((9, 3), fill="#b9d6c9")
    rain.polygon([(1, 5), (2, 3), (4, 3), (5, 1), (8, 2), (10, 4),
                  (11, 5), (10, 7), (2, 7)], fill="#b8d4d4")
    for x in (2, 5, 8):
        rain.line((x + 1, 8, x, 10), "#84c5cc")
    wallet.rounded_rectangle((1, 3, 10, 10), radius=2, fill=gold, outline="#997457")
    wallet.line((2, 3, 8, 1), pale, width=1)
    wallet.rectangle((7, 5, 11, 8), fill=pale, outline="#ad875e")
    wallet.point((8, 6), fill=ink)
    energy.polygon([(6, 0), (2, 6), (5, 6), (4, 11), (10, 4), (7, 4), (8, 0)], fill="#c5df9f")
    for x, icon in enumerate(symbols):
        atlas.paste(icon, (x * 12, 0))
    atlas.save(ASSETS / "ui" / "hud_icons.png")


if __name__ == "__main__":
    write_vehicles()
    write_notices()
    write_hud_icons()
