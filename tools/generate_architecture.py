"""Build native-pixel outdoor structures for scripts/architecture.gd."""
from PIL import Image, ImageDraw, ImageOps
from generate_block_art import SOURCE, OUT, pixel_cutout

# Town and civic sheets are separate original sources. All frames sit on y=128.
TOWN = [
    ((4, 0, 418, 412), (98, 102)), ((436, 0, 837, 412), (94, 118)),
    ((858, 0, 1254, 412), (96, 111)), ((2, 419, 414, 825), (96, 106)),
    ((427, 420, 832, 825), (96, 104)), ((849, 423, 1254, 825), (96, 98)),
    ((0, 839, 418, 1254), (102, 96)), ((423, 833, 830, 1254), (99, 98)),
    ((840, 842, 1254, 1254), (96, 95)),
]
CIVIC = [
    ((0, 0, 617, 408), (128, 105)), ((623, 0, 1254, 410), (128, 69)),
    ((0, 412, 614, 844), (128, 85)), ((622, 410, 1254, 844), (96, 63)),
    ((0, 852, 616, 1254), (96, 57)), ((622, 846, 1254, 1254), (41, 36)),
]
INK = "#291e2c"


def repaint(part, height, condition, ramp):
    """Change a single material using a four-step value ramp."""
    out = part.copy()
    for y in range(height):
        for x in range(out.width):
            r, g, b, a = part.getpixel((x, y))
            if a and condition(r, g, b):
                value = min(3, (r + 2*g + b) // 227)
                out.putpixel((x, y), (*ramp[value], 255))
    return out


def drain(part, x, y):
    d = ImageDraw.Draw(part)
    for offset, color in enumerate((INK, "#aec1bd", "#696874", "#442e33")):
        a = x + offset
        d.line([(a+4,y),(a+4,y+4),(a,y+8),(a,part.height-8),(a+2,part.height-6)],color)
    for v in (y+10, part.height-22):
        d.rectangle((x-1,v,x+4,v+2), "#5a4544", INK)
        d.line((x,v,x+2,v), "#deb678")


def doorstep(part, x):
    d = ImageDraw.Draw(part)
    h = part.height
    for i, c in enumerate(("#ffe0a0","#cd996a","#886057","#edbf84","#ab7d58","#674644",INK)):
        w = 13 + i // 3
        d.line((x-w,h-7+i,x+w,h-7+i),c)
    d.line((x-9,h-7,x-9,h-6),"#a66d4c")
    d.line((x+6,h-4,x+6,h-3),"#925e47")
    for u in (x+6, x+10):
        d.rounded_rectangle((u,h-6,u+3,h-2),1,"#a8593e",INK)
        d.line((u+1,h-5,u+2,h-5),"#ffd478")


def plaster(part, x, y):
    """A patch at the damp base of the wall with two exposed courses of brick."""
    d = ImageDraw.Draw(part)
    for i, line in enumerate(("  +", " +:#", "  :##+", " +---:+", " :##:#", ".#---:", "m..m..m")):
        for j, token in enumerate(line):
            if token != " ":
                d.point((x+j,y+i), {"+":"#ffdfaa", ":":"#966346", "#":"#b46c47",
                    "-":"#deb07c", ".":"#765846", "m":"#79723e"}[token])


def build():
    frames = []
    for filename, specs in (("town", TOWN), ("civic", CIVIC)):
        src = Image.open(SOURCE / (filename + ".png")).convert("RGBA")
        for crop, size in specs:
            frames.append(pixel_cutout(src, crop, size, 68))
    # Tarp edge, a reinforced seam and two timber struts. The goods stay on Props.
    tarp = pixel_cutout(src, (3, 865, 615, 1045), (96, 27), 38)
    d = ImageDraw.Draw(tarp)
    d.line((13,1,81,1),"#f9cf8c")
    for x in (10,83):
        d.line((x,1,x,5),INK,3)
        d.line((x,1,x,4),"#cf9763")
    rust = [(69,40,47),(139,55,44),(199,85,54),(254,151,86)]
    jade = [(33,42,53),(35,79,79),(55,123,110),(117,179,149)]
    zinc = [(45,41,57),(67,74,98),(104,119,139),(158,169,181)]
    ochre = [(76,45,38),(139,81,44),(205,141,67),(252,202,111)]
    cool = lambda r,g,b: b > r + 5
    warm = lambda r,g,b: r > g + 22 and r > b + 24
    frames += [repaint(tarp,27,cool,c) for c in (rust,ochre,jade)]
    # Interchangeable roof treatments, recessed steps, external plumbing.
    frames.append(repaint(frames[0],31,cool,rust))
    frames.append(repaint(frames[1],25,warm,zinc))
    frames.append(repaint(frames[2],111,lambda r,g,b: b > r-6 and g > r-10,jade))
    frames.append(repaint(frames[6],37,warm,zinc))
    frames.append(repaint(frames[7],27,cool,rust))
    frames.append(repaint(frames[10],25,lambda r,g,b: g > r+8,zinc))
    for i in (0,18):
        doorstep(frames[i],48)
    for i in (1,19):
        doorstep(frames[i],45)
    for i,x,y in [(18,4,30),(19,2,21),(2,1,31),(20,90,31)]:
        drain(frames[i],x,y)
    for i,x,y in [(1,12,107),(2,7,100),(20,6,101),(19,77,107)]:
        plaster(frames[i],x,y)
    # Red pennant with a five-point yellow star at the native resolution.
    flag = ImageDraw.Draw(frames[9])
    flag.polygon([(65,6),(71,7),(77,10),(77,18),(70,16),(65,15)],"#c62b28")
    flag.polygon([(71,8),(72,11),(75,11),(73,12),(74,15),(71,13),
                  (69,15),(70,12),(67,11),(70,11)],"#ffe27e")
    # Leave room above the arch for the market cart and its display.
    gate = frames[12]
    frames[12] = Image.new("RGBA",(96,47))
    frames[12].paste(gate.crop((0,0,96,29)))
    frames[12].paste(gate.crop((0,45,96,63)),(0,29))
    # Keep the grocery's family resemblance but change roof and fabric colours.
    grocer = Image.open(OUT/"frontage.png").convert("RGBA").crop((138,12,246,128))
    frames.append(repaint(grocer,63,warm,jade))
    # Freestanding noodle counter and coffee stand have no second floor.
    frames.append(frames[5].crop((0,25,96,98)))
    frames.append(ImageOps.mirror(frames[8]).resize((70,62),Image.Resampling.NEAREST))
    # Low ridge at the two town-centre motorcycle bays.
    compact = pixel_cutout(Image.open(SOURCE/"town.png").convert("RGBA"), TOWN[1][0], (94,95), 68)
    doorstep(compact,45)
    frames.append(compact)
    sheet = Image.new("RGBA", (512, 896))
    for i, part in enumerate(frames):
        sheet.paste(part, (128*(i%4)+64-part.width//2,128*(1+i//4)-part.height), part)
    # The small school gate reuses the masonry of the market gateway.
    pillar = gate.crop((3,25,19,63))
    cap = ImageDraw.Draw(pillar)
    cap.rectangle((0,0,15,7), (0,0,0,0))
    cap.rectangle((4,1,11,7), "#fed389", INK)
    cap.line((5,2,5,6),"#fff1c3")
    cap.line((9,3,9,6),"#da8947")
    cap.line((3,1,12,1),INK)
    cap.line((5,0,10,0),"#85473c")
    cap.rectangle((0,7,15,10),"#934530",INK)
    cap.line((1,8,13,8),"#ffad65")
    sheet.paste(pillar,(0,384),pillar)
    # Enamel plaque and modular 3x5 numerals in the clear space over the tarps.
    d = ImageDraw.Draw(sheet)
    d.rectangle((0,512,10,520), "#224261", INK)
    d.line((1,513,9,513), "#77abb1")
    for digit,rows in enumerate(((7,5,5,5,7),(2,6,2,2,7),(7,1,7,4,7),(7,1,7,1,7),
                                 (5,5,7,1,1),(7,4,7,1,7),(7,4,7,5,7),(7,1,2,2,2),
                                 (7,5,7,5,7),(7,5,7,1,7))):
        for y,bits in enumerate(rows):
            for x in range(3):
                if bits & (4 >> x):
                    d.point((16+digit*4+x, 512+y),"#fff2ce")
    sheet.save(OUT/"architecture.png")


if __name__ == "__main__":
    build()
