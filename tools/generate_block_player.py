"""Hand-pixelled 40x40 pilot player. Keep the original blink and walk frame order."""
from pathlib import Path
from PIL import Image, ImageColor, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "assets" / "block"
INK = "#291e2c"
PALETTE = dict(zip("xhjkrtscfw", [
    INK, "#443041", "#68423f", "#a46849", "#c17a57", "#f2ae74", "#ffda94",
    "#ea8362", "#fff3cf", "#302c40",
]))
HAIR = [
    ".....xx...xx....",
    "...xxjjxxxjhxx..",
    "..xjjkjjjjjhhhx.",
    ".xjkkjjjhhjjhhx.",
    ".xjjjjjhhhhhhjhx",
    "xjjjhhjhhhjhhhhx",
]
FRONT = [
    "xhhhjsjhhsjhhhhx",
    "xhhjsthhsttjhhxx",
    "xhhttshsssssthx.",
    ".xhrrrrsssrrthx.",
    ".rtsfxsssfxsstr.",
    ".xrctxsssxtcrrx.",
    "..xxsstttttsxx..",
    "....xrttttrx....",
    ".....xxxxxx.....",
]
SIDE = [
    "xhhjjhhhjjttjhhx",
    "xhhhhhhhjsttthx.",
    "xhhhhhhhtsssshx.",
    ".xhhhhrthssrrsx.",
    ".xhhhxsrtsssxtx.",
    "..xhhxtrtsscxtx.",
    "...xhhhrtttttx..",
    "....xxxrrttxx...",
    ".......xxxx.....",
]
BACK = [
    "xhhjjhhjjjhhhhhx",
    "xhjhhjhhhhhjjhhx",
    "xhhhhhhhhhhhhhhx",
    ".xhhhhhhhhhhhhx.",
    ".rhhhhjhhhjhhhr.",
    ".xrhjhhhhhhhhrx.",
    "..xxhhhhhhhhxx..",
    "....xxhxxhxx....",
    "......xxxx......",
]


def portrait(im, direction, y, blink):
    side = direction in ("left", "right")
    rows = HAIR + (SIDE if side else BACK if direction == "up" else FRONT)
    for row, pixels in enumerate(rows):
        for col, token in enumerate(pixels):
            if token == ".":
                continue
            if blink and row in (10, 11) and token in "xf" and (
                (side and col == 12) or (not side and direction == "down" and col in (5, 9))
            ):
                token = "x" if row == 10 else "t"
            if blink and row == 10 and direction == "down" and col in (4, 8):
                token = "x"
            x = 15-col if direction == "left" and row >= 6 else col
            im.putpixel((12+x, y+row), ImageColor.getrgb(PALETTE[token]))


def leg(d, x, foot, dx, far):
    shoe = x+dx
    cuff = "#465476" if far else "#627a92"
    d.line((x, 25, shoe, foot-2), INK, 6)
    d.line((x, 25, shoe, foot-2), "#33344b", 4)
    d.line((x-1, 25, shoe-1, foot-3), cuff, 2)
    toe = shoe + (1 if dx > 0 else -1)
    d.rectangle((toe-2, foot-2, toe+2, foot), INK)
    d.line((toe-1, foot-1, toe+1, foot-1), "#e8c48d" if far else "#fff5ce")
    d.point((toe-1, foot-2), "#b76441")


def arm(d, x, y, dx):
    d.line((x, y, x+dx, y+6), INK, 5)
    d.line((x, y, x+dx, y+6), "#d2845b", 3)
    d.line((x, y, x+dx//2, y+3), "#fff2cd", 3)
    d.line((x+dx//2-1, y+3, x+dx//2+1, y+3), "#d4573c")
    d.line((x+dx-1, y+5, x+dx, y+6), "#ffca80")


def frame(direction, i):
    im = Image.new("RGBA", (40, 40))
    d = ImageDraw.Draw(im)
    side = direction in ("left", "right")
    sign = -1 if direction == "left" else 1
    phase = [0, 0, -4, -2, 2, 4, 2, -2][i]
    y = 2 + int(i in (2, 5))
    d.ellipse((10, 32, 31, 36), (36, 23, 42, 91))
    d.ellipse((14, 33, 27, 35), (36, 23, 42, 139))
    if side:
        leg(d, 18, 34-int(i in (3, 4))*2, -phase*sign, True)
        leg(d, 21, 34-int(i in (6, 7))*2, phase*sign, False)
        arm(d, 20+sign*3, y+16, sign*phase)
    else:
        for side_sign in (-1, 1):
            step = phase*side_sign
            leg(d, 20+3*side_sign, 34-max(0, step//2), side_sign if step == -4 else 0, step > 0)
            arm(d, 20+6*side_sign, y+16+round(step/4), side_sign)
    d.polygon([(14,y+22),(15,y+16),(18,y+13),(22,y+13),(25,y+16),
               (26,y+23),(23,y+24),(15,y+24)], "#bd805c", INK)
    d.polygon([(16,y+16),(22,y+15),(23,y+19),(21,y+21),
               (24,y+22),(16,y+22)], "#fff1cb")
    d.line((17, y+15, 22, y+15), "#c44238", 2)
    d.point((17, y+21), "#dfb077")
    if side:
        bag = 20-5*sign
        d.rounded_rectangle((bag-3,y+15,bag+2,y+23), 2, "#9d3f30", INK)
        d.line((bag-2,y+17,bag+1,y+17), "#ff9354")
        arm(d, 20, y+16, -phase*sign)
    else:
        back = direction == "up"
        d.line((16 if back else 24, y+15, 24 if back else 16, y+22), "#733632", 2)
        x = 22 if back else 13
        d.rectangle((x,y+20,x+5,y+24), "#aa3a2d", INK)
        d.line((x+1,y+21,x+4,y+21), "#fc9058")
        d.point((x+3,y+22), "#ffdf86")
    portrait(im, direction, y, i == 1)
    assert im.getbbox()[3] == 37 and im.getbbox()[1] in (2, 3)
    return im


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    sheet = Image.new("RGBA", (320, 160))
    for row, direction in enumerate(("down", "left", "right", "up")):
        for col in range(8):
            sheet.paste(frame(direction, col), (col*40, row*40))
    sheet.save(OUT / "player.png")
