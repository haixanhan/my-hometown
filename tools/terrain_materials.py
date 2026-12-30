"""Hand-pixelled outdoor materials at the game's 32 px grid. No resampling."""
from functools import lru_cache
from PIL import Image, ImageDraw

GRASS = "#93a052"
EARTH = "#daad71"
TAR = "#555966"
WATER = "#407c80"
PAVEMENT = {
    # sun, base, worn edge, joint
    "slab": ("#fff1c9","#efd7aa","#deb98c","#ae8f70"),
    "cement": ("#f9e6c4","#dfc9a6","#c9ae8f","#a18b78"),
    "walk": ("#ffeabd","#e6c99d","#ccab80","#997c62"),
    "sett": ("#eed6ac","#dbc29d","#ceae88","#af9074"),
    "brick": ("#deb08b","#ca8b6d","#b7775c","#995e4a"),
    "market": ("#d2dbc1","#b3bca1","#99a28c","#7b8476"),
    "slate": ("#c3d1bd","#90a9a1","#748c8b","#596d70"),
    "tile": ("#fff6cf","#f6dcab","#d4ab80","#b79070"),
}


def patch(d, x, y, w, h, c, flip=1):
    # Two chipped contours and a long, shallow facet.
    contour = [(0,4),(2,4),(2,2),(7,2),(7,1),(11,1),(11,0),(13,0),
               (13,2),(16,2),(16,4),(14,4),(14,6),(9,6),(9,8),
               (4,8),(4,7),(1,7),(1,5),(0,5)]
    d.polygon([(x+u*w//16,y+(v if flip==1 else 8-v)*h//8) for u,v in contour],c)


def tuft(d, x, y, n, tall=False):
    scale = 2 if tall else 1
    patch(d,x-6,y-2,12,3,"#728640")
    for dx,h in [(-5,3),(-3,5),(0,4),(2,6),(5,3)]:
        tip = y-(h+(n+dx)%3-1)*scale
        d.line((x+dx//2,y,x+dx,tip+1),"#445f3c",2)
        d.line((x+dx//2,y-2,x+dx,tip),"#bace5b")
        d.point((x+dx,tip),"#e1e578")
    if n in (1,6,9):
        for u,v in [(-4,-5),(2,-7),(4,-4)]:
            u,v = x+u, y+v*scale
            d.line((u-1,v,u+2,v),"#fff6c6",2)
            d.point((u,v-1),"#fffce1")
            d.point((u,v),"#f59744")


def stone(d,x,y,k=0):
    w = 3+k
    d.polygon([(x-w,y),(x-1,y-3-k),(x+w-1,y-2-k),(x+w,y+1),(x+1,y+2),(x-w,y+1)],"#815b46")
    d.polygon([(x-w,y-1),(x-1,y-3-k),(x+w-2,y-2-k),(x+1,y)],"#dbbc91")
    d.line((x-w+1,y-2,x,y-k-3),"#fff1bc")


def meadow(d,x,y,n):
    if n in (0,5,10):
        patch(d,x-14,y-5,25,10,"#b3ac61")
        patch(d,x-10,y-3,17,6,"#cfa66d")
        d.line((x-4,y,x,y),"#efcf8c")
    if n in (3,7):
        for a,b in ((-6,0),(5,5),(7,-3)):
            u,v = x+a,y+b
            d.line((u,v,u+4,v-2),"#748341",2)
            d.line((u,v-1,u+3,v-3),"#d4ad4c",2)
            d.point((u+3,v-3),"#ffe995")
    else:
        tuft(d,x,y,n)
        if n in (1,8,11):
            tuft(d,x+9,y-4,4)
            tuft(d,x+16,y+2,9 if n==1 else 8)
        if n==2:
            for u,v in ((x-7,y+2),(x-9,y),(x+4,y+4)):
                d.line((u,v,u-1,v-3),"#648444")
                d.line((u-2,v-3,u,v-4),"#ffc796",2)
                d.point((u-1,v-4),"#fff9c0")


def crack(d,x,y,dark,light):
    line = [(x,y),(x+3,y+2),(x+8,y+1),(x+10,y+4),(x+14,y+4),(x+18,y+8),(x+23,y+7)]
    d.line([(a,b+1) for a,b in line],light)
    d.line(line,dark)
    d.line([(x+10,y+4),(x+8,y+6),(x+8,y+9),(x+5,y+10)],dark)


def paving(d,kind,n):
    sun,base,chip,joint = PAVEMENT[kind]
    w,h = {"brick":(16,8),"sett":(16,16),"slate":(32,16),"market":(16,16),
           "tile":(16,16)}.get(kind,(32,32))
    for y in range(0,32,h):
        stagger = (y//h)%2 and kind in ("sett","slate","brick")
        for x in range(-w//2 if stagger else 0,32,w):
            right,bottom = x+w-1,y+h-1
            d.line([(x,bottom),(right,bottom),(right,y)],joint)
            d.line([(x,bottom-1),(x,y),(right-1,y)],sun)
            k = (n+x//w*3+y//h*5)%12
            if k in (2,5,7,9,10):
                d.polygon([(right-6,bottom-1),(right-4,bottom-2),(right-2,bottom-2),
                           (right-1,bottom-5),(right-1,bottom-1)],chip)
            if k in (0,6,8):
                d.line((x+3,y+2,x+w//2+2,y+2),chip)
                d.point((x+3,y+3),sun)
            if kind=="tile":
                d.polygon([(x,y),(x+4,y),(x,y+4)],"#cd8563")
                d.rectangle((x+6,y+6,x+9,y+9),outline=chip)
            if kind=="brick" and k==1:
                d.rectangle((x+1,y+1,right-1,bottom-1),chip)
    if w==32 and n in (1,7):
        d.polygon([(1,1),(15,1),(11,4),(7,4),(7,6),(4,6),(1,11)],chip)
        d.line((1,10,4,7),sun)
        for x,y in ((9,5),(6,7),(3,11),(12,4)):
            d.point((x,y),chip)
    if n==3 and kind not in ("brick","sett") or (kind=="cement" and n==8):
        crack(d,0,13,joint,chip)
    if kind=="walk" and n in (5,11):
        d.line((19,24,26,24),chip)
        d.line((21,25,23,25),sun)


def cover(d):
    d.ellipse((3,5,28,28),"#383644","#817779")
    d.ellipse((4,4,27,25),"#62585a","#bea688")
    d.ellipse((6,6,25,23),"#423c46","#332e38")
    for x in range(9,25,3):
        h = 6 if 10<x<22 else 4
        d.line((x,15-h,x,15+h),"#998979")
        d.line((x+1,15-h,x+1,15+h),"#665e61")
    d.line((7,15,24,15),"#302d37")
    d.line((7,14,24,14),"#c2aa88")
    for p in ((15,5),(5,14),(15,24),(26,15)):
        d.point(p,"#f5d8a7")


def road(d,n):
    if n==3:
        crack(d,4,9,"#373846","#6f7176")
    elif n in (2,7,10):
        patch(d,3,10,27,12,"#4c505b",n%2)
        d.line((10,22,18,22),"#646673")
    elif n==6:
        d.polygon([(1,7),(23,6),(25,9),(29,9),(28,24),(5,25),(2,21)],"#4d4e5a","#41424d")
        d.line((4,26,26,25),"#686771")
        d.line((19,7,24,9),"#5a5962")
    elif n in (4,8):
        d.line((4,18,18,17),"#646874")
        d.line((14,20,27,19),"#494b57")


def rice(d,n,gold):
    for j,y in enumerate(range(5,32,8)):
        d.line((0,y+1,31,y+1),"#8d873e" if gold else "#467766")
        for i,x in enumerate(range((j%2)*4,32,8)):
            k = (n*7+i*3+j*5+i*j)%13
            v = y + (k%3)-1
            if k in (0,1,2) or n==5 and j==2:
                d.line((x-2,v,x+3,v),"#baaa4d" if gold else "#93ae82")
                continue
            x += (k%3)-1
            h = v-4-k%3
            d.line((x-3,v+1,x+3,v+1),"#6f742f" if gold else "#39684f")
            d.line([(x-3,v-4),(x,v),(x+2,h)],"#788033" if gold else "#42724b",2)
            d.line((x,v-1,x-3,v-5),"#c8b649" if gold else "#9fbd54")
            d.line((x+1,v-1,x+3,h),"#dfbc54" if gold else "#7ca948")
            if gold:
                d.line((x+3,h,x+5,h+1),"#bb8536",2)
                d.line((x+2,h-1,x+4,h),"#ffe78a" if k<7 else "#ebc453")
            elif k<6:
                d.point((x-3,v-5),"#d0dd83")


def deck(d,n):
    for i,y in enumerate(range(0,32,8)):
        face,lip = [("#b6774e","#e8ac69"),("#a16344","#df9354"),("#bd865b","#edb977")][(n+i)%3]
        d.rectangle((0,y,31,y+7),face)
        d.line((0,y,31,y),lip)
        d.line((0,y+6,31,y+6),"#81492e")
        d.line((0,y+7,31,y+7),"#4b3433")
        x = (n*3+i*7)%19
        d.line((x,y+2,x+10,y+2),"#925939")
        d.line((x+5,y+4,x+16,y+4),lip)
        if (n+i)%3==1:
            d.line((x+7,y+3,x+9,y+3),"#6b4535")
        if (n+i)%4==0:
            d.line((x,y+1,x,y+6),"#58362d")
            d.point((x+2,y+3),"#372f36")
            d.point((x+2,y+2),"#f6daaf")


LANES = {"concrete":"#bdb09a", "gravel":"#bf996b", "shoulder":"#cba46e"}


def lane(d,kind,n):
    # Small groups of aggregate, with open ground around the player.
    paved = kind=="concrete"
    sun,shade = ("#d9cbb1","#a79989") if paved else ("#ebc285","#a67950")
    if n in (0,3,7,10):
        patch(d,3,4+n,22,7,"#b6a995" if paved else "#b98e61",n%2)
    for j in range(4 if paved else 13 if kind=="gravel" else 7):
        x,y = 2+(n*17+j*11)%27, 3+(n*5+j*j*3+j)%26
        d.line((x,y,x+j%3,y),shade)
        d.line((x,y-1,x+j%2,y-1),sun)
    if paved and n in (2,9):
        d.line([(4,20),(10,17),(13,17),(16,13),(21,12),(24,9)],"#978878")
        d.line((14,16,19,18),"#a49885")
        d.line((5,21,10,18),sun)
    if kind=="gravel" and n%3:
        stone(d,8+n,12+n)
    if kind=="shoulder" and n%4==1:
        tuft(d,8+n,19,n)


@lru_cache(None)
def tile(kind,n):
    bases = {"grass":GRASS,"earth":EARTH,"water":WATER,"asphalt":TAR,"young":"#648c71",
             "ripe":"#929447","pier":"#8c513b","bridge":"#8c513b","court":"#749786"}
    base = bases.get(kind) or LANES.get(kind) or PAVEMENT[kind][1]
    im = Image.new("RGB",(32,32),base)
    d = ImageDraw.Draw(im)
    if kind in LANES:
        lane(d,kind,n)
    elif kind in PAVEMENT:
        paving(d,kind,n)
    elif kind in ("young","ripe"):
        rice(d,n,kind=="ripe")
    elif kind in ("bridge","pier"):
        deck(d,n)
        if kind=="bridge":
            return im.transpose(Image.Transpose.ROTATE_90)
    elif kind=="asphalt":
        road(d,n)
    elif kind=="water":
        if n%3:
            patch(d,1,8+n,29,5,"#488889" if n%2 else "#397478")
        d.line((3+n,4+n*7%21,11+n,4+n*7%21),"#66a19b")
    return im
