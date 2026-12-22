"""Original native-grid pixel art for the two rooms. Run with python -B tools/generate_interiors.py.

Coordinates are inclusive. The bases follow furniture in scenes/interiors, and the
upper edges project towards the back wall. No source textures are sampled.
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "interiors"
INK, DEEP, BARK, BRICK, OAK, HONEY, SUN = "#291E2C #443041 #68423F #974D39 #BF7041 #E9A356 #FFD887".split()
CREAM, PAPER, WHITE = "#F3D391 #FFF0C2 #FFFCE0".split()
PINE, JADE, MINT, SKY = "#294052 #37615E #60A593 #AFE1C3".split()
STEEL, BLUE, ICE = "#383D55 #607898 #A6C4C7".split()
WINE, RED, CORAL = "#752E40 #C64238 #FE8260".split()
MOSS, LEAF, LIME = "#455938 #929F55 #DEE576".split()
PLANK = (BARK, BRICK, OAK, HONEY, SUN)
ENAMEL = (PINE, JADE, MINT, SKY, PAPER)
STOCK = [(WINE, RED, CORAL), (BRICK, HONEY, SUN), (PINE, JADE, MINT),
         (STEEL, BLUE, ICE), (MOSS, LEAF, LIME), (OAK, CREAM, PAPER)]


class Pixels:
    def __init__(self, width, height, alpha=False):
        self.image = Image.new("RGBA" if alpha else "RGB", (width, height), None if alpha else INK)
        self.pen = ImageDraw.Draw(self.image)

    def box(self, x, y, r, b, color, edge=None, radius=0):
        self.pen.rounded_rectangle((x, y, r, b), radius, color, edge)

    def dot(self, x, y, color):
        self.pen.point((x, y), color)

    def line(self, color, *points):
        self.pen.line(points, color)

    def oval(self, x, y, r, b, color, edge=None):
        self.pen.ellipse((x, y, r, b), color, edge)

    def shape(self, color, *points, edge=None):
        self.pen.polygon(points, color, edge)

    def shade(self, points, opacity=68, color=DEEP):
        # Draw each shadow once, including the parts over grout and the rug.
        layer = Image.new("L", self.image.size)
        ImageDraw.Draw(layer).polygon(points, opacity)
        self.image.paste(color, mask=layer)

    def shadow(self, x, y, r, b, reach=6):
        self.shade([(x, y), (r, y), (r+reach, y+reach), (r+reach, b+reach),
                    (x+reach, b+reach), (x, b)], 75)
        self.shade([(x, b-2), (r, b-2), (r+3, b+2), (x+2, b+2)], 100)

    def stamp(self, x, y, colors, *rows):
        for j, row in enumerate(rows):
            for i, code in enumerate(row):
                if code != ".":
                    self.dot(x+i, y+j, colors[int(code)])


def encaustic(p, w, bottom, shop):
    # Two cement tile patterns with a narrow, continuous skirting border.
    if shop:
        grout, base, alternate, light, petal, bud = "#B1A388 #E2D2A4 #D8C99F #F1DFB4 #C5C29D #9EA786".split()
    else:
        grout, base, alternate, light, petal, bud = "#C9A177 #EAC591 #E6C28C #F6D29F #DBB080 #BE8F65".split()
    p.box(20, 48, w-21, bottom-1, grout)
    for row, y in enumerate(range(48, bottom-8, 16)):
        for col, x in enumerate(range(24, w-24, 16)):
            face = base if (row+col) % 2 else alternate
            p.box(x+1, y+1, x+15, y+15, face)
            p.line(light, (x+1, y+12), (x+1, y+1), (x+14, y+1))
            if shop:
                p.shape(petal, (x+10, y+1), (x+15, y+6), (x+15, y+1))
                p.line(light, (x+3, y+13), (x+13, y+3))
            else:
                for dx, dy in ((-1,-1), (1,-1), (1,1), (-1,1)):
                    a, b = x+8, y+8
                    p.line(petal, (a+dx, b+dy), (a+dx*3, b+dy*3))
                    p.dot(a+dx*3, b+dy*2, light)
                    p.dot(a+dx*2, b+dy*3, petal)
            p.shape(petal, (x-4,y), (x,y-4), (x+4,y), (x,y+4))
            p.shape(bud, (x-2,y), (x,y-2), (x+2,y), (x,y+2))
            p.dot(x, y, light)
    border = JADE if shop else BRICK
    for x in (20, w-28):
        p.box(x, 48, x+7, bottom, border)
        p.box(x+2, 48, x+5, bottom, petal)
        for y in range(50, bottom, 8):
            p.box(x+3, y, x+4, y+2, light)
    p.box(20, bottom-8, w-21, bottom-1, border)
    p.box(21, bottom-6, w-22, bottom-4, petal)
    for x in range(26, w-21, 8):
        p.line(light, (x, bottom-5), (x+3, bottom-5))
    p.shade([(20,48), (w-21,48), (w-21,54), (31,54), (31,bottom), (20,bottom)], 62)
    p.shade([(20,48), (w-21,48), (w-21,50), (26,50), (26,bottom), (20,bottom)], 70)
    # Shutter reflections now follow time and cloud cover in room_light.gdshader.


def window(p, x):
    p.box(x-3, 10, x+78, 45, BARK, INK)
    p.box(x, 12, x+74, 41, SKY, INK)
    p.box(x+1, 13, x+73, 21, PAPER)
    for i in range(20):
        a, b = x+3+i*3, 20+(i*7 % 13)
        p.oval(a, b, a+10, b+8, LEAF)
        p.oval(a+2, b-1, a+7, b+3, LIME)
        p.oval(a+5, b+5, a+10, b+8, MOSS)
    for a in range(x+6, x+74, 8):
        p.line(JADE, (a,13), (a,40))
    for a in (x, x+25, x+49, x+73):
        p.box(a, 12, a+2, 41, JADE, PINE)
        p.line(SKY, (a,13), (a,39))
    p.box(x, 24, x+74, 26, JADE, PINE)
    for a in (x-10, x+75):
        p.box(a, 11, a+10, 42, MINT, INK)
        for y in range(14, 41, 4):
            p.box(a+2, y, a+8, y+2, JADE)
            p.line(SKY, (a+2,y), (a+7,y))
            p.line(PINE, (a+3,y+2), (a+8,y+2))
    p.box(x-12, 41, x+87, 45, OAK, INK)
    p.line(SUN, (x-10,42), (x+85,42))


def room(w, h, shop):
    p = Pixels(w, h)
    bottom, center = h-24, w//2
    encaustic(p, w, bottom, shop)
    p.box(14, 6, w-15, 47, CREAM, INK)
    p.box(18, 10, w-19, 15, HONEY)
    p.box(18, 16, w-19, 17, "#F5BD6C")
    p.box(18, 34, w-19, 46, MINT if shop else OAK)
    for x in range(20, w-20, 12):
        p.line(JADE if shop else BRICK, (x,35), (x,45))
        p.line(SKY if shop else HONEY, (x+1,35), (x+1,43))
    for y in (6, 32, 44, bottom):
        p.box(15, y, w-16, y+3, BARK, INK)
        p.line(HONEY, (16,y+1), (w-17,y+1))
    for x in (14, w-21):
        p.box(x, 6, x+6, bottom+6, BARK, INK)
        p.box(x+1, 7, x+3, bottom+4, OAK)
        for y in range(12, bottom, 32):
            p.box(x, y, x+6, y+3, STEEL, INK)
            p.dot(x+2, y+1, ICE)
    window(p, 230 if shop else 132)
    p.box(center-25, bottom-7, center+25, bottom+9, BARK, INK)
    for y in (bottom-6, bottom, bottom+5):
        p.box(center-23, y, center+23, y+3, OAK)
        p.line(SUN, (center-23,y), (center+22,y))
    for a in (center-26, center+21):
        p.box(a, bottom-9, a+5, bottom+6, BRICK, INK)
        p.box(a+1, bottom-8, a+4, bottom-5, HONEY)
    p.line(PAPER, (center-5,bottom+2), (center,bottom+5), (center+5,bottom+2))
    p.line(PAPER, (center-5,bottom+1), (center,bottom+4), (center+5,bottom+1))
    textile(p, center-21, bottom-23, center+21, bottom-9, shop)
    return p


def textile(p, x, y, r, b, cool=False):
    rim, field, stitch = (PINE, JADE, SKY) if cool else (WINE, "#B44C36", "#FFBE67")
    p.box(x, y, r, b, field, rim)
    for i in range(x+1, r, 3):
        p.line(CREAM, (i,y-2), (i,y))
        p.line(CREAM, (i,b), (i,b+2))
        p.dot(i+1, b+2, BARK)
    p.box(x+2, y+2, r-2, b-2, None, stitch)
    for j in (y+5, b-5):
        for i in range(x+5, r-4, 8):
            p.stamp(i-2, j-2, [stitch, rim, CREAM], "..0..", ".010.", "01210", ".010.", "..0..")
    if b-y > 24:
        p.box(x+8, y+9, r-8, b-9, "#DA8D51", rim)
        p.box(x+10, y+11, r-10, b-11, "#EAB169", stitch)
        for j in range(y+13, b-11, 3):
            p.line("#DFA05D", (x+11,j), (r-11,j))
        for a in (x+4, r-4, x+16, r-16):
            for j in range(y+15, b-12, 9):
                p.stamp(a-2, j-2, [field, stitch], "..0..", ".010.", "01110", ".010.", "..0..")


def joinery(p, x, y, r, b, depth, panels, colors=PLANK):
    dark, mid, face, edge, glint = colors
    lip = y+depth
    p.box(x+1, y+1, r-1, b-2, dark, INK)
    for a in (x+2, r-6):
        p.box(a, b-5, a+4, b, mid, INK)
        p.dot(a+1, b-2, edge)
    p.box(x+2, lip, r-2, b-5, mid, INK)
    for i in range(panels):
        left = x+4+(r-x-7)*i//panels
        right = x+3+(r-x-7)*(i+1)//panels
        p.box(left, lip+2, right, b-6, face, dark)
        p.line(edge, (left+1,b-8), (left+1,lip+3), (right-1,lip+3))
        p.line(mid, (left+2,b-7), (right-1,b-7), (right-1,lip+4))
        if b-lip > 18:
            p.box(left+3, lip+5, right-3, b-10, mid, dark)
            p.line(face, (left+4,b-12), (left+4,lip+6), (right-4,lip+6))
        a = (left+right)//2
        p.box(a-2, lip+4, a+2, lip+6, glint, dark, 1)
    p.box(x, y, r, lip, face, INK, 1)
    p.line(glint, (x+1,lip-2), (x+1,y+1), (r-2,y+1))
    p.line(edge, (x+1,lip-2), (r-1,lip-2))
    p.line(dark, (x+1,lip-1), (r-1,lip-1))
    for j in range(y+4, lip-2, 5):
        a = x+3+(j*7 % (r-x-14))
        p.line(edge, (a,j), (a+8,j))
        p.line(mid, (a+4,j+1), (a+10,j+1))


def books(p, x, y, n):
    for i in range(n):
        a = x+(i*3 % 4)
        b = y-i*4
        p.box(a, b-4, a+12, b, (RED, JADE, HONEY, BLUE)[i%4], INK, 1)
        p.line(PAPER, (a+3,b-2), (a+11,b-2))
        p.dot(a+1, b-3, SUN)


def plant(p, x, y):
    p.stamp(x-9, y-20, [INK, MOSS, LEAF, LIME, BRICK, OAK, SUN],
            ".........11........", "......1.1321..11...", ".....1311321.1321..",
            "..11.132121.1321...", ".13211221211321.11.", "..1321121212211321.",
            "...12211211211321..", "....111212111221...", ".1111.112111111....",
            ".1322111211122211..", "..111221211111121..", ".....111211..1111..",
            "....00000000000....", "....06665555440....", "....04444444440....",
            ".....065555440.....", ".....056554440.....", ".....055544440.....",
            "......0444440......", ".......00000.......")


def clock(p, x, y):
    p.oval(x-9, y-8, x+10, y+10, BARK)
    p.oval(x-9, y-9, x+9, y+9, BRICK, INK)
    p.oval(x-7, y-7, x+7, y+7, PAPER, BARK)
    for a, b in ((0,5), (0,-5), (-5,0), (5,0)):
        p.dot(x+a, y+b, RED)
    p.line(INK, (x-3,y-2), (x,y), (x+3,y-4))
    p.dot(x, y, RED)

def bed(p):
    p.shadow(34, 54, 97, 111)
    joinery(p, 34, 41, 97, 111, 55, 3)
    p.box(35, 36, 96, 60, BRICK, INK, 3)
    p.box(38, 39, 93, 53, BARK, HONEY, 2)
    for x in range(41, 93, 5):
        p.box(x, 41, x+2, 51, OAK)
        p.line(HONEY, (x,41), (x,50))
    p.box(36, 49, 95, 100, CREAM, INK, 3)
    for x in (39, 66):
        p.box(x, 51, x+25, 65, OAK, BARK, 3)
        p.box(x, 50, x+24, 63, PAPER, BARK, 3)
        p.box(x+3, 52, x+21, 61, WHITE, CREAM, 2)
        p.line(CREAM, (x+2,60), (x+6,59), (x+8,60), (x+18,60))
        for a in (x+2, x+21):
            p.line("#D5A877", (a,52), (a+1,54))
    p.box(36, 63, 95, 101, JADE, INK, 2)
    p.box(37, 65, 91, 96, "#458882")
    for a in (41, 54, 78, 87):
        p.line(JADE, (a+1,67), (a,81), (a+2,94), (a+2,99))
        p.line(MINT, (a+1,78), (a+3,95))
    for row in range(3):
        for a in range(41+row%2*5, 90, 11):
            p.stamp(a, 72+row*8, [SKY, SUN, JADE], "..0..", ".000.", "00100", ".000.", "2.0.2")
    for y in (64, 94):
        p.box(37, y, 94, y+4, MINT, PINE, 1)
        p.line(SKY, (38,y+1), (91,y+1))
        for x in range(39, 94, 4):
            p.dot(x, y+3, SUN)
    p.shape(PAPER, (73,64), (92,62), (95,66), (92,79), (88,74), edge=PINE)
    p.line(CREAM, (78,66), (90,70), (91,76))
    for x in (34, 93):
        for y in (34, 96):
            p.box(x, y, x+4, y+10, BRICK, INK)
            p.line(HONEY, (x+1,y+1), (x+1,y+7))
            p.oval(x-1, y-2, x+5, y+3, OAK, INK)
            p.line(SUN, (x+1,y-1), (x+3,y-1))


def tea(p):
    p.shadow(151, 106, 217, 133)
    joinery(p, 151, 98, 217, 133, 22, 3)
    p.box(154, 100, 214, 116, OAK, BRICK, 1)
    p.box(158, 103, 191, 115, BARK, DEEP, 4)
    p.box(159, 104, 190, 113, BRICK, HONEY, 3)
    for x, y in ((163,106), (167,111), (185,110)):
        p.oval(x-3, y-2, x+3, y+2, ICE, INK)
        p.oval(x-2, y-2, x+2, y, PAPER)
        p.line(BRICK, (x-1,y-1), (x+1,y-1))
    p.stamp(166, 96, [INK, BLUE, ICE, PAPER, WHITE],
            "........00......", ".......0330.....", ".....00333300...",
            "....0334443330..", "00...0111111000.", "0330034443330220",
            ".033344333332010", "..03343331332010", "...0343111332210",
            "....03331332200.", ".....02222210...", "......000000....")
    p.oval(194, 104, 211, 114, ICE, BARK)
    p.oval(195, 104, 210, 112, PAPER, BLUE)
    for x, y in ((198,106), (204,107), (201,103)):
        p.oval(x-2, y-2, x+3, y+3, HONEY, BRICK)
        p.line(SUN, (x-1,y-1), (x+1,y-1))
        p.line(MOSS, (x,y-2), (x+2,y-3))


def kitchen(p):
    p.shadow(34, 148, 91, 180)
    joinery(p, 34, 144, 91, 180, 16, 3, ENAMEL)
    # Enamel rice cooker, bamboo chopping board and stacked blue-rim bowls.
    p.oval(41, 149, 62, 157, PINE)
    p.box(38, 139, 59, 155, ICE, INK, 4)
    p.box(39, 141, 55, 152, PAPER, None, 3)
    p.box(36, 140, 61, 143, STEEL, INK, 1)
    p.oval(38, 134, 59, 142, CREAM, INK)
    p.oval(39, 134, 57, 140, WHITE)
    p.box(43, 133, 53, 137, BLUE, INK, 2)
    p.line(ICE, (45,134), (51,134))
    p.box(44, 146, 53, 153, STEEL, INK, 2)
    p.box(46, 147, 51, 149, CREAM)
    p.dot(49, 151, CORAL)
    p.oval(63, 147, 86, 157, OAK, BARK)
    for y in (151, 148, 145):
        p.oval(66, y-2, 79, y+4, ICE, PINE)
        p.oval(66, y-3, 79, y+1, PAPER, BLUE)
    for x in range(3):
        p.line(BRICK, (81+x*3,138), (84,150))
    p.box(80, 146, 88, 154, RED, INK, 1)
    p.line(CORAL, (82,147), (82,152))


def fan(p, x, y):
    p.oval(x-8, y+10, x+8, y+15, JADE, INK)
    p.oval(x-7, y+10, x+6, y+13, MINT)
    p.box(x-2, y+2, x+2, y+12, MINT, PINE)
    p.oval(x-11, y-11, x+11, y+11, SKY, INK)
    p.oval(x-9, y-9, x+9, y+9, JADE, PINE)
    for i in (-1, 1):
        p.oval(x-2, y+5*i-3, x+3, y+5*i+3, MINT)
        p.oval(x+5*i-3, y-2, x+5*i+3, y+3, MINT)
    for a, b in ((9,0), (6,6), (0,9), (-6,6)):
        p.line(PINE, (x-a,y-b), (x+a,y+b))
    p.oval(x-6, y-6, x+6, y+6, None, SKY)
    p.oval(x-2, y-2, x+2, y+2, SUN, INK)
    p.line(PAPER, (x-8,y-6), (x-5,y-9), (x-2,y-10))


def home():
    p = room(384, 240, False)
    clock(p, 252, 25)
    plant(p, 149, 43)
    books(p, 186, 42, 2)
    bed(p)
    p.shadow(278, 48, 343, 85)
    joinery(p, 278, 26, 343, 85, 10, 2)
    for x in (305, 315):
        p.box(x-1, 54, x+2, 64, HONEY, DEEP, 1)
        p.line(SUN, (x,55), (x,61))
    for x in (285, 315):
        p.box(x, 66, x+20, 74, OAK, BARK, 1)
        p.box(x+8, 68, x+12, 70, SUN, BARK)
    books(p, 319, 32, 3)
    plant(p, 293, 32)
    textile(p, 120, 94, 246, 161)
    tea(p)
    kitchen(p)
    p.shadow(293, 122, 342, 145)
    joinery(p, 293, 120, 342, 145, 11, 2)
    books(p, 298, 128, 2)
    fan(p, 328, 114)
    return p.image


def upgrade():
    # The existing UpgradeDisplay anchor is (245,80). Keep the same footprint.
    p = Pixels(50, 48, True)
    p.box(6, 37, 48, 46, "#291E2C55", None, 3)
    joinery(p, 3, 21, 46, 44, 10, 2)
    plant(p, 37, 27)
    books(p, 18, 28, 2)
    p.oval(5, 23, 19, 28, BRICK, INK)
    p.oval(7, 22, 17, 26, HONEY, BARK)
    p.box(10, 9, 14, 24, BRICK, INK)
    p.line(SUN, (11,13), (11,23))
    p.shape(HONEY, (7,3), (17,3), (22,14), (2,14), edge=INK)
    p.shape(SUN, (8,4), (13,4), (15,13), (4,13))
    p.line(PAPER, (9,4), (6,12))
    p.line(BRICK, (15,4), (18,13))
    p.oval(2, 12, 22, 16, PAPER, BARK)
    p.line(INK, (19,16), (19,20))
    p.dot(19, 20, RED)
    return p.image

def goods(p, x, y, kind, index):
    # Six-pixel-wide units. Colour runs group related stock on each shelf.
    colors = [INK, *STOCK[index], PAPER, RED, SUN]
    patterns = {
        "bottle": (".0550.", ".0330.", ".0230.", ".0320.", "032210", "032210",
                   "044440", "045540", "044440", "032210", "011110", ".0000."),
        "tin": (".0000.", "044330", "032210", "032210", "044410", "046410", "032210", "011110", ".0000."),
        "packet": ("011110", "033320", ".0220.", "032210", "036610", "064460", "064460", "032210", "022110", "033220", "011110"),
        "box": ("000000", "033320", "032210", "034410", "044440", "042240", "032210", "032210", "022210", "011110", "000000")
    }
    rows = patterns[kind]
    p.stamp(x, y+1-len(rows), colors, *rows)


def shelves(p):
    p.shadow(32, 49, 191, 92)
    p.box(32, 32, 191, 92, BARK, INK)
    for col, x in enumerate((34, 85, 136)):
        p.box(x, 33, x+51, 88, DEEP, INK)
        p.box(x+1, 34, x+3, 89, OAK)
        p.line(SUN, (x+1,35), (x+1,87))
        for row, y in enumerate((51, 68, 85)):
            for i in range(7):
                kind = ("box", "packet", "tin", "bottle")[(col+row*2+i//4)%4]
                goods(p, x+4+i*7, y, kind, (col*2+row+i//3)%6)
            p.box(x, y+1, x+51, y+4, BRICK, INK)
            p.line(HONEY, (x+1,y+2), (x+50,y+2))
            p.box(x+7+row*9, y+2, x+14+row*9, y+5, CREAM, BARK)
    p.box(32, 30, 191, 36, OAK, INK)
    p.line(SUN, (33,31), (190,31))
    for i in range(6):
        a = 38+i*24
        if i in (0, 3, 4):
            p.box(a, 18, a+21, 31, OAK, INK)
            p.box(a+1, 19, a+18, 30, HONEY)
            p.box(a+8, 19, a+11, 25, CREAM)
            p.box(a+3, 26, a+8, 28, BARK)
        else:
            for k in range(3):
                goods(p, a+7*k, 31, "tin", i)
    # Strips of sachets hanging from the uprights.
    for i, a in enumerate((33, 82, 132, 184)):
        p.line(INK, (a+3,32), (a+3,59))
        for n in range(3):
            goods(p, a+n%2, 44+n*9, "packet", (i+n)%3)


def fridge(p):
    p.shadow(34, 115, 79, 163)
    p.box(34, 107, 79, 163, JADE, INK, 2)
    p.box(35, 108, 77, 160, ICE, PINE, 2)
    p.box(36, 109, 76, 116, RED, WINE)
    p.line(CORAL, (37,110), (75,110))
    p.line(PAPER, (43,113), (52,113), (59,111), (67,111))
    for x in (37, 57):
        p.box(x, 117, x+19, 155, PINE, STEEL)
        for j, y in enumerate((129, 141, 153)):
            for i in range(3):
                goods(p, x+i*6+1, y, "tin" if j != 0 else "bottle", (i//2+j+x)%5)
            p.line(SKY, (x+1,y+1), (x+18,y+1))
        p.shade([(x+1,118), (x+18,118), (x+18,154), (x+1,154)], 68, MINT)
        p.shade([(x+1,136), (x+14,118), (x+18,118), (x+1,143)], 86, WHITE)
        p.line(ICE, (x+2,148), (x+16,128))
        p.box(x+16 if x == 37 else x, 131, x+18 if x == 37 else x+2, 141, PAPER, PINE)
    for x in range(40, 73, 3):
        p.line(STEEL, (x,157), (x,159))


def groceries(p):
    p.shadow(119, 119, 186, 157)
    joinery(p, 119, 113, 186, 157, 27, 3)
    for row in range(2):
        for i in range(3):
            x, y = 121+21*i, 114+row*14
            p.box(x, y, x+20, y+13, BARK, INK)
            p.line(HONEY, (x+1,y+1), (x+1,y+12), (x+19,y+12))
            if row == 0:
                for j in range(3):
                    goods(p, x+2+j*6, y+9+j%2, "packet", (1,0,2)[i])
            else:
                for j in range(5):
                    a, b = x+4+j%3*6+j//3*3, y+4+j//3*5
                    dark, base, glint = STOCK[(4,1,0)[i]]
                    p.oval(a-3, b-3, a+3, b+3, base, dark)
                    p.line(glint, (a-2,b), (a-1,b-2), (a,b-2))
                    p.line(MOSS, (a,b-2), (a+2,b-3))


def counter(p):
    p.shadow(306, 98, 401, 139)
    joinery(p, 306, 90, 401, 139, 26, 4, ENAMEL)
    p.box(307, 91, 400, 114, OAK, BARK)
    for y in (92, 99, 106, 113):
        p.line(HONEY, (308,y), (399,y))
        p.line(BRICK, (316,y+1), (394,y+1))
    # Register with a raised display, till keys, and a receipt.
    p.box(311, 95, 335, 112, STEEL, INK, 2)
    p.box(312, 94, 334, 109, ICE, INK, 1)
    p.box(313, 89, 333, 100, JADE, INK, 1)
    p.box(315, 91, 331, 97, PINE, MINT)
    for x in (322, 326, 329):
        p.line(LIME, (x,93), (x,95))
    p.box(315, 86, 322, 89, PAPER, BARK)
    for i in range(5):
        for j in range(2):
            x, y = 314+i*4, 102+j*3
            p.box(x, y, x+2, y+1, RED if i == 4 else STEEL)
            p.dot(x, y, WHITE)
    # Ledger, with pencil and spine.
    p.box(339, 99, 356, 111, BRICK, INK)
    p.box(340, 98, 355, 109, PAPER, BARK)
    for y in (101, 104, 107):
        p.line(ICE, (342,y), (353,y))
    p.line(OAK, (348,99), (348,109))
    p.line(RED, (350,110), (356,102))
    # Mechanical green scale with metal pan.
    p.box(361, 106, 380, 111, JADE, INK, 2)
    p.box(363, 92, 378, 108, MINT, INK, 2)
    p.oval(364, 95, 376, 107, PAPER, PINE)
    for dx, dy in ((-4,0), (4,0), (-3,-3), (3,-3), (0,-4)):
        p.dot(370+dx, 101+dy, STEEL)
    p.line(RED, (370,101), (372,98))
    p.oval(359, 87, 381, 94, BLUE, INK)
    p.oval(358, 86, 382, 92, ICE, STEEL)
    p.line(WHITE, (361,88), (374,88))
    for i in range(2):
        goods(p, 385+i*7, 102+i*4, "bottle", i)


def shop():
    p = room(448, 256, True)
    plant(p, 245, 43)
    clock(p, 339, 25)
    for i in range(7):
        for j in range(2):
            goods(p, 363+i*8+j, 25+j*10, "packet", (i//2+1)%4)
    shelves(p)
    fridge(p)
    groceries(p)
    counter(p)
    p.shadow(392, 148, 423, 193, 4)
    for j in range(3):
        y = 142+j*15
        p.box(392, y, 423, y+20, DEEP, INK)
        for i in range(4):
            goods(p, 394+7*i, y+11, "bottle", (2,1,0)[j])
        p.box(392, y+9, 423, y+20, RED, INK)
        p.line(CORAL, (393,y+10), (422,y+10))
        for x in range(395, 422, 5):
            p.box(x, y+12, x+2, y+17, WINE)
            p.line(CORAL, (x,y+18), (x+2,y+18))
    return p.image


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    home().save(OUTPUT / "player_house.png")
    shop().save(OUTPUT / "co_hoa_shop.png")
    upgrade().save(OUTPUT / "house_upgrade.png")
