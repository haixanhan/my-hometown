"""Draw the native-resolution interiors used by the Phase 6 room scenes."""

from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "interiors"
INK = "#30373a"
SHADOW = "#514940"
WOOD = "#a77750"
LIGHT_WOOD = "#d4a470"


def room(width, height, shop):
    image = Image.new("RGB", (width, height), "#252729")
    draw = ImageDraw.Draw(image)
    left, top, right, bottom = 20, 48, width - 20, height - 24
    draw.rectangle((12, 21, width - 13, bottom + 8), fill=INK)
    draw.rectangle((16, 25, width - 17, bottom + 4), fill="#796d5c")
    draw.rectangle((left, 16, right - 1, top), fill="#90a299" if shop else "#d5b68d")
    draw.rectangle((left, 35, right - 1, top), fill="#647f78" if shop else "#ae8464")
    draw.line((left, 18, right - 1, 18), fill="#efe0bd", width=2)
    draw.line((left, 45, right - 1, 45), fill=SHADOW, width=3)
    colors = ("#c9c0a3", "#a9b7a4") if shop else ("#c9af8d", "#b9a184")
    for y in range(top, bottom, 16):
        for x in range(left, right, 16):
            end_x, end_y = min(x + 15, right - 1), min(y + 15, bottom - 1)
            draw.rectangle((x, y, end_x, end_y), fill=colors[((x - left) // 16 + (y - top) // 16) % 2])
            draw.line((x, end_y, end_x, end_y), fill="#918c78")
            draw.line((end_x, y, end_x, end_y), fill="#918c78")
            draw.point((x + 3, y + 5), fill="#ddd2b2")
    draw.line((left, top, left, bottom), fill=SHADOW, width=4)
    draw.line((right - 1, top, right - 1, bottom), fill=SHADOW, width=4)
    draw.line((left, bottom, right, bottom), fill=SHADOW, width=5)
    center = width // 2
    draw.rectangle((center - 23, bottom - 2, center + 23, bottom + 9), fill="#635849")
    draw.rectangle((center - 20, bottom - 2, center + 20, bottom + 4), fill="#c6a779")
    draw.line((center - 19, bottom - 1, center + 19, bottom - 1), fill="#e6d1a2")
    draw.polygon([(center - 6, bottom + 1), (center + 6, bottom + 1), (center, bottom + 6)], fill="#ede0bb")
    return image, draw


def cabinet(draw, rect, color=WOOD):
    x, y, right, bottom = rect
    draw.rectangle((x + 3, y + 4, right + 3, bottom + 4), fill="#9a8975")
    draw.rectangle(rect, fill=INK)
    draw.rectangle((x + 2, y + 2, right - 2, bottom - 3), fill=color)
    draw.line((x + 2, y + 3, right - 2, y + 3), fill=LIGHT_WOOD, width=2)
    draw.line((x + 2, bottom - 5, right - 2, bottom - 5), fill=SHADOW, width=3)


def window(draw, x, y, width):
    draw.rectangle((x, y, x + width, y + 24), fill=INK)
    draw.rectangle((x + 3, y + 3, x + width - 3, y + 20), fill="#acc4b2")
    draw.rectangle((x + 4, y + 15, x + width - 4, y + 20), fill="#708e73")
    draw.line((x + width // 2, y + 3, x + width // 2, y + 20), fill=SHADOW, width=2)
    draw.line((x + 3, y + 11, x + width - 3, y + 11), fill="#dcdfb8")
    for end in (x + 5, x + width - 9):
        draw.rectangle((end, y + 1, end + 4, y + 22), fill="#9f6a57")


def mat(draw, rect, border, center):
    x, y, right, bottom = rect
    draw.rectangle(rect, fill=border)
    draw.rectangle((x + 3, y + 3, right - 3, bottom - 3), fill=center)
    for row in range(y + 5, bottom - 3, 4):
        draw.line((x + 4, row, right - 4, row), fill=border)


def ceiling_light(draw, x, y, width):
    draw.rounded_rectangle((x, y, x + width, y + 5), radius=2, fill="#9c987d", outline=INK)
    draw.line((x + 3, y + 2, x + width - 3, y + 2), fill="#fff6cf", width=2)


def home():
    image, draw = room(384, 240, False)
    ceiling_light(draw, 100, 23, 25)
    window(draw, 133, 20, 90)
    draw.rectangle((249, 21, 267, 42), fill="#805a43")
    draw.rectangle((251, 23, 265, 39), fill="#f0d6ab")
    draw.polygon([(254, 37), (258, 29), (262, 37)], fill="#ad5a46")
    mat(draw, (120, 94, 246, 161), "#956355", "#ceb086")
    cabinet(draw, (34, 54, 97, 111))
    draw.rectangle((38, 59, 93, 105), fill="#688786")
    draw.rectangle((40, 59, 91, 72), fill="#e2d8b5")
    draw.rectangle((44, 61, 64, 69), fill="#f6ead0")
    draw.rectangle((69, 61, 87, 69), fill="#eee2bf")
    for row in range(78, 104, 7):
        draw.line((39, row, 93, row), fill="#9fb5aa", width=2)
    cabinet(draw, (278, 47, 343, 85))
    draw.line((310, 52, 310, 80), fill=SHADOW, width=2)
    draw.line((303, 62, 303, 69), fill="#edc474", width=2)
    draw.line((317, 62, 317, 69), fill="#edc474", width=2)
    cabinet(draw, (151, 106, 217, 133))
    draw.ellipse((168, 111, 200, 127), fill="#7f5d43")
    draw.ellipse((179, 110, 193, 123), fill="#a1a275")
    draw.rectangle((182, 109, 190, 113), fill="#cede9a")
    for x in (171, 199):
        draw.ellipse((x, 116, x + 5, 121), fill="#eee1b6")
    cabinet(draw, (34, 148, 91, 180), "#7f9991")
    draw.rounded_rectangle((45, 150, 67, 166), radius=4, fill="#ded6bd", outline=INK)
    draw.rectangle((49, 152, 63, 154), fill=SHADOW)
    draw.point((57, 164), fill="#b1503a")
    cabinet(draw, (293, 122, 342, 145))
    draw.ellipse((300, 113, 319, 131), fill="#b4bfa6", outline=INK)
    draw.line((309, 115, 309, 134), fill="#597e72", width=2)
    draw.line((302, 122, 317, 122), fill="#597e72", width=2)
    mat(draw, (170, 196, 213, 211), "#945e4f", "#ba956d")
    return image


def shop():
    image, draw = room(448, 256, True)
    ceiling_light(draw, 167, 25, 40)
    window(draw, 227, 20, 75)
    draw.ellipse((335, 22, 352, 39), fill="#e1d2a6", outline=INK)
    draw.line((344, 30, 344, 25), fill=INK)
    draw.line((344, 30, 348, 32), fill=INK)
    cabinet(draw, (32, 49, 191, 92))
    palette = ("#ad684a", "#c9a54a", "#708b70", "#92ad9f", "#c48057", "#ded3aa")
    rng = Random(36)
    for row in (53, 72):
        draw.rectangle((37, row, 186, row + 14), fill="#5b5747")
        for x in range(40, 183, 8):
            color = rng.choice(palette)
            draw.rectangle((x, row + 2, x + 4, row + 11), fill=color)
            draw.line((x, row + 5, x + 4, row + 5), fill="#ded3aa")
        draw.line((36, row + 13, 186, row + 13), fill=LIGHT_WOOD, width=2)
    cabinet(draw, (34, 115, 79, 163), "#d4d8bb")
    draw.rectangle((39, 119, 74, 150), fill="#587d79", outline=INK)
    draw.line((56, 120, 56, 150), fill="#d8deca", width=2)
    for x in (43, 48, 63, 68):
        for y in (124, 136):
            draw.rectangle((x, y, x + 3, y + 7), fill=rng.choice(palette))
    cabinet(draw, (119, 119, 186, 157))
    for row in (123, 137):
        for x in range(124, 179, 9):
            draw.rectangle((x, row, x + 5, row + 8), fill=rng.choice(palette), outline=SHADOW)
    cabinet(draw, (306, 98, 401, 139), "#ad8257")
    draw.rectangle((317, 102, 338, 116), fill="#556f68", outline=INK)
    draw.rectangle((320, 104, 335, 108), fill="#c8d7ac")
    draw.rectangle((349, 103, 383, 114), fill="#c6c09e", outline=INK)
    draw.ellipse((356, 101, 378, 108), fill="#dddfc6", outline=SHADOW)
    cabinet(draw, (392, 148, 423, 193), "#825747")
    for y in (153, 164, 175):
        for x in (397, 405, 413):
            draw.rectangle((x, y, x + 4, y + 7), fill=rng.choice(palette))
    mat(draw, (200, 212, 247, 227), "#5f7d72", "#b4b79c")
    return image


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    home().save(OUTPUT / "player_house.png")
    shop().save(OUTPUT / "co_hoa_shop.png")
