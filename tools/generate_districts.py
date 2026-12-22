"""Prepare bottom-centred scenery, hand-drawn ground details and animated paddy tiles."""
from PIL import Image, ImageDraw, ImageOps
from generate_block_art import SOURCE, OUT, pixel_cutout

# The middle gutters are slightly narrower than the outer ones.
SIZES = [(92,68),(61,52),(48,36),(86,62),(68,55),(72,56),(65,51),(104,73),
         (53,42),(60,42),(52,41),(87,64),(55,43),(56,45),(71,42),(98,49)]
INK = "#291e2c"


def scenery():
    src = Image.open(SOURCE/"districts.png").convert("RGBA")
    # The source uses neutral white in the gutters and between the rails.
    src.putalpha(Image.frombytes("L",src.size,bytes(
        0 if min(p[:3]) > 226 and max(p[:3])-min(p[:3]) < 16 else 255
        for p in (src.get_flattened_data() if hasattr(src,"get_flattened_data") else src.getdata()))))
    parts = []
    for i, size in enumerate(SIZES):
        x, y = i%4, i//4
        xs = [(0,317,627,938,1254),(0,313,627,935,1254),
              (0,312,628,935,1254),(0,310,621,938,1254)][y]
        ys = (0,322,633,948,1254)
        parts.append(pixel_cutout(src,(xs[x],ys[y],xs[x+1],ys[y+1]),size,58))
    return parts


def new(w,h):
    im = Image.new("RGBA",(w,h))
    return im, ImageDraw.Draw(im)


def garden_fence():
    im,d = new(78,22)
    for y in [7,15]:
        d.rectangle((0,y,77,y+3),"#77412c",INK)
        d.line((0,y+1,77,y+1),"#e7a558")
    for x in range(2,78,8):
        t = (x//8*7)%4
        d.polygon([(x,21),(x,t+2),(x+2,t),(x+4,t+1),(x+4,21)],"#b57740",INK)
        d.line((x+1,t+2,x+1,19),"#ffda8a")
        for y in [7,15]:
            d.line((x,y+1,x+4,y-1),"#573540")
            d.point((x+2,y+1),"#ffdfae")
    return im


def pier():
    im,d = new(79,26)
    for x in [1,33,69]:
        d.ellipse((x-1,20,x+11,25),"#34223979")
        d.rectangle((x,3,x+8,22),"#754539",INK)
        d.line((x+1,4,x+1,20),"#ea9852")
        d.line((x+5,5,x+5,21),"#553238")
        d.ellipse((x,0,x+8,5),"#d99553",INK)
        d.line((x+2,2,x+5,2),"#ffdf99")
        d.rectangle((x-1,7,x+9,10),"#ebca8a",INK)
    for x in range(5,73):
        t = (x-5)%34/34
        y = 9+round(27*t*(1-t))
        d.line((x,y-1,x,y+1),INK)
        d.point((x,y),"#dca775")
    return im


def pennants():
    im,d = new(116,51)
    for x in (0,111):
        d.rectangle((x,0,x+4,49),"#835135",INK)
        d.line((x+1,2,x+1,47),"#ebb067")
        for y in (4,15,32,46):
            d.line((x,y,x+4,y),"#573736")
        d.rectangle((x,46,x+4,50),"#887163",INK)
    for x in range(116):
        y = int(37*x*(115-x)/(115**2))
        d.point((x,y),INK)
        if x%13==4:
            c = ["#c94f38","#e7a432","#339487","#ea8056"][x//13%4]
            d.polygon([(x,y+1),(x+8,y+1),(x+4,y+10)],c,"#5c3642")
            d.line((x+2,y+2,x+5,y+2),"#ffd98c")
    return im


def bay():
    im,d = new(114,45)
    for x in (1,110):
        d.line((x,0,x,43),"#eab56b",2)
        d.line((x,0,x,32),"#ffe6a9")
    for x in range(2,105,12):
        d.line((x,43,x+8,43),"#fff0be",2)
    for x in range(5,106,9):
        d.line((x,5,x+4,1),"#ffe6a9",2)
    return im


def trace():
    im,d = new(97,28)
    for x,y,r in [(6,12,5),(22,9,8),(41,11,7),(60,14,9),(80,15,7),(92,10,4)]:
        d.polygon([(x-r,y),(x-r+4,y-5),(x+r,y-4),(x+r,y+2),
                   (x+2,y+5),(x-r,y+3)],"#bf9d72","#835f4c")
        d.line((x-r+4,y-4,x+r-1,y-3),"#ffe1a7",2)
        d.line((x-2,y+1,x+2,y),"#d6ba89")
    return im


def drain():
    im,d = new(96,15)
    for y,c in enumerate(["#83603c","#c2904d","#f8d279","#594b35","#625338",
                          "#336255","#3c7363","#508979","#6a9c7e","#618e71",
                          "#969655","#5a592c","#b3893e","#ddb252","#74652f"]):
        d.line((0,y,95,y),c)
    for x in range(2,96,7):
        d.line((x,6+x%4,x+3+x%5,6+x%4),"#b2ce93")
        d.line((x,12,x-2,9-x%3),"#5a763d")
        d.line((x+1,12,x+2,10-x%4),"#c0bc52")
        d.point((x,2),"#916944")
    return im


def paddy(gold,variation,wind):
    im,d = new(32,32)
    dark,mid,tip,grain = (("#706022","#b28a26","#ddae39","#ffe27a") if gold else
                          ("#315034","#607932","#90ae45","#d9df70"))
    for row in range(4):
        for col in range(4):
            a = row*7+col*11+variation*17+row*col
            x,y = 3+col*8+a%3, 7+row*8
            d.line((x-3,y,x+3,y),"#322e294e")
            for j in (-3,-1,1,3):
                t = x+j+wind
                v = y-4-(a+j)%4
                d.line((x,y,t,v),dark,2)
                d.line((x,y-1,t,v-1),tip if (a+j)%3 else mid)
                if (j+a)%4==0 or gold and j==1:
                    d.line((t,v,t+2,v+1),grain)
                    d.point((t+2,v+2),tip)
    return im


def build():
    parts = scenery()
    parts.extend([garden_fence(),pier(),pennants(),bay(),trace(),drain()])
    parts += [ImageOps.mirror(parts[2]), ImageOps.mirror(parts[9]),
              ImageOps.mirror(parts[15]), ImageOps.mirror(parts[13])]
    # Ripples split the hull reflection into broken strips.
    for boat in (parts[15],parts[24]):
        im,d = new(112,21)
        for y in range(1,19,2):
            for x in range(5,93):
                if (x+5*y)%21<5:
                    continue
                r,g,b,a = boat.getpixel((x,45-y))
                if a:
                    d.point((x+6+y%5,y),(r,g,b,128-y*6))
        for x,y in [(1,3),(15,15),(38,6),(76,11),(92,2)]:
            d.line((x,y,x+13,y),"#b7e3c886")
        parts.append(im)
    # Decorative tile border, broken plaster and an oxidised drain grate.
    im,d = new(96,10)
    for x in range(0,96,12):
        d.rectangle((x,0,x+11,9),"#9e5442","#704037")
        d.line((x+1,1,x+10,1),"#f9bd7b")
        d.polygon([(x+2,5),(x+6,2),(x+10,5),(x+6,8)],"#e2b477")
        d.rectangle((x+5,4,x+7,6),"#416869")
    parts.append(im)
    im,d = new(72,27)
    for x,y in [(3,15),(11,8),(19,18),(29,19),(33,7),(45,9),(56,15),(63,18)]:
        d.line((x,y,x+5,y+1),"#4c30364b",2)
        d.line((x+1,y+2,x+4,y+2),"#ffefc883")
    for x in [6,21,56,66]:
        d.line((x,12,x+4,10),"#69682f",2)
        d.line((x+1,11,x+3,11),"#d8a442")
    parts.append(im)
    im,d = new(48,9)
    d.rectangle((0,0,47,8),"#61564a","#49383b")
    for x in range(2,46,4):
        d.line((x,2,x,6),"#332533",2)
        d.line((x+2,1,x+2,5),"#a29679")
    parts.append(im)
    im,d = new(84,15)
    for x in range(0,82,14):
        d.line((x,11,x+8,3),"#ecc379",3)
        d.line((x,11,x+8,3),"#fff1bd")
    parts.append(im)
    assert len(parts)==32
    atlas = Image.new("RGBA",(1024,640))
    for i,part in enumerate(parts):
        atlas.alpha_composite(part,(128*(i%8)+64-part.width//2,128*(i//8+1)-part.height))
    for i in range(16):
        atlas.alpha_composite(paddy(i>=8,(i//2)%4,i%2),(32*i,512))
    atlas.save(OUT/"districts.png")


if __name__ == "__main__":
    build()
