"""Native pixel light maps. Run python -B tools/generate_lighting.py (Pillow)."""
from math import hypot
from pathlib import Path
from PIL import Image
from generate_interiors import Pixels, books, plant

OUTPUT = Path(__file__).resolve().parents[1] / "assets" / "lighting"


def fade(t):
    t = min(1, max(0, t))
    return 1 - t*t*(3-2*t)


def bands(value, count=24):
    return round(255 * round(min(1, max(0, value))*count)/count)


def cookie(kind):
    # Alpha is irradiance. The same fixture origin can illuminate the wall
    # behind it, the threshold below it and a much wider patch of pavement.
    tex = Image.new("RGBA", (192, 192))
    for y in range(-96, 96):
        for x in range(-96, 96):
            halo = fade(hypot(x, y)/74)
            if kind == "gate":
                # Two silk lanterns, high star and the pool between the bamboo posts.
                silk = fade(hypot((abs(x)-30)/32, (y-5)/34))
                star = fade(hypot(x/50, (y+32)/32))
                floor = fade(hypot(x/84, (y-44)/38))
                guest = fade(hypot((x-60)/27, (y-9)/38))
                value = 0.65*silk + 0.51*star + 0.68*floor + 0.15*halo + 0.55*guest
            elif kind == "eaves":
                dx = min(abs(x), abs(abs(x)-31))
                paper = fade(hypot(dx/25, y/26))
                plaster = fade(hypot(x/75, (y-17)/43))
                value = (0.45*paper + 0.52*plaster + 0.20*fade(hypot(x/63, (y-60)/34))
                         + 0.23*fade(hypot(x/73, (y+24)/11)))
            elif kind == "cart":
                # Underside of the awning at y=0. The counter blocks direct light.
                shade = fade((abs(x)-25)/16) * fade(-y/6) * fade((y-15)/8)
                apron = fade(hypot(x/48, (y-25)/35))
                floor = fade(hypot((x+8)/87, (y-59)/36))
                value = 0.44*shade + 0.16*apron + 0.76*floor + 0.10*halo
            elif kind == "feast":
                tea = fade(hypot((x+54)/41, (y+7)/27))
                guest = fade(hypot((x-59)/33, (y-9)/34))
                value = (0.42*fade(hypot(x/87, (y+4)/23)) + 0.55*tea + 0.52*guest
                         + 0.42*fade(hypot(x/85, (y-30)/37)))
            elif kind == "street":
                # Pole anchors sit at the curb. Leave the opposite sidewalk dark.
                pavement = fade(hypot(x/92, (y-7)/48))
                core = fade(hypot(x/39, (y+4)/30))
                value = 0.55*pavement + 0.27*core + 0.12*halo
            elif kind == "lantern":
                value = 0.78*fade(hypot(x, y-8)/54) + 0.22*fade(hypot(x, y-7)/18)
            else:
                kitchen = kind == "kitchen"
                throw = 36 if kitchen else 58
                width = 47 if kitchen else 65
                # The edge of the metal shade casts a little fan on the plaster.
                cone = fade((abs(x)-6-y*0.61)/19)*fade((y-18)/56)*fade(-y/10)
                spill = fade(hypot(x/width, (y-throw)/35))
                value = 0.34*halo + 0.38*cone + 0.60*spill + 0.17*fade(hypot(x, y)/19)
            tex.putpixel((x+96, y+96), (255, 255, 255, bands(value)))
    return tex


def moonlight():
    # World-space cutouts around the roofs. Oblique gaps between buildings
    # carry light across the stone, with brighter lips on the kerb and tiles.
    tex = Image.new("RGBA", (704, 384))
    for py in range(tex.height):
        y = py + 359
        for px in range(tex.width):
            x = px + 112
            edge = fade((abs(px-352)-215)/136)*fade((abs(py-192)-101)/90)
            u = x - (y-500)*0.62
            shaft = max(fade(abs(u-372)/75), 0.72*fade(abs(u-191)/58),
                        0.93*fade(abs(u-573)/92))
            light = 0.18 + 0.4*shaft
            # Cool ridges above three warm shopfronts.
            for left, right, ridge, sill in ((287, 385, 465, 572), (415, 510, 449, 543),
                                             (514, 603, 478, 568)):
                if left <= x <= right and ridge <= y <= sill:
                    light *= 1.4 if y < ridge + 15 else 0.18
                    if y == ridge + 1:
                        light += 0.28
            if 561 <= y < 640:
                light += 0.39*fade(hypot((x-452)/118, (y-610)/34))
            if y in (418, 632, 633) or (y % 32 == 1 and x % 32 < 22 and y > 580):
                light += 0.22*shaft
            tex.putpixel((px, py), (255, 255, 255, bands(light*edge, 32)))
    return tex


def corona():
    tex = Image.new("RGBA", (48, 48))
    for y in range(48):
        for x in range(48):
            strength = fade(hypot(x-24, y-24)/24)
            tex.putpixel((x, y), (255, 255, 255, bands(strength**1.6, 12)))
    return tex


def festival():
    for name in ("gate", "eaves", "cart", "feast"):
        cookie(name).save(OUTPUT / f"{name}.png")
    moonlight().save(OUTPUT / "moonlight.png")
    corona().save(OUTPUT / "corona.png")


def fixtures():
    # Each fitting sits in a 16x16 cell. Copper shade, pleated silk, enamel strip.
    sheet = Image.new("RGBA", (48, 16))
    palette = "291e2c 68423f aa4a37 e87839 ffaf48 ffda75 fff2b6 fffde2 607898 afe1c3".split()
    rgb = [tuple(bytes.fromhex(c))+(255,) for c in palette]
    patterns = [
        ["......0000......", "......1221......", ".....013310.....",
         "....01244210....", "...0123333210...", "..012221112210..",
         ".01111111111110.", "...0456666540...", "....15777751....",
         ".....146641.....", "......1111......"],
        ["......0110......", ".....014410.....", "....12222221....",
         "...1223443221...", "..123453354321..", "..134654456431..",
         "..145675576541..", "..145675576541..", "..134654456431..",
         "..123453354321..", "...1223443221...", "....12222221....",
         ".....014410.....", ".......33.......", "......3433......", "......3.33......"],
        ["..00........00..", "..18........18..", ".08888888888880.",
         "1899999999888881", "0111111111111110", ".15666666666651.",
         "..677777777776..", "...4555555554..."]]
    for slot, pattern in enumerate(patterns):
        for y, row in enumerate(pattern):
            for x, code in enumerate(row):
                if code != ".":
                    sheet.putpixel((slot*16+x, y), rgb[int(code)])
    return sheet


def interior(shop):
    # Data texture. Red = daylight through shutters. Green = ceiling bounce.
    # Blue = desk lamp or fridge up to 127, 255 identifies the window glass.
    size = (448, 256) if shop else (384, 240)
    window = 230 if shop else 132
    tex = Image.new("RGB", size)
    # Reuse the actual sill silhouettes so glass shading never cuts into leaves.
    sill = Pixels(*size, alpha=True)
    plant(sill, 245 if shop else 149, 43)
    if not shop:
        books(sill, 186, 42, 2)
    for y in range(7, size[1]-19):
        for x in range(15, size[0]-15):
            if shop:
                ceiling = max(fade(hypot((x-314)/158, (y-111)/122)),
                              0.86*fade(hypot((x-133)/153, (y-82)/127)))
                extra = fade(hypot((x-58)/68, (y-155)/53))
                if 38 <= x <= 75 and 117 <= y <= 155:
                    extra = 1
                if 81 <= x <= 116 and 158 <= y <= 184:
                    extra *= 0.45
            else:
                ceiling = fade(hypot((x-173)/171, (y-115)/130))
                extra = fade(hypot((x-232)/72, (y-81)/57))
                # Edge of the shade and the narrow shadow beneath the desk.
                if y >= 71 and abs(x-232) < 10+(y-71)*0.71:
                    extra *= 1.3
                if 222 <= x <= 271 and 91 <= y <= 103:
                    extra *= 0.28
            if abs(x-size[0]//2) < 26 and y > size[1]-54:
                ceiling = max(ceiling, 0.44*fade(abs(x-size[0]//2)/27))
            dx, dy = x-window, y-48
            glass = (3 <= dx <= 72 and 13 <= y <= 40
                     and not (25 <= dx <= 27 or 49 <= dx <= 51 or 24 <= y <= 26))
            # The potted plant and books sit inside on the sill.
            if glass and sill.image.getpixel((x, y))[3]:
                glass = False
            sun = 0
            if 0 <= dy <= 87:
                # Raised tabletops intercept the light before it reaches the tile.
                if not shop and 151 <= x <= 217 and 98 <= y <= 133:
                    dy = dy+11 if y <= 118 else 100
                if shop and 306 <= x <= 401 and 90 <= y <= 139:
                    dy = dy+13 if y <= 114 else 100
                u = dx - dy//2
                if 0 <= u < 73 and 2 <= u%24 <= 22 and dy not in (35,36,37,38):
                    sun = fade((dy-29)/59)*(0.78 if u%8 == 0 else 1)
            tex.putpixel((x, y), (bands(sun), bands(ceiling, 32),
                                  255 if glass else bands(extra)//2))
    return tex


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    festival()
    for name in ("street", "lantern", "porch", "kitchen"):
        cookie(name).save(OUTPUT / f"{name}.png")
    fixtures().save(OUTPUT / "fixtures.png")
    interior(False).save(OUTPUT / "house.png")
    interior(True).save(OUTPUT / "shop.png")
