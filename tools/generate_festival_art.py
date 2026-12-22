"""Original native-pixel festival sprites. Run from the repository with python -B.
All shapes below are authored on the target grid. No input bitmaps or reference crops.
"""
import json
from math import cos, sin, pi, tau
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/festival"
DOC = ROOT / "docs/screenshots/mid_autumn"
ART = {}
PIVOTS = {}
INK, BROWN, WOOD, BAMBOO, STRAW = "#291e2c", "#68423f", "#a46849", "#db9652", "#f3d391"
WINE, RED, HOT, PEACH = "#792e42", "#c44838", "#ef5737", "#ff9056"
GOLD, HONEY, CREAM, WHITE = "#f8af39", "#ffdf91", "#fff0c2", "#fff9e4"
PINE, JADE, MINT, ICE = "#183744", "#277275", "#71c5ac", "#ccf3cf"
LEAF, GRASS, LIME = "#365538", "#829443", "#dee576"
BLUE, SKY, PALE = "#4e5686", "#809bd4", "#b9c9ed"
ROSE, PINK = "#b64266", "#ff9b9a"
SHADOW = (33, 20, 44, 108)


class Pixel:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h))
        self.d = ImageDraw.Draw(self.im)
        self.box = self.d.rectangle
        self.oval = self.d.ellipse
        self.poly = self.d.polygon
        self.line = self.d.line
        self.dot = self.d.point

    def place(self, key, x, y):
        self.im.alpha_composite(ART[key], (x, y))

    def save(self, key, foot=None):
        assert key not in ART and self.im.getbbox()
        ART[key] = self.im
        PIVOTS[key] = (self.im.width // 2, self.im.height if foot is None else foot)


def tassel(p, x, y, length=5):
    p.line((x, y, x, y+length), WINE, 3)
    p.line((x-1, y+1, x-1, y+length-1), HOT)
    p.line((x, y, x, y+length), RED)
    p.line((x-1, y+1, x+1, y+1), GOLD)
    p.dot((x, y), CREAM)


def star(p, x, y, radius):
    tips = [(x+round(cos(i*tau/5-pi/2)*radius), y+round(sin(i*tau/5-pi/2)*radius)) for i in range(5)]
    for i, a in enumerate(tips):
        p.line((a, tips[(i+2) % 5]), INK, 3)
    for i, a in enumerate(tips):
        b = tips[(i+2) % 5]
        p.poly([a, b, (x, y)], HOT if i % 2 else RED)
    for i, a in enumerate(tips):
        p.line((a, tips[(i+2) % 5]), GOLD if i % 2 else HONEY)
        p.dot(a, CREAM)
    p.oval((x-1, y-1, x+1, y+1), WHITE)


def lamps():
    for name, ramp in [("red", (WINE, RED, HOT, PEACH, HONEY)),
                       ("gold", (BROWN, "#bd5826", GOLD, HONEY, CREAM))]:
        p = Pixel(16, 22)
        p.box((5, 1, 10, 16), INK)
        p.line((6, 1, 9, 1), GOLD)
        p.oval((0, 2, 15, 15), INK)
        for i, c in enumerate(ramp):
            p.oval((1+i, 3 + (i >= 3), 14-i, 14 - i//2), c)
        for x in (4, 7, 11):
            lean = -1 if x < 7 else (1 if x > 7 else 0)
            p.line((x, 3, x+lean, 6, x+lean, 11, x, 14), ramp[1 if x != 7 else 2])
        p.line((5, 4, 9, 4), HONEY)
        p.line((2, 7, 3, 5), CREAM)
        p.line((5, 14, 10, 14), GOLD)
        tassel(p, 8, 16)
        p.save(name)
    p = Pixel(16, 16)
    star(p, 8, 8, 7)
    p.save("star")
    p = Pixel(20, 22)
    p.oval((0, 0, 19, 18), WINE, INK)
    p.oval((1, 1, 18, 17), RED, GOLD)
    p.oval((2, 2, 17, 16), JADE, CREAM)
    star(p, 10, 9, 7)
    tassel(p, 10, 17, 4)
    p.save("star_ring")
    p = Pixel(16, 16)
    p.poly([(1, 9), (0, 3), (5, 6), (8, 2), (11, 2), (10, 5),
            (14, 6), (15, 10), (11, 12), (12, 14), (8, 13), (5, 11), (0, 14)], HOT, INK)
    p.oval((4, 4, 15, 12), RED, WINE)
    p.oval((6, 5, 14, 11), PEACH)
    p.line((6, 10, 10, 11, 13, 10), HONEY)
    p.line((1, 5, 4, 8, 1, 12), GOLD)
    for x, y in [(5, 7), (7, 6), (7, 9), (9, 8)]:
        p.line((x, y-1, x+1, y, x, y+1), CREAM)
    p.oval((10, 5, 14, 9), CREAM, BROWN)
    p.box((12, 6, 13, 7), INK)
    p.dot((15, 10), HONEY)
    p.save("carp")
    p = Pixel(16, 16)
    for x, dx in [(6, -3), (10, 1)]:
        p.poly([(x, 8), (x+dx-1, 2), (x+dx, 0), (x+dx+2, 1), (x+3, 8)], CREAM, WINE)
        p.line((x+dx+1, 2, x+1, 6), PINK)
    p.oval((0, 9, 4, 13), WHITE, WINE)
    p.oval((2, 7, 11, 15), STRAW, WINE)
    p.oval((3, 8, 10, 13), CREAM)
    p.oval((6, 5, 15, 13), WHITE, WINE)
    p.line((7, 12, 11, 12), HONEY)
    p.line((12, 8, 12, 9), INK)
    p.line((9, 10, 10, 10), PINK)
    p.dot((15, 10), RED)
    p.line((7, 14, 13, 14), WINE)
    p.save("rabbit")
    p = Pixel(18, 24)
    p.poly([(0, 5), (8, 0), (17, 5), (15, 7), (15, 17), (8, 20), (2, 17), (2, 7)], WINE, INK)
    p.poly([(2, 5), (8, 1), (15, 5)], RED)
    p.line((2, 5, 8, 6, 15, 5), GOLD)
    for i, color in enumerate([GOLD, HONEY, CREAM, PEACH]):
        p.box((3+i*3, 7, 4+i*3, 16), color)
    # Horse and rider silhouette in the paper window.
    p.line((4, 11, 10, 12, 12, 9, 13, 10), BROWN, 2)
    p.line((5, 14, 7, 12, 11, 14), BROWN)
    p.line((8, 12, 7, 9, 9, 9), WINE)
    p.line((2, 17, 8, 18, 15, 17), GOLD)
    for x in (3, 9, 15):
        tassel(p, x, 19, 4)
    p.save("carousel")


def bamboo(p, x, y, h):
    p.box((x, y, x+4, y+h-1), INK)
    for i, col in enumerate((HONEY, BAMBOO, WOOD)):
        p.line((x+i+1, y+1, x+i+1, y+h-2), col)
    for a in range(y+6, y+h-1, 11):
        p.line((x, a, x+4, a), BROWN)
        p.line((x+1, a-1, x+3, a-1), STRAW)
        p.dot((x+2, a+2), WOOD)


def gate():
    p = Pixel(112, 84)
    for x in (7, 100):
        p.oval((x-5, 78, x+10, 83), SHADOW)
        bamboo(p, x, 7, 74)
        p.box((x-2, 72, x+6, 80), WINE, INK)
        p.line((x-1, 74, x+5, 74), GOLD)
        for y in (29, 49, 67):
            p.line((x-1, y, x+5, y+2), WINE, 3)
            p.line((x-1, y, x+4, y+1), HOT)
            p.dot((x+2, y+1), CREAM)
        side = 1 if x == 7 else -1
        p.line((x+2, 43, x+side*15, 24), INK, 5)
        p.line((x+2, 43, x+side*15, 24), BAMBOO, 3)
        p.line((x+2, 42, x+side*15, 23), HONEY)
    p.poly([(0, 8), (14, 10), (35, 7), (55, 1), (76, 7), (98, 10),
            (111, 8), (107, 18), (4, 18)], WINE, INK)
    for x in range(5, 107, 4):
        y = 4 + min(abs(x-55)//5, 7)
        p.line((x, y, x-2, 15), RED, 3)
        p.line((x-1, y, x-3, 14), PEACH)
        p.dot((x-1, y), HONEY)
    for i, c in enumerate((INK, STRAW, BAMBOO, WOOD, INK)):
        p.line((1, 14+i, 110, 14+i), c)
    for x in (4, 96):
        p.poly([(x, 22), (x+11, 22), (x+9, 55), (x+5, 51), (x+1, 56)], WINE, INK)
        p.line((x+3, 24, x+3, 51), HOT, 2)
        p.line((x+7, 24, x+7, 49), RED, 2)
        p.line((x+2, 27, x+9, 27), GOLD)
        for y in range(32, 49, 7):
            p.poly([(x+5, y-2), (x+7, y), (x+5, y+2), (x+3, y)], GOLD)
    p.save("gate", 81)
    p = Pixel(108, 22)
    for i, col in enumerate((INK, GOLD, BROWN, HONEY, WINE)):
        p.d.rounded_rectangle((i, i, 107-i, 21-i), 5-i, col)
    p.line((6, 4, 101, 4), RED)
    for x in (6, 101):
        p.poly([(x, 7), (x+2, 10), (x, 14), (x-2, 10)], GOLD)
        p.dot((x, 10), WHITE)
    p.save("plaque")
    for key, pair in [("sun", (HOT, GOLD)), ("leaf", (JADE, CREAM))]:
        p = Pixel(64, 17)
        for i in range(8):
            x = i*8
            y = round(5*sin((x+4)*pi/64))
            p.poly([(x, y), (x+7, y), (x+3, y+10)], pair[i % 2], INK)
            p.line((x+1, y+1, x+6, y+1), HONEY if key == "sun" else ICE)
            p.line((x+4, y+7, x+6, y+3), BROWN if key == "sun" else PINE)
        p.line([(x, round(5*sin(x*pi/63))) for x in range(64)], BROWN)
        p.save("flags_" + key)
    p = Pixel(96, 16)
    for j, color in [(1, INK), (0, WOOD)]:
        p.line([(x, j + round(9*sin(x*pi/95))) for x in range(96)], color)
    for x in range(8, 93, 10):
        y = round(9*sin(x*pi/95))
        p.line((x, y, x, y+3), INK)
        p.oval((x-1, y+2, x+1, y+5), GOLD)
        p.line((x, y+2, x, y+4), WHITE)
    p.save("bulbs")


def table(width, name, colors):
    p = Pixel(width, 28)
    p.oval((0, 21, width-1, 27), SHADOW)
    for x in [4, width-10]:
        p.box((x, 12, x+4, 24), BROWN, INK)
        p.line((x+1, 13, x+1, 22), BAMBOO)
        p.line((x, 22, x+3, 22), GOLD)
    p.poly([(4, 1), (width-5, 1), (width-1, 11), (width-2, 19),
            (width-5, 20), (width-8, 18), (6, 18), (3, 20), (0, 18), (0, 11)], colors[0], INK)
    p.poly([(5, 2), (width-6, 2), (width-2, 11), (2, 11)], colors[2])
    for x in (6, width-8):
        p.line((x, 3, x-2 if x == 6 else x+2, 11), HONEY)
    p.line((1, 11, width-2, 11), CREAM)
    for x in range(3, width-3, 5):
        p.line((x, 12, x, 17), colors[1], 3)
        p.dot((x-1, 12), colors[2])
        p.line((x-1, 14, x, 15, x+1, 14), GOLD)
    p.line((2, 17, width-3, 17), STRAW)
    p.save(name, 25)


def dishes():
    table(48, "banquet", [WINE, RED, PEACH])
    table(34, "tea_table", [PINE, JADE, MINT])
    # Low lacquer stands for the fruit and the pomelo sculpture.
    p = Pixel(30, 16)
    p.oval((0, 10, 29, 15), SHADOW)
    for x in [4, 21]:
        p.box((x, 6, x+4, 13), BROWN, INK)
        p.line((x+1, 7, x+1, 11), GOLD)
    p.poly([(3, 0), (26, 0), (29, 6), (27, 10), (2, 10), (0, 6)], WINE, INK)
    p.line((3, 1, 26, 1), PEACH)
    p.line((2, 6, 27, 6), STRAW)
    p.line((4, 8, 25, 8), RED)
    for x in [4, 14, 24]:
        p.dot((x, 8), HONEY)
    p.save("stand", 14)
    p = Pixel(18, 24)
    p.oval((0, 19, 17, 23), SHADOW)
    for x in (3, 12):
        p.box((x, 1, x+2, 20), WOOD, INK)
        p.dot((x+1, 2), HONEY)
    p.box((2, 2, 15, 8), JADE, PINE)
    p.line((3, 3, 14, 3), MINT)
    p.line((5, 5, 12, 5), GOLD)
    p.poly([(3, 10), (14, 10), (17, 16), (0, 16)], JADE, INK)
    p.line((3, 11, 13, 11), MINT)
    p.line((2, 14, 15, 14), ICE)
    p.save("chair", 21)
    p = Pixel(36, 18)
    p.oval((0, 11, 35, 17), SHADOW)
    p.d.rounded_rectangle((0, 0, 35, 14), 5, BROWN, INK)
    p.d.rounded_rectangle((1, 1, 34, 12), 4, BAMBOO, STRAW)
    for x in range(6, 31, 5):
        p.line((x, 1, x, 12), BROWN)
        for y in (2, 7):
            p.line((x+1, y, x+4, y), BROWN)
            p.dot((x+2, y+1), CREAM)
            p.dot((x+3, y+3), WINE)
    for x in [3, 32]:
        p.oval((x-2, 3, x+2, 10), WOOD)
        p.oval((x-1, 4, x+1, 7), PALE, INK)
    p.save("board", 15)
    for name, skin, rim, filling in [("baked", BAMBOO, WOOD, GOLD), ("snow", WHITE, STRAW, CREAM)]:
        p = Pixel(14, 12)
        p.d.rounded_rectangle((0, 1, 13, 11), 4, rim, INK)
        for x in range(2, 13, 3):
            p.line((x, 7, x, 10), BROWN if name == "baked" else WOOD)
        p.d.rounded_rectangle((0, 0, 13, 8), 4, skin, BROWN)
        for x, y in [(4, 3), (6, 2), (9, 3), (4, 5), (7, 6), (9, 5)]:
            p.line((x, y, x+1, y), rim)
        p.line((6, 4, 7, 4), filling)
        p.line((3, 1, 8, 1), CREAM)
        p.save(name)
    p = Pixel(36, 20)
    p.d.rounded_rectangle((0, 5, 35, 19), 5, BROWN, INK)
    p.d.rounded_rectangle((1, 6, 34, 16), 4, LEAF, GOLD)
    p.place("snow", 17, 2)
    p.place("baked", 4, 4)
    p.line((4, 17, 31, 17), BAMBOO)
    p.save("tray")
    p = Pixel(16, 14)
    p.oval((0, 5, 15, 13), JADE, PINE)
    p.oval((0, 4, 15, 11), WHITE, PINE)
    p.poly([(1, 8), (5, 5), (14, 6), (10, 10), (5, 9)], GRASS, LEAF)
    p.oval((3, 1, 12, 8), GOLD, WOOD)
    p.oval((4, 1, 11, 6), CREAM)
    p.dot([(4, 5), (6, 4), (8, 5), (9, 2), (10, 4), (5, 2)], BAMBOO)
    p.dot([(7, 3), (9, 4), (6, 6)], WHITE)
    p.save("rice")
    p = Pixel(14, 16)
    p.oval((1, 7, 12, 15), JADE, PINE)
    p.oval((1, 5, 12, 11), HONEY, WHITE)
    p.oval((2, 6, 11, 10), WOOD)
    p.dot([(4, 7), (6, 8), (8, 7), (9, 9), (4, 9)], CREAM)
    p.line((3, 11, 4, 13, 7, 13), MINT)
    p.line((9, 7, 12, 1), PINE, 2)
    p.line((10, 6, 13, 1), PALE)
    p.save("sweet_soup")
    p = Pixel(22, 16)
    p.oval((13, 4, 21, 12), INK)
    p.oval((14, 5, 20, 11), GOLD)
    p.oval((15, 6, 19, 10), (0, 0, 0, 0))
    p.poly([(8, 8), (0, 4), (2, 9), (7, 13)], MINT, PINE)
    p.oval((4, 3, 17, 15), JADE, INK)
    p.oval((5, 4, 14, 12), MINT)
    p.oval((6, 5, 10, 9), ICE)
    p.oval((5, 2, 16, 6), JADE, PINE)
    p.line((7, 3, 13, 3), HONEY)
    p.oval((9, 0, 12, 3), GOLD, BROWN)
    p.line((7, 12, 10, 13, 15, 11), HONEY)
    p.line((11, 9, 13, 10, 15, 8), JADE)
    p.save("teapot")
    p = Pixel(12, 10)
    p.oval((0, 4, 11, 9), ICE, PINE)
    p.oval((2, 1, 9, 7), WHITE, JADE)
    p.oval((2, 0, 9, 4), WOOD, WHITE)
    p.line((4, 2, 6, 2), GOLD)
    p.save("teacup")
    p = Pixel(34, 26)
    p.oval((2, 15, 31, 25), BAMBOO, BROWN)
    p.oval((0, 13, 33, 22), LEAF, GOLD)
    for x, y, r, dark, light in [(13, 1, 7, LEAF, GRASS), (20, 7, 5, WINE, HOT),
                                 (5, 10, 5, WOOD, GOLD), (15, 11, 4, RED, PEACH),
                                 (23, 15, 3, BLUE, PALE), (27, 12, 3, BLUE, SKY),
                                 (25, 10, 3, BLUE, PALE), (9, 15, 3, WINE, HOT)]:
        p.oval((x-r, y, x+r, y+2*r), dark, INK)
        p.oval((x-r+1, y+1, x+r-2, y+2*r-2), light)
        p.line((x-r+2, y+2, x-r+3, y+2), CREAM)
    for x, y in [(16, 4), (23, 6), (9, 10)]:
        p.poly([(x, y), (x+3, y-4), (x+8, y-4), (x+5, y-1)], GRASS, LEAF)
        p.dot((x+4, y-3), LIME)
    for x in range(12, 22, 3):
        p.line((x, 17, x+3, 20, x+5, 20), GOLD, 2)
        p.line((x, 17, x+2, 19), CREAM)
    p.line((6, 22, 16, 24, 26, 22), HONEY)
    p.save("fruit")
    p = Pixel(28, 24)
    p.oval((0, 18, 27, 23), LEAF, PINE)
    for x, y, r in [(23, 8, 4), (18, 13, 7), (13, 12, 7), (7, 17, 4), (18, 18, 3),
                    (8, 9, 8), (3, 6, 3), (14, 6, 4), (7, 12, 5)]:
        p.oval((x-r, y-r, x+r, y+r), STRAW, BROWN)
        p.oval((x-r+1, y-r+1, x+r-1, y+r-2), CREAM)
        for dx in range(1-r, r, 2):
            for dy in range(1-r, r, 3):
                if dx*dx+dy*dy < r*r-2:
                    p.line((x+dx, y+dy, x+dx-1, y+dy+1), WHITE if (dx+dy) % 2 else STRAW)
    for x in [4, 10]:
        p.oval((x-1, 7, x+1, 9), INK)
        p.dot((x-1, 7), WHITE)
    p.oval((5, 11, 8, 13), INK)
    p.line((7, 14, 7, 16), HOT, 2)
    p.poly([(5, 0), (9, 2), (12, 0), (12, 4), (8, 3), (6, 4)], HOT, WINE)
    p.dot((8, 2), HONEY)
    p.save("pomelo_pup")


def stall():
    p = Pixel(76, 74)
    p.oval((1, 63, 75, 73), SHADOW)
    for x in [7, 64]:
        bamboo(p, x, 9, 60)
    p.box((6, 38, 69, 63), WOOD, INK)
    for y in range(39, 62, 4):
        p.line((7, y, 68, y), BROWN)
        p.line((10, y+1, 66, y+1), BAMBOO)
    p.box((10, 47, 65, 61), PINE, GOLD)
    for x in range(13, 64, 7):
        p.poly([(x, 54), (x+3, 50), (x+6, 54), (x+3, 58)], JADE, MINT)
        p.dot((x+3, 54), HONEY)
    p.box((4, 39, 71, 45), WINE, INK)
    p.line((5, 40, 70, 40), STRAW)
    p.place("tray", 10, 20)
    p.place("sweet_soup", 44, 24)
    p.place("sweet_soup", 54, 25)
    p.poly([(0, 17), (11, 3), (64, 3), (75, 17)], WINE, INK)
    for i in range(9):
        x = i*8+2
        a = 11+i*6
        color, light = (RED, PEACH) if i % 2 == 0 else (STRAW, WHITE)
        p.poly([(a, 4), (a+5, 4), (x+7, 16), (x, 16)], color)
        p.line((a, 5, x, 16), light)
        p.oval((x, 14, x+7, 21), color, BROWN)
        p.line((x+2, 19, x+5, 19), light)
    p.line((0, 15, 75, 15), GOLD)
    p.line((8, 2, 67, 2), INK, 3)
    p.line((8, 1, 67, 1), HONEY)
    tassel(p, 5, 21, 9)
    tassel(p, 70, 21, 9)
    for x in [14, 61]:
        p.oval((x-6, 57, x+6, 69), BROWN, INK)
        p.oval((x-4, 59, x+4, 67), WOOD, STRAW)
        p.line((x-4, 63, x+4, 63), BROWN)
        p.line((x, 59, x, 67), BROWN)
        p.oval((x-1, 62, x+1, 64), GOLD)
    p.save("cake_cart", 70)


def lion():
    # Three-quarter head, one raised brow, round mirrors, scalloped beard and lower jaw.
    p = Pixel(44, 44)
    for x, y in [(6, 10), (37, 11)]:
        p.oval((x-5, y-5, x+5, y+7), HOT, INK)
        p.oval((x-3, y-3, x+3, y+4), WINE, HONEY)
    p.oval((2, 5, 40, 35), RED, INK)
    p.oval((5, 7, 36, 29), HOT, GOLD)
    p.poly([(16, 9), (24, 0), (23, 5), (27, 8), (21, 14)], GOLD, INK)
    p.line((18, 8, 22, 4), WHITE)
    for x, y in [(4, 21), (6, 27), (10, 32), (15, 34), (21, 35),
                 (27, 34), (33, 30), (37, 25), (39, 19)]:
        p.oval((x-4, y-4, x+4, y+5), STRAW, WINE)
        p.oval((x-3, y-4, x+3, y+2), WHITE)
        p.line((x, y, x-1, y+3), HONEY)
    for x, y in [(10, 17), (29, 16)]:
        for r, color in [(9, INK), (8, GOLD), (7, WINE), (6, CREAM), (5, JADE), (4, INK)]:
            p.oval((x-r, y-r, x+r, y+r), color)
        p.oval((x-3, y-3, x-1, y-1), WHITE)
        p.dot((x+2, y+2), MINT)
        for dx, dy in [(-6, -6), (-3, -8), (0, -9), (4, -8), (6, -6)]:
            p.oval((x+dx-3, y+dy-2, x+dx+2, y+dy+2), STRAW, WINE)
            p.oval((x+dx-2, y+dy-2, x+dx+1, y+dy), WHITE)
    p.oval((15, 6, 24, 15), JADE, INK)
    p.oval((16, 7, 23, 14), RED, HONEY)
    p.poly([(20, 8), (22, 11), (19, 13), (18, 11)], WHITE)
    for x in (12, 16, 20, 24):
        tassel(p, x, 35, 7 if x in (16, 20) else 5)
    p.d.rounded_rectangle((6, 24, 33, 37), 6, HOT, INK)
    p.oval((8, 24, 31, 35), INK, HONEY)
    p.oval((13, 31, 25, 34), RED)
    for x in (11, 15, 19, 23, 27):
        p.box((x, 27, x+2, 29), CREAM)
    p.oval((4, 21, 34, 28), GOLD, WINE)
    p.line((6, 25, 11, 23, 18, 25, 26, 23, 32, 25), CREAM, 2)
    for x in (15, 22):
        p.oval((x-4, 19, x+4, 25), RED, WINE)
        p.oval((x-2, 21, x+1, 23), INK)
        p.dot((x-1, 20), PEACH)
    p.save("lion_head")
    p = Pixel(52, 40)
    for x in (3, 12, 33, 42):
        p.line((x, 22, x+3, 30, x+1, 36), INK, 6)
        p.line((x, 22, x+3, 30, x+1, 36), RED, 4)
        p.d.rounded_rectangle((x-2, 33, x+6, 38), 2, GOLD, INK)
        p.line((x, 34, x+3, 34), WHITE)
    p.oval((40, 1, 51, 15), CREAM, WINE)
    p.oval((42, 4, 49, 11), GOLD, HOT)
    p.poly([(0, 4), (20, 8), (35, 5), (46, 10), (49, 27), (33, 25),
            (16, 30), (1, 25)], RED, INK)
    for j in range(3):
        for x in range(5, 49, 8):
            y = 6 + (3 if x in (13, 21) else 1) + 7*j
            p.oval((x-5, y-1, x+4, y+7), WINE, INK)
            p.oval((x-4, y-1, x+3, y+5), HOT, GOLD)
            p.line((x-3, y+1, x, y+3, x+2, y), WHITE if j == 2 else HONEY)
            p.dot((x, y), RED)
    p.save("lion_body", 39)
    p = Pixel(76, 14)
    p.oval((0, 2, 75, 13), SHADOW)
    for x in (14, 49):
        p.oval((x, 4, x+20, 12), (33, 20, 44, 144))
    p.save("lion_shadow", 9)
    p = Pixel(30, 32)
    p.oval((0, 24, 29, 31), SHADOW)
    for x in (5, 20):
        p.box((x, 20, x+4, 28), WOOD, INK)
        p.line((x+1, 24, x+1, 27), GOLD)
    p.oval((0, 0, 29, 26), WINE, INK)
    p.oval((2, 1, 25, 24), RED)
    for x in range(4, 28, 4):
        p.line((x, 10, x-1, 21), WINE)
        p.line((x+1, 12, x, 19), HOT)
        p.dot((x+2, 11), HONEY)
    p.line((3, 19, 9, 22, 20, 22, 26, 19), GOLD)
    p.oval((1, 0, 28, 12), STRAW, INK)
    p.oval((3, 1, 26, 10), HONEY, BROWN)
    p.oval((7, 2, 22, 8), STRAW, BAMBOO)
    p.oval((12, 4, 18, 7), WINE)
    p.line((5, 3, 9, 2, 15, 2), WHITE)
    p.save("drum", 29)
    p = Pixel(16, 18)
    p.line((1, 16, 13, 2), INK, 3)
    p.line((1, 16, 13, 2), STRAW)
    p.oval((10, 0, 15, 5), HOT, WINE)
    p.dot((12, 1), WHITE)
    p.save("mallet")


def toys():
    p = Pixel(18, 18)
    p.oval((0, 0, 17, 17), WOOD, INK)
    p.oval((1, 1, 15, 15), STRAW)
    p.oval((2, 2, 14, 13), HONEY)
    for x in (5, 11):
        p.line((x-2, 7, x, 5, x+2, 7), INK)
        p.line((x-2, 4, x+1, 3), BROWN)
        p.line((x-1, 9, x+1, 9), HOT)
    p.oval((7, 6, 9, 9), PEACH)
    p.line((4, 11, 7, 14, 10, 14, 13, 11), WINE, 2)
    p.line((6, 11, 11, 11), WHITE)
    p.save("earth_mask")
    p = Pixel(16, 18)
    p.line((8, 6, 8, 17), BROWN, 2)
    for i, c in enumerate([PEACH, MINT, GOLD, PINK]):
        a = i*pi/2
        def turn(x, y):
            return (8+round(x*cos(a)-y*sin(a)), 7+round(y*cos(a)+x*sin(a)))
        p.poly([turn(0, 0), turn(-3, -6), turn(2, -7), turn(3, -4)], c, INK)
        p.line([turn(0, 0), turn(1, -5)], WHITE)
    p.oval((6, 5, 10, 9), HOT, WINE)
    p.dot((7, 6), WHITE)
    p.save("pinwheel")
    p = Pixel(34, 34)
    p.place("pinwheel", 1, 0)
    p.place("earth_mask", 15, 3)
    p.place("star", 7, 9)
    p.poly([(0, 18), (33, 18), (28, 32), (5, 32)], WOOD, INK)
    for y in range(19, 32, 3):
        dx = (y-17)//3
        p.line((dx+1, y, 32-dx, y), STRAW)
        for x in range(5, 29, 4):
            p.line((x, y, x+1, y+1), BAMBOO)
    p.save("toys")
    for key in ("bread_basket", "market_basket"):
        p = Pixel(22, 22)
        if key == "bread_basket":
            for x, y in [(1, 4), (7, 0), (14, 2)]:
                p.d.rounded_rectangle((x, y, x+6, 16), 3, BAMBOO, BROWN)
                for i in range(y+3, 13, 4):
                    p.line((x+1, i, x+4, i-1), CREAM)
                    p.line((x+2, i+1, x+4, i), WOOD)
        else:
            for x, y in [(5, 9), (12, 6), (16, 10)]:
                p.oval((x-4, y-4, x+4, y+4), HOT if y == 6 else GOLD, BROWN)
                p.line((x-2, y-2, x, y-3), WHITE)
                p.line((x, y-4, x+3, y-6), LEAF, 2)
        p.poly([(0, 11), (21, 11), (18, 21), (3, 21)], WOOD, INK)
        for i in range(3):
            p.line((1+i, 12+i*3, 20-i, 12+i*3), STRAW)
            for x in range(4, 19, 4):
                p.dot((x+i%2, 12+i*3), BROWN)
        p.save(key)


def child(key, clap):
    p = Pixel(40, 40)
    p.oval((10, 31, 30, 36), SHADOW)
    for x in (15, 21):
        p.box((x, 24, x+4, 33), INK)
        p.box((x+1, 28, x+3, 31), STRAW)
        p.box((x-1, 32, x+4, 34), INK)
        p.line((x, 32, x+3, 32), WHITE if clap else HOT)
    p.box((14, 23, 26, 28), PINE, INK)
    p.line((20, 25, 20, 28), INK)
    p.line((15, 27, 18, 27), BLUE)
    p.line((22, 27, 25, 27), BLUE)
    dark, mid, lit = (WINE, RED, PEACH) if clap else (PINE, JADE, MINT)
    p.poly([(15, 17), (24, 17), (28, 22), (26, 25), (14, 25), (12, 21)], mid, INK)
    p.line((15, 24, 25, 24), dark)
    p.line((14, 20, 17, 18, 21, 21, 24, 18), lit)
    p.dot([(20, 22), (20, 24)], GOLD)
    for x in (14, 25):
        right = x > 20
        end = (21 if right else 18, 20) if clap else ((29, 21) if right else (13, 25))
        p.line([(x, 20), (x, 23), end], INK, 5)
        p.line([(x, 20), (x, 23), end], lit, 3)
        p.oval((end[0]-2, end[1]-2, end[0]+2, end[1]+2), STRAW, BROWN)
        p.dot((end[0]-1, end[1]-1), CREAM)
    if clap:
        for x in (12, 28):
            p.oval((x-3, 7, x+3, 15), INK)
            p.oval((x-2, 8, x+1, 11), BROWN)
            p.line((x-2, 12, x+1, 12), HOT)
    else:
        p.line((29, 22, 34, 15), WOOD)
    p.d.rounded_rectangle((12, 5, 27, 18), 5, INK)
    p.d.rounded_rectangle((14, 8, 25, 18), 4, PEACH, BROWN)
    p.d.rounded_rectangle((15, 9, 24, 17), 3, STRAW)
    p.poly([(13, 13), (12, 9), (15, 5), (21, 4), (26, 7), (27, 13),
            (24, 10), (22, 11), (21, 8), (17, 11), (17, 9)], INK)
    p.line((14, 9, 16, 7, 21, 6), BROWN)
    p.line((17, 6, 20, 6), WOOD)
    for x in (17, 22):
        p.line((x, 12, x, 14), INK)
    p.dot([(15, 14), (24, 14)], ROSE)
    p.line((19, 16, 21, 16), WINE)
    if clap:
        p.line((24, 7, 26, 9), GOLD, 2)
    else:
        p.line((14, 7, 21, 5, 26, 8), HOT)
    p.save(key, 34)


def sparks():
    for key, size, colors in [("peony", 96, (RED, PEACH, HONEY, WHITE)),
                              ("willow", 80, (BLUE, MINT, ICE, CREAM))]:
        p = Pixel(size, size)
        r = size//2
        for i in range(28):
            theta = i*tau/28 + 0.06*sin(7*i)
            length = (r-7)*(0.76 + 0.22*sin(i*2.173))
            for j in range(3, 21):
                if (j+i*3) % 7 in (0, 1) or (j < 12 and j % 3 == 0):
                    continue
                t = j/20
                x = round(r+cos(theta)*length*t)
                y = round(r-4+sin(theta)*length*t+9*t*t)
                c = colors[0 if j < 8 else (1 if j < 15 else 2)]
                p.dot((x, y), c)
                if j == 20:
                    p.line((x, y-1, x, y+1), c)
                    p.dot((x, y), colors[3])
        for i in range(9):
            a = i*tau/9
            p.line((r, r-4, r+round(6*cos(a)), r-4+round(6*sin(a))), colors[2])
        p.oval((r-2, r-6, r+2, r-2), WHITE)
        p.save(key)
    p = Pixel(8, 8)
    p.oval((1, 1, 6, 6), (248, 175, 57, 60))
    p.oval((2, 2, 5, 5), LIME)
    p.line((3, 3, 4, 3), WHITE)
    p.save("firefly")
    p = Pixel(8, 8)
    p.line((3, 0, 3, 6), GOLD)
    p.line((0, 3, 6, 3), HONEY)
    p.oval((2, 2, 4, 4), WHITE)
    p.save("spark")


def export():
    OUT.mkdir(parents=True, exist_ok=True)
    DOC.mkdir(parents=True, exist_ok=True)
    atlas = Image.new("RGBA", (512, 256))
    rects = {}
    x, y, row = 2, 2, 0
    for key, im in sorted(ART.items(), key=lambda pair: -pair[1].height):
        w, h = im.size
        if x+w+2 > atlas.width:
            x, y, row = 2, y+row+4, 0
        assert y+h+2 <= atlas.height, (key, y+h)
        rects[key] = [x, y, w, h, *PIVOTS[key]]
        atlas.paste(im, (x, y))
        row = max(row, h)
        x += w+4
    for key, (x, y, w, h, px, py) in rects.items():
        cell = atlas.crop((x-2, y-2, x+w+2, y+h+2))
        l, t, r, b = cell.getbbox()
        assert l >= 2 and t >= 2 and r <= w+2 and b <= h+2
        assert cell.crop((2, 2, w+2, h+2)).tobytes() == ART[key].tobytes()
        assert 0 <= px < w and 0 <= py <= h
    atlas.save(OUT/"festival.png")
    manifest = {
        "source": {"kind": "original procedural pixel art", "tool": "tools/generate_festival_art.py",
                   "note": "AI-assisted drawing code, no external images, no MELAN pixels."},
        "image": "festival.png", "size": list(atlas.size), "padding": 2, "collision": False,
        "fields": ["x", "y", "width", "height", "pivot_x", "pivot_y"], "sprites": rects,
    }
    (OUT/"festival.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf8")
    print(f"{len(rects)} sprites, {len(atlas.getcolors(4096))} RGBA values, gutters verified.")


def contact_sheet():
    groups = [
        ("01   /   BAMBOO  +  LANTERNS", "gate plaque flags_sun flags_leaf bulbs star star_ring red gold carp rabbit carousel"),
        ("02   /   MOONCAKES  +  TEA", "cake_cart banquet tea_table stand chair board tray baked snow rice sweet_soup teapot teacup fruit pomelo_pup bread_basket market_basket"),
        ("03   /   LION DANCE  +  TOYS", "lion_head lion_body drum mallet earth_mask pinwheel toys clap carry lion_shadow"),
        ("04   /   NIGHT SKY", "peony willow firefly spark"),
    ]
    assert sorted(k for _, keys in groups for k in keys.split()) == sorted(ART)
    sheet = Image.new("RGB", (1280, 1600), INK)
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default()
    for page, (paper, text, accent) in enumerate([("#f6e6bf", INK, WINE), ("#292537", CREAM, GOLD)]):
        ox = page * 640
        draw.rectangle((ox, 0, ox+639, sheet.height-1), paper)
        draw.rectangle((ox, 0, ox+639, 6), accent)
        draw.text((ox+24, 22), "MOT GOC PHO NHO     /     TRUNG THU     +     2x     /     " + ("NIGHT" if page else "DAY"), fill=text, font=font)
        top = 61
        for title, keys in groups:
            draw.line((ox+24, top, ox+615, top), accent)
            draw.text((ox+24, top+8), title, fill=accent, font=font)
            x, y, row = ox+20, top+34, 0
            for key in keys.split():
                im = ART[key]
                w, h = im.width*2, im.height*2
                cell = max(w+14, round(draw.textlength(key, font=font))+16)
                if x+cell > ox+625:
                    x, y, row = ox+20, y+row+25, 0
                cx = x + cell//2
                tile = im.resize((w, h), Image.Resampling.NEAREST)
                sheet.paste(tile, (cx-w//2, y), tile)
                draw.text((cx, y+h+4), key, fill=text, font=font, anchor="mt")
                row = max(row, h)
                x += cell
            top = y+row+40
    assert top <= sheet.height
    sheet = sheet.crop((0, 0, sheet.width, top))
    sheet.save(DOC/"asset_contact_sheet.png")


if __name__ == "__main__":
    lamps()
    gate()
    dishes()
    stall()
    lion()
    toys()
    child("clap", True)
    child("carry", False)
    sparks()
    export()
    contact_sheet()
