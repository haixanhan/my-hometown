"""Create the ambient pixel sprites, aligned to 48 by 32 cells."""

from pathlib import Path

from PIL import Image, ImageDraw

CELL = (48, 32)
INK = "#29353b"


def bird(draw, frame, perched):
    if perched:
        draw.ellipse((17, 18, 28, 25), fill="#a58062", outline=INK)
        draw.polygon([(18, 21), (13, 19), (17, 24)], fill="#64594b")
        draw.line((22, 25, 21, 27, 19, 27), fill="#b67455")
        draw.line((25, 25, 25, 27, 27, 27), fill="#b67455")
        head = (24 + frame % 2, 16)
    else:
        lift = (-8, -4, 5, 8, 4, -4)[frame]
        draw.polygon([(16, 18), (10, 14), (13, 21), (23, 21)], fill="#55483f")
        draw.ellipse((16, 15, 31, 21), fill="#a58062", outline=INK)
        draw.polygon([(22, 18), (14, 16 + lift), (18, 14 + lift),
                      (25, 15), (28, 17)], fill="#725843", outline=INK)
        draw.line((18, 15 + lift, 23, 17), fill="#c99b74")
        head = (28, 14)
    x, y = head
    draw.ellipse((x, y, x + 6, y + 6), fill="#805d47", outline=INK)
    draw.line((x + 2, y + 4, x + 5, y + 4), fill="#e9ceaa")
    draw.point((x + 4, y + 2), fill=INK)
    draw.line((x + 6, y + 3, x + 8, y + 3), fill="#dca666")


def pet(draw, frame, cat, idle, quest_cat=False):
    dark, base, light = ("#594c58", "#9891a0", "#e6d4c1") if cat else (
        "#78543a", "#bf8750", "#f4d29b"
    )
    if quest_cat:
        dark, base, light = "#9c5f3b", "#cf9355", "#f5d7a6"
    bob = (0, 1, 0, -1, -1, 0)[frame] if not idle else 0
    draw.ellipse((9, 26, 36, 29), fill=(43, 48, 43, 80))
    tail = (0, -2, -1, 1, 2, 1)[frame]
    draw.line((16, 20 + bob, 10, 17 + tail, 9, 12 + tail),
              fill=INK, width=4)
    draw.line((16, 20 + bob, 10, 17 + tail, 9, 12 + tail),
              fill=base, width=2)
    legs = (27, 30) if idle else (15, 19, 26, 29)
    for index, x in enumerate(legs):
        swing = (0, 2, 3, 0, -2, -3)[(frame + index * 2) % 6] if not idle else 0
        draw.line((x, 22 + bob, x + swing, 27), fill=dark, width=3)
        draw.point((x + swing + 1, 27), fill=light)
    if idle:
        draw.ellipse((13, 17, 28, 27), fill=base, outline=INK)
        draw.polygon([(19, 24), (24, 14), (32, 15), (33, 22), (28, 25)],
                     fill=base, outline=INK)
        draw.line((16, 22, 19, 20, 22, 20), fill=light)
    else:
        draw.ellipse((12, 15 + bob, 32, 24 + bob), fill=base, outline=INK)
        draw.line((16, 17 + bob, 24, 17 + bob), fill=light)
    draw.ellipse((26, 12 + bob, 37, 22 + bob), fill=base, outline=INK)
    if cat:
        for x in (27, 33):
            draw.polygon([(x, 16 + bob), (x + 1, 9 + bob), (x + 4, 14 + bob)],
                         fill=dark, outline=INK)
        for x in (17, 21, 25):
            draw.line((x, 16 + bob, x + 1, 19 + bob), fill=dark)
        draw.line((35, 20 + bob, 40, 21 + bob), fill=light)
    else:
        draw.ellipse((26, 13 + bob, 30, 20 + bob), fill=dark, outline=INK)
        draw.rectangle((29, 20 + bob, 31, 22 + bob), fill="#aa5146")
    draw.ellipse((33, 17 + bob, 39, 21 + bob), fill=light, outline=INK)
    draw.point((34, 16 + bob), fill=INK)
    if quest_cat:
        draw.line((29, 21 + bob, 30, 23 + bob, 32, 22 + bob), fill="#6d9b92")
        draw.point((31, 23 + bob), fill="#f5c970")


def scooter(draw, frame):
    draw.ellipse((3, 26, 44, 30), fill=(43, 48, 43, 80))
    for x in (10, 36):
        draw.ellipse((x - 5, 20, x + 5, 30), fill=INK)
        draw.ellipse((x - 3, 22, x + 3, 28), fill="#929993")
        dx, dy = ((0, 2), (2, 1), (2, -1), (0, -2), (-2, -1), (-2, 1))[frame]
        draw.line((x, 25, x + dx, 25 + dy), fill="#dee0ca")
    draw.polygon([(6, 18), (20, 18), (26, 23), (32, 15), (39, 16),
                  (43, 22), (36, 24), (11, 25), (5, 22)],
                 fill="#ad5549", outline=INK)
    draw.line((7, 19, 17, 19, 24, 23), fill="#db9676")
    draw.line((32, 18, 36, 25), fill="#bbc6bd", width=2)
    draw.rectangle((11, 16, 23, 18), fill=INK)
    draw.line((41, 19, 43, 19), fill="#ffe1a9", width=2)
    draw.line((5, 20, 7, 20), fill="#e88d6b", width=2)
    draw.line((32, 16, 30, 10, 34, 7), fill=INK)
    draw.line((33, 7, 36, 7), fill="#b8c8bc")
    draw.line((20, 17, 25, 19, 29, 23), fill="#3e5663", width=5)
    draw.line((28, 23, 32, 23), fill="#484044", width=2)
    draw.polygon([(17, 16), (18, 10), (25, 9), (27, 16), (22, 19)],
                 fill="#dabb75", outline=INK)
    draw.line((24, 12, 28, 15, 33, 12), fill="#8d654f", width=3)
    draw.point((33, 12), fill="#e5b687")
    draw.ellipse((21, 2, 31, 11), fill="#56857d", outline=INK)
    draw.line((24, 3, 28, 3), fill="#a0c0a4")
    draw.line((27, 7, 31, 7), fill="#313e47")


def scooter_vertical(draw, frame, front):
    draw.ellipse((13, 25, 34, 31), fill=(43, 48, 43, 80))
    draw.rounded_rectangle((20, 17, 27, 30), radius=2, fill=INK)
    draw.line((22 + frame % 2, 26, 22 + frame % 2, 29), fill="#737974")
    draw.polygon([(17, 16), (21, 13), (27, 13), (31, 17), (29, 24),
                  (27, 26), (20, 26), (18, 23)], fill="#ad5549", outline=INK)
    draw.line((19, 19, 20, 23, 25, 23), fill="#db9676")
    draw.line((16, 15, 14, 11, 12, 10), fill=INK, width=2)
    draw.line((31, 15, 33, 11, 35, 10), fill=INK, width=2)
    draw.rectangle((11, 9, 14, 10), fill="#b8c8bc")
    draw.rectangle((33, 9, 36, 10), fill="#b8c8bc")
    draw.polygon([(19, 9), (28, 9), (31, 15), (27, 17), (20, 17), (16, 15)],
                 fill="#dabb75", outline=INK)
    draw.line((18, 14, 29, 14), fill="#8d654f")
    draw.ellipse((19, 2, 28, 11), fill="#56857d", outline=INK)
    draw.line((21, 3, 25, 3), fill="#a0c0a4")
    if front:
        draw.rectangle((20, 8, 27, 10), fill="#394f55")
        draw.rectangle((20, 18, 27, 20), fill="#ffe1a9")
        draw.point((20, 21), fill="#d9955a")
        draw.point((27, 21), fill="#d9955a")
    else:
        draw.line((22, 12, 26, 12), fill="#a48c5e")
        draw.rectangle((20, 21, 27, 23), fill="#e88d6b")
        draw.line((21, 25, 26, 25), fill="#e1d8ba")


def write_quest_cat_atlas(target):
    atlas = Image.new("RGBA", (CELL[0] * 6, CELL[1] * 2))
    for frame in range(6):
        for row in range(2):
            tile = Image.new("RGBA", CELL)
            pet(ImageDraw.Draw(tile), frame, cat=True, idle=(row == 1), quest_cat=True)
            atlas.paste(tile, (frame * CELL[0], row * CELL[1]))
    atlas.save(target)


def write_street_life_atlas(target):
    atlas = Image.new("RGBA", (CELL[0] * 6, CELL[1] * 9))
    for frame in range(6):
        for row in range(9):
            tile = Image.new("RGBA", CELL)
            draw = ImageDraw.Draw(tile)
            if row < 2:
                bird(draw, frame, row == 1)
            elif row < 6:
                pet(draw, frame, row >= 4, row % 2 == 1)
            elif row == 6:
                scooter(draw, frame)
            else:
                scooter_vertical(draw, frame, front=row == 7)
            atlas.paste(tile, (frame * CELL[0], row * CELL[1]))
    atlas.save(target, format="PNG")


def livestock(draw, frame, buffalo, resting):
    hide, shade, highlight = ("#646d76", "#424b54", "#8a9297") if buffalo else ("#bd8b5d", "#805944", "#deb883")
    rise = -1 if not resting and frame % 3 == 1 else 0
    step = 0 if resting else (0, 2, 4, 0, -2, -4)[frame]
    draw.ellipse((6, 35, 57, 44), fill=(43, 55, 48, 104))
    for index, x in enumerate((17, 22, 36, 42)):
        stride = step * (1 if index in (0, 3) else -1)
        draw.line((x, 26, x + stride, 38 - (abs(step) // 2 if index % 2 else 0)), fill=INK, width=5)
        draw.line((x, 27, x + stride, 36), fill=shade if index % 2 else hide, width=3)
        draw.line((x + stride - 2, 39, x + stride + 2, 39), fill=INK)
    angle = (0, -2, -3, -1, 1, 2)[frame]
    draw.line((12, 20 + rise, 8, 25, 8 + angle, 31), fill=INK, width=2)
    draw.line((8 + angle, 29, 7 + angle, 33), fill=shade, width=3)
    draw.polygon([(9, 25 + rise), (12, 15 + rise), (22, 11 + rise), (36, 12 + rise),
                  (43, 16 + rise), (48, 25 + rise), (42, 31 + rise), (19, 32 + rise)],
                 fill=hide, outline=INK)
    draw.polygon([(11, 24 + rise), (16, 25 + rise), (27, 27 + rise), (39, 26 + rise),
                  (44, 24 + rise), (42, 30 + rise), (19, 31 + rise)], fill=shade)
    draw.line((15, 17 + rise, 23, 14 + rise, 35, 15 + rise), fill=highlight, width=2)
    draw.line((16, 22 + rise, 24, 20 + rise), fill=highlight)
    if not buffalo:
        draw.polygon([(23, 13 + rise), (31, 13 + rise), (34, 20 + rise),
                      (30, 26 + rise), (23, 22 + rise)], fill="#d7ae79")
        draw.line((28, 29 + rise, 33, 29 + rise), fill="#e2bb8b")
    graze = (5, 7, 8, 7, 6, 5)[frame] if resting else 0
    head_y = 17 + rise + graze
    draw.polygon([(38, 17 + rise), (44, head_y - 3), (50, head_y - 1),
                  (57, head_y + 8), (57, head_y + 13), (48, head_y + 14), (42, head_y + 9)],
                 fill=hide, outline=INK)
    draw.polygon([(49, head_y + 8), (57, head_y + 8), (58, head_y + 12),
                  (55, head_y + 15), (48, head_y + 14)], fill="#7e8587" if buffalo else "#b3836e", outline=INK)
    draw.point((54, head_y + 11), fill=INK)
    draw.point((49, head_y + (4 if frame < 5 else 5)), fill="#222c2e")
    draw.point((50, head_y + 3), fill="#e6d7b7")
    draw.polygon([(46, head_y + 1), (39, head_y - 3), (37, head_y), (43, head_y + 4)],
                 fill=shade, outline=INK)
    horn = [(44, head_y - 2), (38, head_y - 7), (34, head_y - 7), (30, head_y - 4)] if buffalo else [
        (46, head_y - 2), (44, head_y - 7), (41, head_y - 8)]
    draw.line(horn, fill=INK, width=4)
    draw.line(horn, fill="#c7bd9d", width=2)
    other = [(50, head_y), (55, head_y - 4), (61, head_y - 8), (63, head_y - 5)] if buffalo else [
        (50, head_y), (53, head_y - 4), (53, head_y - 7)]
    draw.line(other, fill="#d8c7a5", width=2)


def write_livestock_atlas(target):
    width, height = 64, 48
    atlas = Image.new("RGBA", (width * 6, height * 4))
    for row in range(4):
        for frame in range(6):
            tile = Image.new("RGBA", (width, height))
            livestock(ImageDraw.Draw(tile), frame, buffalo=(row < 2), resting=(row % 2 == 1))
            atlas.paste(tile, (frame * width, row * height))
    atlas.save(target)


def main():
    target = Path(__file__).resolve().parents[1] / "assets" / "characters" / "street_life.png"
    write_street_life_atlas(target)
    write_quest_cat_atlas(target.with_name("lost_cat.png"))
    write_livestock_atlas(target.with_name("suburb_livestock.png"))


if __name__ == "__main__":
    main()
