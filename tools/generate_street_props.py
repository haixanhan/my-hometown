"""Build street_props.gd's 96px frames, centred at x=48, sole at y=92.
All art is native resolution after the shared pilot cutout pass.
"""
from PIL import Image, ImageDraw, ImageOps
from generate_block_art import SOURCE, OUT, pixel_cutout

INK = "#291e2c"
SUN = "#fff0c2"
# Independent crop boundaries keep the three original sheets' different gutters.
SHEETS = (
    ("utilities", (0,315,624,941,1254), (0,346,625,948,1254), (
        (36,90),(17,53),(24,27),(19,25), (37,26),(37,25),(39,29),(37,25),
        (37,25),(34,16),(17,29),(23,31), (32,23),(32,22),(39,35),(43,42))),
    ("market_goods", (0,316,621,937,1254), (0,320,623,936,1254), (
        (32,25),(32,26),(32,23),(19,24), (23,18),(24,20),(28,22),(21,24),
        (27,22),(14,12),(18,22),(24,23), (21,26),(29,24),(25,23),(32,27))),
    ("grove", (0,346,644,967,1254), (0,311,630,923,1254), (
        (94,84),(60,62),(49,55),(47,86), (75,67),(66,65),(35,29),(27,32),
        (18,24),(26,23),(26,20),(28,20), (46,43),(20,34),(28,22),(24,24))),
)


def sources():
    parts = []
    for name,xs,ys,sizes in SHEETS:
        sheet = Image.open(SOURCE/(name+".png")).convert("RGBA")
        for i,size in enumerate(sizes):
            u,v = i%4,i//4
            bounds = xs[u],ys[v],xs[u+1],ys[v+1]
            if name=="grove" and i>=8:
                bounds = (0,282,608,919,1254)[u],ys[v],(0,282,608,919,1254)[u+1],ys[v+1]
                if i>=12:
                    bounds = (0,343,590,932,1254)[u],ys[v],(0,343,590,932,1254)[u+1],ys[v+1]
            if name=="grove" and i in (4,5,6,7):
                bounds = (0,330,638,967,1254)[u],316,(0,330,638,967,1254)[u+1],623
            parts.append(pixel_cutout(sheet,bounds,size,65 if size[0]>40 else 39))
    return parts


def frame(part,foot=None,dx=0,dy=0):
    im = Image.new("RGBA",(96,96))
    d = ImageDraw.Draw(im)
    w = foot if foot is not None else min(part.width//2,17)
    if w:
        d.ellipse((48-w,88,52+w,94),(49,30,47,84))
        d.ellipse((49-w,89,48+w,93),(42,26,39,116))
    im.alpha_composite(part,(48-part.width//2+dx,92-part.height+dy))
    return im


def layer(im,part,x,y=0):
    im.alpha_composite(part,(48+x-part.width//2,92+y-part.height))


def tint(part,ramp,red=True):
    out = part.copy()
    for y in range(part.height):
        for x in range(part.width):
            r,g,b,a = part.getpixel((x,y))
            if a and (r>g+30 and r>b+26 if red else g>r+6 and b>r):
                out.putpixel((x,y),(*ramp[min(3,(r+g+b)//151)],255))
    return out


def lamp():
    # Cantilevered enamel shade, meter, band clamps and missing corners of old flyers.
    im = Image.new("RGBA",(34,54))
    d = ImageDraw.Draw(im)
    d.polygon([(13,53),(15,4),(18,4),(20,53)],"#858182",INK)
    d.line((16,5,15,48),"#e4c897")
    d.line((18,12,19,51),"#635458")
    for w,c in ((4,INK),(2,"#857a6e")):
        d.line([(16,12),(21,4),(28,4),(28,8)],c,w)
    d.line((18,14,26,5),"#604748")
    d.polygon([(22,11),(25,7),(30,7),(33,11),(31,13),(24,13)],"#346565",INK)
    d.line((24,10,27,8),"#93af8a")
    d.line((25,12,30,12),"#f1b246")
    d.line((26,13,29,13),SUN)
    for y in (12,18,34,46):
        d.rectangle((13,y,19,y+1),INK)
        d.line((14,y,17,y),"#b9986b")
    d.rectangle((10,20,17,31),"#999186",INK)
    d.rectangle((12,22,15,25),"#485053", "#dac9a2")
    d.line((11,28,15,28),"#71524c")
    d.line((13,31,13,34,16,37),INK)
    d.polygon([(14,36),(18,35),(18,43),(16,41),(14,42)],"#fae1a8")
    d.line((14,38,17,37),"#bf4637")
    d.line((15,40,17,40),"#825c50")
    d.rectangle((12,48,20,53),"#8a6b58",INK)
    d.line((13,49,19,49),"#d5a777")
    return im


def bus():
    im = Image.new("RGBA",(94,44))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle((2,0,90,37),6,"#925537",INK,2)
    d.rounded_rectangle((1,3,92,37),5,"#33706d",INK)
    d.line((6,2,86,2),SUN)
    d.rectangle((2,7,90,27),"#f8dba8")
    d.rectangle((2,24,91,25),"#d48740")
    for x in (5,17,29,41,53,73):
        w = 10 if x<70 else 16
        d.rectangle((x,9,x+w,21),"#375060",INK)
        d.line((x+1,10,x+w-1,10),"#91aeb0")
        d.polygon([(x+1,16),(x+7,10),(x+w-1,10),(x+3,20),(x+1,20)],"#5b8492")
        d.line((x+5,19,x+w-1,13),"#a7c0b1")
        d.line((x,22,x+w,22),"#a27e60")
    d.rectangle((65,8,71,35),"#242230")
    d.line((68,10,68,33),"#b58f62")
    for y in (11,21):
        d.rectangle((66,y,67,y+7),"#6a9294")
        d.rectangle((69,y,70,y+7),"#5b777a")
    for x in (14,78):
        d.ellipse((x-7,28,x+7,43),INK)
        d.ellipse((x-5,30,x+5,41),"#4b4146","#1d2230")
        d.ellipse((x-3,32,x+3,39),"#ad9e86",INK)
        d.line((x-2,34,x+1,33),SUN)
        d.point((x,36),INK)
    d.line((24,29,61,29),"#629989")
    for x in (26,38,50):
        d.rectangle((x,30,x+10,35),outline="#294d52")
        d.line((x+3,31,x+6,31),"#ccb589")
    d.rectangle((2,28,4,32),"#b84836",INK)
    d.rectangle((89,27,92,30),"#ffc74b",INK)
    d.rectangle((86,34,93,36),"#9a9789",INK)
    d.line((83,20,93,18,93,14),INK)
    d.line((6,5,89,5),"#63998a")
    return im


def umbrellas():
    im = Image.new("RGBA",(26,32))
    d = ImageDraw.Draw(im)
    for i,(x,b,c) in enumerate([(5,"#225769","#89cac0"),(13,"#993b33","#f8aa57"),(21,"#235754","#8fa960")]):
        tip = 1+i%2*3
        d.line((x,tip,x,31),INK,2)
        d.polygon([(x,tip+3),(x+4,23),(x-4,23)],b,INK)
        d.line((x,tip+7,x-2,21),c,2)
        d.line((x+1,13,x+2,20),SUN)
        d.line((x-2,15,x+2,15),INK)
    d.rectangle((0,24,25,31),"#855032",INK)
    d.line((1,25,24,25),"#f2b268")
    d.line((1,28,24,28),"#422e31")
    return im


def laundry(t):
    im = Image.new("RGBA",(58,35))
    d = ImageDraw.Draw(im)
    for x in (1,56):
        d.line((x,0,x,34),INK,3)
        d.line((x,1,x,32),"#c98648")
        d.line((x-1,28,x+1,28),INK)
    d.line([(1,0),(13,2),(40,2),(56,0)],INK)
    for x,c,s in [(5,"#f2cb99","#b67d65"),(19,"#718fa2","#384a60"),(33,"#dd8063","#864751"),(45,"#fee4ba","#c69677")]:
        d.polygon([(x,2),(x+9,2),(x+10+t,17),(x+t-1,18)],c,INK)
        d.line((x+6,4,x+7+t,16),s,2)
        d.line((x+2,4,x+2+t,14),SUN)
        d.line((x+2,1,x+2,4),"#714c2e",2)
        d.line((x+8,1,x+8,4),"#66442b")
        d.line((x+t,16,x+8+t,15),s)
    return im


def hedge(p,flowering):
    foliage = p[36 if flowering else 37].crop((14,6,46,29))
    mask = Image.new("L",foliage.size)
    d = ImageDraw.Draw(mask)
    for x,y,r in [(1,14,7),(9,11,9),(16,14,8),(24,12,10),(31,13,6)]:
        d.ellipse((x-r,y-r,x+r,y+r),255)
    foliage.putalpha(mask)
    im = frame(foliage,15)
    d = ImageDraw.Draw(im)
    d.line((33,91,62,91),"#344631",2)
    d.line((36,89,39,87),"#899241")
    d.line((49,90,54,87),"#798431")
    return im


def details(p):
    # Grille and recessed rim of the pavement drain.
    vent = Image.new("RGBA",(26,14))
    d = ImageDraw.Draw(vent)
    d.rounded_rectangle((0,0,25,13),2,"#8a7361",INK)
    d.rectangle((2,2,23,11),"#38333b")
    for x in range(3,24,3):
        d.line((x,2,x,11),"#a08970")
        d.point((x,2),SUN)
    d.line((2,7,23,7),"#655553")
    d.line((2,6,23,6),"#b19b81")
    d.line((2,1,22,1),"#d7b694")
    yield frame(vent,0,0,-5)
    wall = frame(p[12])
    d = ImageDraw.Draw(wall)
    for x,c in enumerate((INK,"#d7c298","#8b8576","#675758",INK)):
        d.line([(54+x,64),(54+x,85),(50+x,88),(50+x,92)],c)
    for y in (69,82):
        d.rectangle((53,y,59,y+2),"#847863",INK)
        d.point((54,y+1),SUN)
    yield wall
    for hue,shine in (("#984431","#ed8b52"),("#2b6666","#80b4a4")):
        mail = Image.new("RGBA",(20,30))
        d = ImageDraw.Draw(mail)
        d.rectangle((7,13,12,28),"#685247",INK)
        d.line((8,14,8,27),"#ba9367")
        d.rectangle((5,26,14,29),"#a7967a",INK)
        d.rounded_rectangle((1,2,18,17),2,hue,INK)
        d.polygon([(0,5),(4,0),(15,0),(19,5)],shine,INK)
        d.line((2,6,2,15),shine)
        d.rectangle((4,7,15,9),INK)
        d.line((5,10,14,10),shine)
        d.rectangle((7,12,12,14),SUN)
        yield frame(mail,6)
    # Portable field awnings. Bamboo legs and a woven drying mat ground each canopy.
    for c,h,fruit in (("#a2382b","#ed7753","#ebaf40"),("#305575","#7098b6","#97b84b")):
        cloth = Image.new("RGBA",(37,42))
        d = ImageDraw.Draw(cloth)
        d.polygon([(8,30),(27,30),(31,40),(5,40)],"#bd7a45",INK)
        for y in (32,35,38):
            d.line((8,y,28,y),"#f3c77d")
            for x in range(10+y%3,28,4):
                d.rectangle((x,y-1,x+2,y+1),"#714435")
                d.line((x,y-1,x+1,y-1),fruit)
        for x in (3,31):
            d.rectangle((x,9,x+2,41),"#b97e42",INK)
            d.line((x+1,23,x+1,36),"#f1c475")
            for y in (22,30,37):
                d.line((x,y,x+2,y),"#674136")
            d.line((x,23,17,9),INK,2)
        d.polygon([(5,1),(31,1),(36,15),(0,15)],c,INK)
        d.line((5,0,31,0),INK)
        for i in range(6):
            x = i*6
            d.line((6+i*4,2,x+2,14),h,2)
            d.line((8+i*4,3,x+5,14),"#50323b")
            d.polygon([(x,15),(x+6,15),(x+5,19),(x+1,19)],c,INK)
            d.line((x+1,16,x+4,16),h)
            d.point((x+2,17),SUN)
        yield frame(cloth,17)
    yield hedge(p,False)
    yield hedge(p,True)
    sink = frame(p[27],13)
    d = ImageDraw.Draw(sink)
    d.line([(55,75),(55,64),(61,64),(61,68)],INK,4)
    d.line([(54,75),(54,63),(60,63),(60,67)],"#a1aaa6",2)
    d.line((52,68,56,68),"#c9613b",2)
    yield sink
    tools = frame(p[30],14)
    d = ImageDraw.Draw(tools)
    d.line((54,91,64,64),INK,3)
    d.line((54,89,63,64),"#cf9357")
    d.polygon([(57,63),(65,64),(65,70),(60,68)],"#849899",INK)
    d.line((60,64,63,65),SUN)
    yield tools
    # Chalk hopscotch, two display aprons and a tumbling clump of river reeds.
    chalk = Image.new("RGBA",(30,27))
    d = ImageDraw.Draw(chalk)
    for x,y in ((11,0),(7,6),(15,6),(11,12),(7,18),(15,18)):
        d.rectangle((x,y,x+8,y+6),outline="#fff0c2")
        d.line((x+3,y+2,x+4,y+4),"#f6d9a5")
    yield frame(chalk,0)
    for index in (16,17):
        goods = frame(p[index])
        d = ImageDraw.Draw(goods)
        d.line((58,81,60,64),INK,2)
        d.rectangle((54,61,64,68),"#f5df9b",INK)
        d.line((56,63,61,63),"#913a2d")
        d.line((56,65,59,65),"#935736")
        yield goods
    yield frame(p[42].resize((35,31),Image.Resampling.NEAREST),14)
    yield frame(p[40].resize((23,32),Image.Resampling.NEAREST),9)
    yield frame(ImageOps.mirror(p[6]))


def variants(p):
    # Broken rhythm between adjacent stalls. No mirrored labels.
    goods = frame(p[47],14,-3)
    layer(goods,p[30],6)
    yield goods
    goods = frame(p[22],15)
    layer(goods,p[17].crop((2,5,30,18)),0,-12)
    yield goods
    goods = frame(p[21],14,-4)
    layer(goods,p[20],4,-6)
    yield goods
    yield frame(ImageOps.mirror(p[16]))
    yield frame(p[21].crop((0,0,24,14)),10)
    yield frame(ImageOps.mirror(p[17].crop((0,6,31,20))),13)
    yield frame(p[30],13)
    yield frame(ImageOps.mirror(p[40]),8)
    # Tall roadside weeds, fallen ochre leaves and a lower rosette of river stones.
    for n in range(4):
        im = Image.new("RGBA",(96,96))
        d = ImageDraw.Draw(im)
        for x,y in [(36,91),(46,87),(54,90)]:
            d.ellipse((x-3,y-1,x+5,y+2),(49,43,31,55))
            for i,dx in enumerate((-4,-2,0,3,6)):
                h = 3+(n*i+x+i*2)%9
                d.line((x,y,x+dx,y-h),"#344937",2)
                d.line((x+1,y-2,x+dx+1,y-h-1),"#adbb53")
                if n==2 and i in (1,4):
                    d.line((x+dx-1,y-h,x+dx+1,y-h),"#ffe4c0",2)
                    d.point((x+dx,y-h-1),"#de8b38")
        if n==1:
            layer(im,p[43].resize((14,10),Image.Resampling.NEAREST),3)
        if n==3:
            for x,y in [(43,92),(51,88),(57,92),(60,86)]:
                d.line((x-1,y,x+2,y-1),"#6d5129",2)
                d.line((x,y-1,x+3,y-2),"#f3ba57")
        yield im
    yield frame(p[24],14)
    yield frame(tint(bus(),[(69,35,43),(93,50,49),(158,69,43),(208,110,53)],False),42)
    fan = frame(p[26],10)
    d = ImageDraw.Draw(fan)
    d.line((43,83,52,77),"#82a9a4")
    d.line((45,75,51,85),"#467976")
    d.ellipse((47,78,49,81),"#bd9c72",INK)
    yield fan
    yield frame(ImageOps.mirror(p[41]))


def build():
    p = sources()
    foot = {0:7,1:6,10:5,11:6,32:21,33:10,34:11,35:6,36:11,37:11,40:6,42:9,44:20,45:8}
    frames = [frame(obj,foot.get(i)) for i,obj in enumerate(p)]
    teal = [(28,49,52),(31,86,86),(54,136,133),(125,192,174)]
    red = [(61,33,41),(130,47,41),(196,69,42),(238,132,80)]
    frames.extend([frame(lamp(),6),frame(bus(),42),frame(umbrellas()),
                   frame(tint(p[25],teal)),frame(tint(p[24],teal)),
                   frame(tint(p[45],teal),8),frame(tint(p[4],red,False)),
                   frame(ImageOps.mirror(p[33]),11)])
    # A shrine-side flower pot, café seating, fruit on packing cases, lunch service.
    for items in [
        [(40,-5,-2),(41,6,1)],[(25,-6,-4),(51,6,0)],[(47,0,0),(20,0,-18)],
        [(29,-5,0),(28,8,1)],[(22,-3,-2),(27,6,1)],[(30,-4,-1),(21,6,1)],
        [(39,-4,-3),(40,7,0)],[(13,0,0),(38,-3,-4)],
    ]:
        first,x,y = items[0]
        im = frame(p[first],14,x,y)
        for part,x,y in items[1:]:
            layer(im,p[part] if part<len(p) else tint(p[25],teal),x,y)
        frames.append(im)
    # Compact trees and garden clusters in the narrow side streets.
    for part,w,h in [(37,42,45),(33,42,43),(34,37,40),(35,39,65),
                     (36,54,51),(38,31,22),(42,18,14),(43,23,14)]:
        frames.append(frame(p[part].resize((w,h),Image.Resampling.NEAREST),9))
    for part in [32,33,34,35,36,37,38,55,64,65,66,67,68,69,42,70]:
        # Only leaf tips and outer branches shift. Roots stay locked to the grid.
        im = frames[part].copy()
        x,y,r,b = im.getbbox()
        for u,v in ((x+1,y+10),(x+(r-x)//3,y+3),(r-13,y+8),(r-10,y+(b-y)//3)):
            w = 10 if r-x>34 else 5
            area = (u,v,u+w,v+6)
            cut = im.crop(area)
            im.paste((0,0,0,0),area)
            im.alpha_composite(cut,(u+1,v))
        frames.append(im)
    # Small fixtures and threshold kit.
    frames += [frame(laundry(t),0) for t in (-1,1)]
    frames += [frame(p[47].crop((0,9,24,24))),frame(p[16].crop((1,0,31,19))),
               frame(p[17].crop((1,0,31,19))),frame(p[18].crop((1,0,31,18))),
               frame(p[12].crop((0,5,32,23))),frame(ImageOps.mirror(p[43]))]
    frames.extend(details(p))
    frames.extend(variants(p))
    assert len(frames)==128
    sheet = Image.new("RGBA",(96*8,96*16))
    for i,im in enumerate(frames):
        sheet.paste(im,(i%8*96,i//8*96))
    sheet.save(OUT/"street_props.png")


if __name__=="__main__":
    build()
