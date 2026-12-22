"""Prepare original ImageGen cutouts and paint the 32px street kit for the pilot block."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageOps, ImageFilter

SOURCE = Path(__file__).parent / "block_source"
OUT = SOURCE.parents[1] / "assets" / "block"
OUT.mkdir(exist_ok=True)
# Source crops are independently aligned. Destination slots are bottom-centred.
FRONTS = [
    ((0, 0, 625, 604), (108, 116)), ((643, 0, 1242, 604), (108, 116)),
    ((2, 609, 623, 1254), (106, 114)), ((643, 609, 1246, 1254), (100, 110)),
]
PROPS = [
    ((0, 0, 461, 415), (96, 87)), ((463, 0, 855, 415), (73, 78)),
    ((963, 0, 1178, 417), (32, 108)), ((0, 438, 420, 775), (43, 31)),
    ((441, 444, 828, 775), (39, 30)), ((854, 430, 1260, 779), (35, 27)),
    ((0, 797, 405, 1227), (31, 33)), ((406, 885, 804, 1188), (30, 23)),
    ((816, 819, 1261, 1201), (49, 36)),
]


def pixel_cutout(src, crop, size, colors):
    part = src.crop(crop)
    part = part.crop(part.getchannel("A").point(lambda a: 255 if a > 180 else 0).getbbox())
    # Average within each final pixel before sharpening the material edges.
    part = part.resize(size, Image.Resampling.BOX)
    alpha = part.getchannel("A").point(lambda a: 255 if a >= 123 else 0)
    rgb = part.convert("RGB").filter(ImageFilter.UnsharpMask(1, 95, 5))
    rgb = rgb.quantize(colors, dither=Image.Dither.NONE).convert("RGB")
    # Bring blacks toward plum and compress bright reds and yellows.
    rgb = Image.merge("RGB", [
        c.point(lambda v: low + v * (high - low) / 255)
        for c, low, high in zip(rgb.split(), (20, 17, 27), (255, 241, 219))
    ])
    part = rgb.convert("RGBA")
    part.putalpha(alpha)
    return part


def cutouts():
    atlas = Image.new("RGBA", (512, 512))
    for filename, slots, first in [("facades", FRONTS, 0), ("props", PROPS, 4)]:
        src = Image.open(SOURCE / (filename + ".png")).convert("RGBA")
        for i, (crop, size) in enumerate(slots, first):
            part = pixel_cutout(src, crop, size, 68 if i < 4 else 35)
            atlas.paste(part, (i % 4 * 128 + 64 - size[0] // 2, i // 4 * 128 + 128 - size[1]), part)
    # A bent trunk keeps the centreline between the front door and tree open.
    tree = atlas.crop((16, 169, 112, 256))
    lean = Image.new("RGBA", (128, 128))
    crown = tree.crop((0, 0, 96, 57)).resize((79, 46), Image.Resampling.NEAREST)
    lean.paste(crown, (2, 49), crown)
    roots = tree.crop((12, 72, 84, 87))
    lean.paste(roots, (58, 113), roots)
    d = ImageDraw.Draw(lean)
    for path, w in [([(93,121),(77,111),(63,99),(47,84)], 12),
                    ([(78,106),(58,105),(28,87)], 5),
                    ([(82,105),(75,91),(60,79)], 5)]:
        for dx, width, c in [(0,w,"#2e2030"),(-1,w-2,"#633934"),(-2,w-4,"#a96639")]:
            d.line([(x+dx,y) for x,y in path], c, max(1,width), joint="curve")
    d.line([(86,119),(76,112),(67,102)], "#f1ac54", 2)
    d.line([(55,99),(42,92)], "#ffc567")
    lean.paste(crown, (2,49), crown)
    for x,y in [(70,87),(49,91),(22,88),(60,94)]:
        d.polygon([(x-8,y),(x-4,y-6),(x+4,y-4),(x+9,y),(x+6,y+3),(x-4,y+4)],"#334428")
        d.line([(x-6,y),(x-2,y-4),(x,y-2),(x+4,y-4)],"#829239", 2)
        d.line((x-5,y,x-3,y-2),"#d4ca53")
    atlas.paste(lean, (128,384))
    # The florist has the same local tile roof as the bakery and a recessed flower display.
    florist = atlas.crop((256, 0, 384, 128))
    d = ImageDraw.Draw(florist)
    d.rectangle((17, 72, 110, 122), "#382637")
    for y in (78, 99):
        d.rectangle((17,y+15,110,y+19), "#75442f", "#34202b")
        d.line((18,y+15,109,y+15), "#d38f57")
        for i in range(5):
            x = 27 + i*18
            d.polygon([(x-5,y+6),(x+6,y+6),(x+4,y+14),(x-3,y+14)],"#b66444","#462826")
            d.line((x-4,y+7,x+5,y+7),"#ffac69")
            for j in range(7):
                u, v = x + (j*5)%15-7, y + (j*i+3*j+y)%9-4
                d.line((x,y+6,u,v),"#779338",3)
                d.line((u-2,v+1,u,v-1),"#b5c854",2)
                if j%2 == 0:
                    d.line((u,v,u+2,v+1),["#fa586b","#ffce51","#ffe8d5"][(i+y)%3],3)
                    d.point((u,v-1),"#fffdd2")
    for x, y, color in [(26,81,"#ff7595"),(98,79,"#f04c68"),(60,97,"#fff7c3"),
                        (43,101,"#ffba39"),(81,98,"#f39ec2"),(63,80,"#fce384")]:
        for dx,dy in [(-5,2),(-2,-4),(3,-3),(6,1),(1,3)]:
            d.ellipse((x+dx-2,y+dy-2,x+dx+2,y+dy+2),color, "#9b4946")
            d.point((x+dx-1,y+dy-1),"#fff6c4")
    atlas.paste(florist,(256,384))
    garden_border(atlas)
    atlas.save(OUT / "frontage.png")


def garden_border(atlas):
    # A low bed of canna lilies and wild oxalis with exposed brick at the divider.
    d = ImageDraw.Draw(atlas)
    for i in range(6):
        x, y = 438, 508-i*11
        d.polygon([(x-5,y-8),(x+5,y-10),(x+11,y-4),(x+8,y+2),(x-4,y)], "#677242")
        d.rectangle((x-1,y-11,x+7,y-1), "#804331", "#593936")
        d.rectangle((x-1,y-11,x+5,y-2), "#c27a4a", "#efbc79")
    for x, y, s in [(437,448,10),(440,462,14),(435,471,7),(440,477,9),(437,491,14),(442,499,7)]:
        for dx, h, c, lit in [(-8,6,"#385747","#6b8246"),(8,8,"#28463d","#448155"),
                               (-4,12,"#476a39","#a0ad49"),(2,14,"#497941","#c8c854"),
                               (6,6,"#526b39","#adb550"),(-2,5,"#385747","#7ca84b")]:
            tip = y-h*s//10
            d.polygon([(x,y),(x+dx-2,tip+4),(x+dx,tip),(x+dx+3,tip+3)], c)
            d.line((x,y-3,x+dx,tip),lit)
        if s == 14:
            d.line((x,y,x+4,y-16),"#4b692e")
            for dx,dy in [(3,-13),(6,-15),(4,-17)]:
                d.line((x+dx,y+dy,x+dx+1,y+dy-2),"#dd4737",3)
                d.point((x+dx,y+dy-2),"#ffcf5c")


def paving(index):
    base, chip, sun, grout = (
        ("#efd8ac", "#dfc296", "#fff0cb", "#b19877"),
        ("#e7cc9e", "#d9b98b", "#ffe7ba", "#ac8765"),
        ("#f5dfb7", "#eac99a", "#fff5d2", "#c5a97e"),
        ("#efd8ac", "#dbb98c", "#fff1c8", "#b89b77"),
    )[index % 4]
    im = Image.new("RGB", (32, 32), base)
    d = ImageDraw.Draw(im)
    d.line((0, 0, 31, 0), sun)
    d.line((0, 1, 0, 30), sun)
    d.line((31, 0, 31, 31, 0, 31), grout)
    d.polygon([(30, 30), (23, 30), (24, 28), (27, 28), (28, 25), (30, 23)], chip)
    if index in (1, 4, 6):
        d.polygon([(1, 1), (13, 1), (9, 3), (6, 3), (5, 6), (1, 8)], chip)
        d.line((8, 1, 12, 1), base)
        d.line((3, 7, 6, 7), sun)
    if index == 3:
        d.line([(31, 14), (26, 16), (23, 15), (18, 20), (16, 20)], chip)
        d.line([(31, 13), (26, 15), (23, 14), (20, 17)], grout)
        d.line((24, 15, 23, 10), chip)
    if index == 5:
        for x in (4, 20):
            d.line((x, 11, x + 6, 11), chip)
            d.line((x + 1, 12, x + 3, 12), sun)
    return im


def curb(mask):
    slab = paving(0)
    edge = Image.new("RGBA", (32, 32))
    d = ImageDraw.Draw(edge)
    for y, color in enumerate(("#494448", "#998779", "#d4b491", "#f9e5c0", "#b89b78")):
        d.line((0, y, 31, y), color)
    d.line((0, 1, 0, 3), "#705e54")
    d.line((17, 2, 21, 2), "#be9c76")
    for bit in range(4):
        if mask & (1 << bit):
            slab.paste(edge, (0, 0), edge)
        edge = edge.transpose(Image.Transpose.ROTATE_270)
    return slab


def asphalt(index):
    im = Image.new("RGB", (32, 32), "#545963")
    d = ImageDraw.Draw(im)
    if index in (1, 4, 7):
        d.polygon([(0, 13), (12, 13), (16, 11), (25, 10), (25, 15), (21, 18), (8, 19)], "#4c505b")
        d.line((8, 19, 20, 19), "#666a6d")
    if index == 3:
        d.line([(0, 8), (5, 9), (9, 7), (13, 9), (16, 9), (21, 14), (28, 13)], "#47474e")
        d.line([(9, 8), (7, 12), (2, 15)], "#51515a")
        d.line((20, 15, 24, 15), "#807e7f")
    if index == 5:
        d.ellipse((4, 5, 26, 25), "#484753", "#818082")
        d.ellipse((6, 7, 24, 23), "#737077", "#363541")
        for x in range(10, 22, 3):
            d.line((x, 11, x, 19), "#393944")
            d.line((x + 1, 11, x + 1, 18), "#97918e")
    return im


def garden(index):
    im = Image.new("RGB", (32, 32), "#929f55")
    d = ImageDraw.Draw(im)
    if index in (1, 2, 5, 6):
        d.polygon([(0,14),(8,14),(11,11),(21,10),(25,16),(30,17),
                   (23,22),(17,21),(14,24),(5,22)], "#9da957")
        d.line((12,13,16,13), "#b0b658")
    motifs = [[], [(8, 7)], [(20, 22)], [(12, 19), (19, 21)], [],
              [(5, 18), (15, 12)], [(23, 11)], [(9, 22)]]
    for x, y in motifs[index]:
        d.polygon([(x-5,y), (x,y-3), (x+6,y-2), (x+8,y+1), (x-1,y+2)], "#798c48")
        for dx, h in [(-4, 3), (-2, 5), (1, 4), (4, 2)]:
            d.line((x, y, x+dx, y-h), "#536b40")
            d.line((x+1, y-1, x+dx+1, y-h-1), "#dee576")
        if index == 3:
            d.line((x-4, y-4, x-2, y-4), "#fff3c3")
            d.point((x-3, y-5), "#ffb43a")
    return im


def terrain():
    sheet = Image.new("RGBA", (256, 256))
    for i in range(8):
        for row, tile in enumerate([paving(i), curb(i), curb(i+8), asphalt(i), garden(i)]):
            sheet.paste(tile, (32*i, 32*row))
        road = asphalt(0)
        d = ImageDraw.Draw(road)
        if i in (2, 3):
            d.rectangle((4, 14, 25, 16), "#e9bb68")
            d.line((4, 14, 9, 14), "#ac9266")
            d.line((20, 16, 22, 16), "#79716c")
        if i in (4, 5):
            for x in (3, 15, 27):
                d.rectangle((x-2, 0, x+3, 31), "#e8dabf")
                d.line((x-2, 7+x//3, x-1, 11+x//3), "#aca79e")
        if i in (3, 5):
            road = road.transpose(Image.Transpose.ROTATE_90)
        sheet.paste(road, (32*i, 160))
        # Chipped and grassed transition lips. Rotate the same profile at corners.
        strip = Image.new("RGBA", (32, 32))
        d = ImageDraw.Draw(strip)
        d.polygon([(0, 0), (31, 0), (31, 3), (22, 4), (21, 6), (13, 6),
                   (9, 9), (4, 9), (3, 5), (0, 4)], "#cfaf7c")
        d.polygon([(0, 0), (31, 0), (31, 2), (18, 2), (14, 4), (8, 4),
                   (6, 6), (3, 2), (0, 2)], "#929f55")
        for x in (2, 9, 12, 23, 24, 30):
            d.line((x, 1, x-1, x%5+2), "#849449")
        if i >= 4:
            strip = ImageOps.mirror(strip)
        strip = strip.rotate(-90 * (i % 4))
        sheet.paste(strip, (32*i, 192))
    d = ImageDraw.Draw(sheet)
    # Rain drain, pairs of sandals, scattered petals under the house vine.
    d.rounded_rectangle((3,232,28,245), 2, "#514951", "#372e39")
    for x in range(5,28,3):
        d.line((x,234,x,243),"#857972")
        d.point((x,234),"#d5bd93")
    d.line((5,238,27,238),"#39303a")
    d.line((5,239,27,239),"#968a76")
    for x, y in [(43,236),(49,237)]:
        d.rounded_rectangle((x,y,x+4,y+8), 2, "#543638", "#342633")
        d.line((x,y+3,x+3,y+3),"#ce6447",2)
        d.point((x+1,y+2),"#ffb882")
    for x,y in [(70,245),(74,241),(78,235),(80,240),(83,243),(89,232),(70,237)]:
        d.line((x,y,x+2,y),"#b05141")
        d.line((x,y-1,x+1,y-1),"#f6787e")
    sheet.save(OUT / "street.png")


if __name__ == "__main__":
    cutouts()
    terrain()
