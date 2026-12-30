"""Draw the original Phố Nhà Mình skin. Run python -B tools/generate_interface.py."""
from math import hypot
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "ui" / "neighborhood"
INK, BARK, CLAY, WOOD, GOLD, SUN, IVORY = "#291E2C #5B3336 #944531 #BF7343 #EDA852 #FFD889 #FFF0C2".split()
DEEP, PINE, JADE, MINT = "#152331 #1C3539 #34605A #77A989".split()
RED = "#BB3930"


def panel(tones, size=32, studs=False):
    # Borders are sliced outside the central 2x2 texels. Each ridge has a
    # lit lip and a separate darker lower face, never a stretched gradient.
    image = Image.new("RGBA", (size, size))
    pen = ImageDraw.Draw(image)
    end = size - 1
    for i, (hi, lo) in enumerate(tones):
        a, b = i, end-i
        cut = max(1, min(4, size//6)-i)
        pen.polygon([(a+cut,a),(b-cut,a),(b,a+cut),(b,b-cut),(b-cut,b),
                     (a+cut,b),(a,b-cut),(a,a+cut)], fill=lo)
        pen.line([(a,b-cut),(a,a+cut),(a+cut,a),(b-cut,a)], fill=hi)
    if studs:
        for x in (5,end-5):
            for y in (5,end-5):
                pen.polygon([(x-3,y),(x,y-3),(x+3,y),(x,y+3)], BARK)
                pen.polygon([(x-2,y),(x,y-2),(x+2,y),(x,y+2)], GOLD)
                pen.point((x,y), CLAY)
                pen.point((x-1,y-1), IVORY)
    return image


def save(name, image):
    image.save(OUT / (name + ".png"))


def surfaces():
    ink = (INK, INK)
    save("cabinet", panel([ink, (SUN,BARK), (WOOD,CLAY), (CLAY,BARK), ink,
                                      (MINT, JADE), (PINE,PINE)], studs=True))
    save("inset", panel([(DEEP,JADE), ("#101E29","#101E29"), ("#17292E","#17292E")], 16))
    save("plaque", panel([ink, (GOLD,BARK), (BARK,CLAY), ("#244044","#244044")], 20))
    save("key", panel([ink, (IVORY,WOOD), (SUN,SUN)], 12))
    save("tag", panel([ink, (SUN,WOOD), ("#9F3B32","#9F3B32")], 20))
    for name, top, face, bottom in (
        ("jade", "#6FA68A", "#335953", "#1A3337"),
        ("hover", "#99CE9B", "#417367", "#234443"),
        ("down", DEEP, "#243C3B", JADE),
        ("brass", IVORY, "#F5C574", WOOD),
        ("lit", "#FFFADE", SUN, GOLD),
        ("pressed", WOOD, "#E7AA58", SUN),
        ("disabled", "#4A5653", "#293B3E", DEEP),
    ):
        save(name, panel([ink, (top,bottom), (face,bottom), (face,face)], 16))
    # Cream paper with a double-rule, worn folds and a restrained plum ornament.
    paper = panel([ink, (SUN,BARK), (WOOD,CLAY), (IVORY,GOLD),
                            ("#F5CF87","#EDBE71"), ("#FAE4AD","#FAE4AD")], 48)
    d = ImageDraw.Draw(paper)
    for x, dx in ((7,1),(40,-1)):
        for y, dy in ((7,1),(40,-1)):
            d.line([(x,y+7*dy),(x,y),(x+7*dx,y)], "#D59859")
            for a,b in ((3,3),(6,3),(3,6)):
                d.point((x+a*dx,y+b*dy), "#D59859")
            d.line([(x+dx*8,y+dy),(x+dx*12,y+dy)], "#FFEEC4")
    save("paper", paper)


def hud_actions():
    # Four 16px glyphs. Brass cog, tiled roof, dismiss and confirm.
    strip = Image.new("RGBA", (64, 16))
    d = ImageDraw.Draw(strip)
    for x, y in [(6, 1), (6, 11), (1, 6), (11, 6), (2, 2), (10, 2), (2, 10), (10, 10)]:
        end = 3 if x == 6 or y == 6 else 2
        d.rectangle((x, y, x+end, y+end), GOLD)
        d.line((x, y, x+end, y), IVORY)
    d.ellipse((3, 3, 12, 12), GOLD)
    d.ellipse((3, 3, 12, 11), SUN)
    d.arc((3, 3, 12, 12), 180, 270, IVORY)
    d.ellipse((5, 5, 10, 10), PINE, WOOD)
    d.line((6, 10, 9, 10), IVORY)
    d.rectangle((19, 7, 28, 13), SUN)
    d.rectangle((19, 7, 28, 9), WOOD)
    d.rectangle((22, 10, 24, 13), BARK)
    d.rectangle((26, 10, 27, 11), JADE)
    d.polygon([(17, 7), (23, 1), (24, 1), (30, 7), (30, 8), (17, 8)], RED)
    d.line([(17, 7), (23, 1), (24, 1), (30, 7)], SUN)
    d.line((17, 8, 30, 8), GOLD)
    d.line((21, 5, 25, 5), "#F07A41")
    for points, hi, lo in [
        ([(36, 4), (43, 11)], IVORY, WOOD),
        ([(43, 4), (36, 11)], IVORY, WOOD),
        ([(50, 8), (54, 12), (61, 4)], "#BEF7AD", JADE),
    ]:
        d.line([(x, y+1) for x, y in points], lo, 3)
        d.line(points, hi, 3)
    # One-pixel silhouette against the jade button.
    result = Image.new("RGBA", strip.size)
    for dx, dy in [(0, 1), (-1, 0), (1, 0), (0, -1)]:
        result.paste(INK, (dx, dy, 64+dx, 16+dy), strip.getchannel("A"))
    result.alpha_composite(strip)
    save("hud_actions", result)


def slot():
    tile = panel([(INK,INK), (IVORY,BARK), (GOLD,WOOD), (WOOD,CLAY),
                          ("#D99752",SUN), ("#F4CC85","#F4CC85")])
    d = ImageDraw.Draw(tile)
    d.line((5,6,25,6), "#FAD994")
    d.line((6,7,6,16), "#FBD590")
    d.line((7,25,24,25), "#E7B572")
    for x, y in [(23,8), (24,9), (8,22), (10,21), (9,23)]:
        d.point((x,y), "#E9B676")
    save("slot", tile)
    save("active", panel([(INK,INK), (IVORY,BARK), (MINT,JADE), (JADE,PINE),
                          ("#68AB97","#BCEDD1"), ("#98D6B3","#98D6B3")]))
    # A red lacquer rim plus four white corner marks for the selected cell.
    image = Image.new("RGBA", (32,32))
    d = ImageDraw.Draw(image)
    for i, c in enumerate((INK, RED, "#FB6140", IVORY)):
        d.rounded_rectangle((i,i,31-i,31-i), max(1,4-i), outline=c)
    for x, dx in [(2,1),(29,-1)]:
        for y, dy in [(2,1),(29,-1)]:
            d.line([(x,y+dy*6),(x,y),(x+dx*6,y)], IVORY, 2)
    save("selected", image)


def emblems():
    # Twenty-four-pixel enamel badges share the same brass and lacquer ramps.
    for name in ("bag", "store", "book"):
        image = Image.new("RGBA", (24,24))
        d = ImageDraw.Draw(image)
        if name == "bag":
            d.rounded_rectangle((8,1,16,9),3,WOOD,INK)
            d.rectangle((10,3,14,6),PINE,INK)
            d.rounded_rectangle((2,9,21,21),3,CLAY,INK)
            d.rounded_rectangle((4,5,19,22),3,WOOD,INK)
            d.rounded_rectangle((5,13,18,20),2,GOLD,BARK)
            d.rounded_rectangle((4,5,19,13),3,GOLD,INK)
            d.line((6,6,17,6), IVORY)
            for x in (7,14):
                d.rectangle((x,9,x+2,16), CLAY,BARK)
                d.rectangle((x,11,x+2,12), SUN)
            d.line((8,18,15,18), WOOD)
        elif name == "store":
            d.rectangle((3,7,20,21), WOOD, INK)
            d.rectangle((5,10,18,18), PINE, BARK)
            for i,c in enumerate((MINT,SUN,RED)):
                x = 6+i*4
                d.rectangle((x,14-i%2,x+2,17), c)
                d.point((x+1,13-i%2), IVORY)
            d.line((3,18,20,18), SUN)
            d.polygon([(1,9),(4,3),(19,3),(22,9)], RED, INK)
            for i in range(5):
                x = 2+i*4
                face, lip = (IVORY,GOLD) if i%2 else ("#F15E41",CLAY)
                d.polygon([(x,8),(5+i*3,4),(7+i*3,4),(x+3,8)], face)
                d.rectangle((x,9,x+3,11), INK)
                d.line((x,9,x+2,9), face)
                d.line((x,10,x+2,10), lip)
        else:
            d.rounded_rectangle((3,2,20,21),2, CLAY,INK)
            d.rectangle((5,16,19,20), IVORY,BARK)
            d.line((7,18,17,18), GOLD)
            d.rounded_rectangle((3,1,20,16),2,WOOD,INK)
            d.rectangle((6,3,18,14),RED,BARK)
            d.line((5,2,5,15), SUN)
            d.rectangle((9,5,16,9),IVORY,BARK)
            d.line((10,7,14,7),WOOD)
            d.polygon([(14,15),(17,15),(17,22),(15,20),(14,22)], MINT)
        save(name, image)


def compass():
    image = Image.new("RGBA", (96,96))
    d = ImageDraw.Draw(image)
    for y in range(96):
        for x in range(96):
            r = int(hypot(x-47.5, y-47.5))
            if 41 <= r <= 46:
                shade = [INK, BARK, GOLD, WOOD, SUN, INK] if x+y < 96 else [INK, CLAY, WOOD, BARK, CLAY, INK]
                d.point((x,y), shade[r-41])
    for x,y in [(4,47),(91,47),(47,4),(47,91),(17,17),(78,17),(17,78),(78,78)]:
        d.polygon([(x-3,y),(x,y-3),(x+3,y),(x,y+3)], SUN, INK)
        d.point((x,y), CLAY)
    d.rounded_rectangle((40,0,55,12), 3, RED, INK)
    d.line((43,1,52,1), GOLD)
    save("compass", image)


def sprig():
    # Flowering bougainvillea from the front gate, for the menu title.
    image = Image.new("RGBA", (73,43))
    d = ImageDraw.Draw(image)
    branch = [(2,38),(14,33),(24,25),(36,25),(52,12),(69,9)]
    d.line(branch, INK, 3)
    d.line([(x,y-1) for x,y in branch], WOOD)
    for x,y,s in [(16,33,1),(19,29,-1),(30,26,1),(37,23,-1),(49,16,1),(54,12,-1),(62,10,1)]:
        d.polygon([(x,y),(x+4,y+s*6),(x+12,y+s*7),(x+9,y+s*2)], "#517444", INK)
        d.line([(x+2,y+s),(x+6,y+s*3),(x+10,y+s*6)], "#B7CE63")
        d.line([(x+3,y+s*2),(x+6,y+s*5)], "#8BA14D")
    for x,y in [(16,31),(26,23),(36,27),(43,19),(39,14),(49,21),(60,8),(64,14),(54,6)]:
        for a,b in [(-3,-2),(2,-3),(0,2)]:
            d.polygon([(x,y),(x+a-3,y+b),(x+a-1,y+b-3),(x+a+3,y+b-2),
                       (x+a+3,y+b+2),(x+a,y+b+3)], "#D93E59", "#71213E")
            d.line((x+a-1,y+b-1,x+a+1,y+b-2), "#FF8A84")
        d.rectangle((x-1,y-1,x+1,y+1), GOLD, "#9D2738")
        d.point((x,y-1), IVORY)
    save("sprig", image)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    surfaces()
    hud_actions()
    emblems()
    slot()
    compass()
    sprig()
