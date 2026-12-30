"""Generate native-resolution Phở Bác Năm artwork using the neighborhood cast palette."""
from pathlib import Path
from PIL import Image, ImageDraw
from generate_neighborhood_cast import INK, Person, draw_person, arm, SKIN, SKIN_SHADE, SKIN_LIGHT

ASSETS = Path(__file__).resolve().parents[1] / "assets"
NAM = Person("bac_nam", "#a2a39a", "#f4e8c5", "#c59f78", "#b2392e", "#3f5555", "shirt")
CREAM = "#fff3ce"
TEAL = "#387676"


def cook(frame):
    im = draw_person(NAM, "down", 1 if frame == 6 else 0)
    d = ImageDraw.Draw(im)
    # Folded kitchen cloth, moustache, indigo apron, embroidered pocket.
    d.polygon([(12, 9), (12, 5), (16, 3), (22, 3), (27, 5), (27, 9)], fill=CREAM, outline=INK)
    d.line((13, 7, 26, 7), "#cc6851")
    d.line((16, 15, 19, 14, 22, 15), "#665649")
    d.rectangle((15, 20, 24, 29), TEAL, INK)
    d.line((16, 20, 15, 17), TEAL)
    d.line((23, 20, 24, 17), TEAL)
    d.rectangle((18, 24, 21, 26), "#87b39c")
    d.rectangle((12, 18, 14, 24), "#f6d083")
    d.line((12, 22, 14, 22), "#bb5143")
    x, y = [(31, 27), (30, 25), (28, 23), (26, 22), (25, 22), (26, 23), (28, 25), (30, 27)][frame]
    arm(d, (25, 20), (27, y - 2), NAM.shade, (SKIN, SKIN_SHADE, SKIN_LIGHT))
    d.line((26, y - 5, x, y + 3), INK, 2)
    d.line((26, y - 5, x, y + 3), "#e2e6d3")
    d.ellipse((x-3, y, x+3, y+4), "#9cabaa", INK)
    d.line((x-1, y+1, x+1, y+1), CREAM)
    return im


def icon(name):
    im = Image.new("RGBA", (24, 24))
    d = ImageDraw.Draw(im)
    if name == "quay":
        for x, y in [(3, 5), (9, 6), (7, 2)]:
            for color, width in [(INK, 6), ("#b06225", 4), ("#eda334", 3)]:
                d.line((x, y+13, x+7, y), color, width)
            for k in range(4):
                d.line((x+k*2-1, y+12-k*4, x+k*2+1, y+13-k*4), "#ffde76")
    else:
        d.rectangle((8, 18, 15, 21), "#c2d7ca", INK)
        d.polygon([(1, 10), (22, 10), (20, 16), (16, 19), (7, 19), (3, 16)], "#d9ece2", INK)
        d.line((3, 13, 7, 16, 16, 16, 20, 13), TEAL, 2)
        d.ellipse((1, 5, 22, 15), CREAM, INK)
        d.ellipse((3, 6, 20, 13), "#c47d3c")
        for x in (6, 9, 12):
            d.arc((x, 7, x+5, 12), 10, 310, CREAM)
        for x, y in [(4, 8), (10, 5), (14, 9)]:
            d.ellipse((x, y, x+5, y+3), "#985341" if name == "pho_chin" else "#ed9081", "#713d32")
        for x, y in [(5, 6), (10, 9), (6, 12), (14, 8), (17, 6)]:
            d.rectangle((x, y, x+2, y+1), "#499347")
            d.point((x, y), "#c6eb71")
        if name == "pho_dac_biet":
            for x in [8, 13]:
                d.ellipse((x, 5, x+4, 9), "#f9c884", "#8c462a")
        d.line((16, 10, 21, 1), "#793e2d")
        d.line((18, 10, 23, 2), "#793e2d")
        for x in (7, 12):
            d.line((x, 4, x-1, 3, x, 1), CREAM)
    im.save(ASSETS / "items" / (name + ".png"))


def bed(cilantro):
    im = Image.new("RGBA", (64, 30))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((1, 14, 62, 29), radius=5, fill="#9a592e", outline="#693e28")
    d.rounded_rectangle((3, 16, 60, 26), radius=3, fill="#6c4528", outline="#c68742")
    for row in (0, 1):
        for n in range(6):
            x, y = 6 + n*9 + row*4, 18 + row*7
            d.line((x, y, x, y-5), "#e9dfa6", 2)
            for j, dx in enumerate((-4, 0, 3)):
                h = 9 + (j*5+n*3+row)%7
                d.line((x, y-2, x+dx, y-h), "#214e35", 3)
                d.line((x, y-3, x+dx, y-h), "#98c944")
                if cilantro:
                    d.ellipse((x+dx-3, y-h-1, x+dx+3, y-h+4), "#378449", "#204e33")
                    d.line((x+dx-1, y-h, x+dx+1, y-h), "#abe26b", 2)
    d.rectangle((52, 5, 54, 24), "#ac7741", INK)
    d.polygon([(53, 6), (63, 6), (60, 9), (63, 11), (53, 11)], "#ef5039", "#9d382c")
    d.line((55, 7, 59, 7), "#ffc36d")
    im.save(ASSETS / "items" / ("luong_ngo.png" if cilantro else "luong_hanh.png"))


if __name__ == "__main__":
    sheet = Image.new("RGBA", (320, 40))
    for i in range(8):
        sheet.paste(cook(i), (i*40, 0))
    sheet.save(ASSETS / "characters/bac_nam.png")
    for item in ("pho_chin", "pho_tai", "pho_dac_biet", "quay"):
        icon(item)
    bed(False)
    bed(True)
