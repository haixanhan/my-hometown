"""Compile the streamed world into deduplicated native tiles and a visual index.

Run after build_world_chunks.gd. Neither gameplay tile IDs nor physics are written.
"""
from pathlib import Path
import argparse
import json
import math
from PIL import Image, ImageDraw
from terrain_materials import GRASS, TAR, PAVEMENT, cover, meadow, patch, stone, tile, tuft

ROOT = Path(__file__).resolve().parents[1]
CHUNKS = ROOT / "data/world/chunks"
OUT = ROOT / "assets/block"
DIR = ((0,-1),(1,0),(0,1),(-1,0))
PLANKS = ("bridge","pier")
PADDY = ("young","ripe")
TOWN = ("sett","brick","market","earth","grass","cement","slate")
RAMPS = {30:1,31:3,41:2,42:0}


def read_map():
    layers = {key:{} for key in ("Ground","Roads","Props")}
    index = json.loads((CHUNKS/"index.json").read_text(encoding="utf8"))
    for item in index["chunks"]:
        cx,cy = map(int,item["coord"])
        data = json.loads((CHUNKS/f"chunk_{cx}_{cy}.json").read_text(encoding="utf8"))
        ox,oy = map(int,data["origin_tile"])
        for name,layer in layers.items():
            for x,y,s,u,v,*_ in data["layers"][name]:
                layer[int(ox+x),int(oy+y)] = tuple(map(int,(s,u,v)))
    return {**layers["Ground"],**layers["Roads"]},layers["Props"]


def material(s,u,v):
    if s==0:
        if v in (1,4,5):
            return "asphalt" if u==4 else "walk"
        return ("grass","earth","slab","tile")[u//2]
    if s==5:
        return "slate" if u==4 else "sett"
    if s==6:
        i = v*8+u
        if 16<=i<=23 or i in (32,37,43):
            return "asphalt"
        if i in (24,25):
            return "market"
        if i in (26,27):
            return "slab"
        return "cement" if i in (33,34,35,36,38,39,40) else "walk"
    if s==7:
        if 5<=v<=8:
            return "court"
        if u==5:
            return "bridge" if v==9 else "pier"
        if u in (6,7):
            return PADDY[u-6]
        return "water"
    if s==8:
        return "asphalt" if v==2 else TOWN[(v*12+u)//3]
    raise ValueError((s,u,v))


def variant(x,y):
    return ((x*29+y*43) ^ (x*y*31+x*x*7+y*y*11))%101%12


def edge(d,k,outline,color):
    def point(u,v):
        return ((u,v),(31-v,u),(31-u,31-v),(v,31-u))[k]
    d.polygon([point(x,y) for x,y in outline],color)


def lip(d,k,profile,depth,color):
    edge(d,k,[(0,0)]+[(x,y+depth) for x,y in profile]+[(31,0)],color)


def verge(d,k,n,soft):
    contour = [(0,2),(4,2),(5,4),(10,4),(12,7),(15,7),(19,3),(23,3),(25,1),(29,1),(31,2)]
    if n%2:
        contour = [(31-x,y) for x,y in reversed(contour)]
    if n%3 and not soft:
        contour = [(x,y//2+1) for x,y in contour]
    if soft:
        contour = [(x,y+(5 if n%4==0 else 1) if 3<x<30 else 3) for x,y in contour]
    if n%5==0 and not soft:
        contour = [(0,2),(6,2),(8,0),(24,0),(31,2)]
    lip(d,k,contour,3,"#cca16c" if soft else "#c39e72")
    lip(d,k,contour,1,"#85833e")
    lip(d,k,contour,0,GRASS)
    for u in (3+n%4,14+n%7,19+n%6)[:n%4]:
        edge(d,k,[(u,0),(u-1,6),(u+2,2)],"#798e42")
        edge(d,k,[(u,0),(u+1,5),(u+2,1)],"#bac75d")


def bank(d,k,n):
    # Undercut shadow, reflected ochre, pale shelf, topsoil and reed roots.
    contour = [(0,9),(5,9),(7,11),(10,11),(10,14),(15,14),(19,11),(24,11),(27,8),(31,9)]
    if n%2:
        contour = [(0,9),(3,7),(8,7),(10,5),(18,5),(19,8),(25,8),(27,10),(31,9)]
    for offset,c in [(10,"#53918b"),(7,"#6ba397"),(5,"#2c6469"),(3,"#304e4e"),
                     (1,"#88613d"),(0,"#bd8a4e"),(-2,"#e1b867"),(-3,"#70813e"),(-5,GRASS)]:
        lip(d,k,contour,offset,c)
    for u in (4,18,24):
        edge(d,k,[(u,3),(u+1,10),(u+2,6),(u+4,5)],"#50713e")
    if k in (0,2):
        d.line((4,20 if k==0 else 11,12,20 if k==0 else 11),"#b6d9ac")
    if n in (0,3,4,7,9):
        a,b = ((14,11),(22,12),(17,24),(8,20))[k]
        for dx,dy,w in [(-6,1,3),(0,2,5),(6,1,2)]:
            u,v = a+dx,b+dy
            d.ellipse((u-w,v-1,u+w,v+2),"#274f51")
            d.polygon([(u-w,v-1),(u-w+2,v-5),(u+1,v-6),(u+w,v-2),(u+w-1,v+1),(u-w+1,v+1)],"#605c49")
            d.polygon([(u-w,v-2),(u-w+2,v-5),(u+1,v-6),(u+w-1,v-3),(u+1,v-2)],"#afa377")
            d.line((u-w+2,v-5,u+1,v-6),"#f1ce85")
        if n in (3,7):
            tuft(d,a,b-3,n,True)


def curb(d,k,n,ramp=False):
    for depth,c in enumerate(("#3f3d46","#786254","#b59670","#ecd3a2","#ffebc2","#bf996d")):
        edge(d,k,[(0,depth),(31,depth)],c)
    edge(d,k,[(1,1),(1,5)],"#78634d")
    edge(d,k,[(12+n,3),(14+n,3)],"#b08e68")
    if ramp:
        edge(d,k,[(2,0),(6,13),(25,13),(29,0)],"#a98260")
        edge(d,k,[(4,0),(7,12),(24,12),(27,0)],"#e8c48a")
        for x in range(8,25,4):
            for y in (4,8):
                edge(d,k,[(x,y),(x+1,y),(x+1,y+1),(x,y+1)],"#b27e4e")
                edge(d,k,[(x,y),(x+1,y)],"#fff0ab")


def grate(d,y):
    d.rounded_rectangle((3,y,28,y+11),2,"#62534b","#443943")
    d.line((4,y+11,27,y+11),"#ffe1ac")
    for x in range(5,27,3):
        d.line((x,y+2,x,y+9),"#302f39",2)
        d.line((x+1,y+2,x+1,y+8),"#b29b79")
    d.line((4,y+5,27,y+5),"#3b3339")
    d.line((4,y+6,27,y+6),"#aa8967")


def pavement(d,kind,i,near,n):
    for k,other in enumerate(near):
        if other=="grass":
            verge(d,k,n+k,False)
        elif other=="asphalt" or RAMPS.get(i)==k or (0<=i<16 and i & (1<<k)):
            curb(d,k,n,RAMPS.get(i)==k)
        elif other in PAVEMENT and kind!=other:
            edge(d,k,[(0,0),(31,0)],PAVEMENT[kind][3])
    if i in (28,29):
        for j in range(2):
            k = (1+j) if i==28 else j
            for r,c in ((12,"#ecd3a2"),(9,"#715947"),(7,TAR)):
                edge(d,k,[(31-r,0),(31-r//3,r//3),(31,r),(31,0)],c)
    if i in (33,40):
        shape = [(0,0),(31,0),(31,25),(18,22),(6,18)]
        for offset,c in [(2,"#947455"),(1,"#fed895"),(0,TAR)]:
            d.polygon([(x if i==33 else 31-x,y+offset if y else 0) for x,y in shape],c)
    if i in (34,35,36):
        for x in ([3,28] if i==36 else [3 if i==34 else 28]):
            d.line((x,1,x,30),"#ffedbc",2)
            d.point((x,6+n),"#ad977a")
        if i==36:
            d.rectangle((8,24,23,27),"#665a4e")
            d.line((9,24,22,24),"#f3d7a0")
    if i==25:
        grate(d,10)
    if i==38:
        grate(d,19)
    if i==39:
        curb(d,2,n)


def country_roads(cells,kinds):
    """Visual overrides only. Distances and route anchors are in local tiles."""
    regions = json.loads((ROOT/"data/world/world.json").read_text(encoding="utf8"))["regions"]
    for name in ("canh_dong","ngoai_o","bo_song"):
        ox,oy = regions[name]["origin"]
        size = json.loads((ROOT/f"data/areas/{name}.json").read_text(encoding="utf8"))["map_size"]
        for y in range(size["height"]):
            for x in range(size["width"]):
                pos = ox+x,oy+y
                z = cells.get(pos)
                if name=="canh_dong":
                    if z==(6,3,3):
                        kinds[pos] = "earth"
                    continue
                if kinds.get(pos)=="asphalt":
                    if name=="ngoai_o":
                        kinds[pos] = "earth" if x==0 else "gravel" if x<4 else "concrete"
                    else:
                        kinds[pos] = "gravel" if x>=14 else "concrete"
                elif z and z[0]==6 and (z[2]<2 or z==(6,2,3)):
                    kinds[pos] = "shoulder"
                elif z==(6,3,3):
                    kinds[pos] = "earth" if name=="ngoai_o" else "gravel"


def country_surface(im,d,kind,near,n,x,y,kinds):
    if kind=="concrete":
        for distance in (1,2,3):
            if kinds.get((x,y+distance))=="asphalt":
                # Old tar patches taper off up the approach to the village.
                for j in range(4-distance):
                    u,v = (n*9+j*13)%24, (22-j*8+n%6)
                    patch(d,u,v,14-j*3,6,"#938b80" if distance==1 else "#aba08d",j%2)
                break
    if kind=="gravel":
        # Weather the whole transition rather than outlining a rectangular patch.
        for k,(dx,dy) in enumerate(DIR):
            for distance in (1,2,3):
                other = kinds.get((x+dx*distance,y+dy*distance))
                if other=="gravel":
                    continue
                if other in ("earth","concrete"):
                    base = tile(other,n)
                    for a in range(32):
                        reach = 15 + round(6*math.sin((a+n)/6)+3*math.sin(a/2))
                        for b in range(32):
                            u,v = ((a,b),(31-b,a),(31-a,31-b),(b,31-a))[k]
                            fade = max(0,(reach+24-b-14*(distance-1))/52)
                            if fade>0:
                                old,new = im.getpixel((u,v)),base.getpixel((u,v))
                                im.putpixel((u,v),tuple(round(p+(q-p)*fade) for p,q in zip(old,new)))
                break
    # Joint lines span both halves of a slab. Leave junctions unscored.
    if kind=="concrete":
        for k in (0,1):
            if near[k]==near[k+2]=="concrete" and (x if k else y)%3==0:
                edge(d,k,[(0,0),(31,0)],"#8f8377")
                edge(d,k,[(0,1),(31,1)],"#d9cbb2")
                edge(d,k,[(5+n,1),(7+n,1)],"#a59883")
    for k,other in enumerate(near):
        if other=="grass":
            verge(d,k,n+k,True)
        elif other=="water":
            lip(d,k,[(0,3),(8,6),(15,3),(23,7),(31,3)],0,"#758046")
        elif kind=="concrete" and other in ("shoulder","gravel","earth","asphalt"):
            depth = {"shoulder":2,"asphalt":10,"gravel":6,"earth":8}[other]
            profile = [(0,depth),(6,depth+1),(10,depth+n%4),(16,depth+1),
                       (22,depth-1),(27,depth+1),(31,depth)]
            lip(d,k,profile,2,"#a5937a")
            lip(d,k,profile,0,{"asphalt":TAR,"gravel":"#bda98a"}.get(other,"#c49b68"))
            if other!="asphalt":
                edge(d,k,[(6+n,depth+3),(8+n,depth+3)],"#e0c593")
        elif kind=="gravel" and other in ("earth","sett","shoulder"):
            profile = [(0,5),(6,8),(12,4+n),(19,9),(26,11),(31,5)]
            if other=="sett":
                for u in (2+n,14+n):
                    edge(d,k,[(u,0),(u+2,3),(u+6,1),(u+7,0)],"#8c854d")
            else:
                lip(d,k,profile,0,"#daad71" if other=="earth" else "#cba46e")


def center_lines(cells,kinds):
    """Resolve paired lanes in world space, including across chunk boundaries."""
    lines = {}
    for (x,y),z in cells.items():
        if z not in ((6,2,2),(6,3,2)) or kinds[x,y]!="asphalt":
            continue
        vertical = z[1]==3
        dx,dy = (1,0) if vertical else (0,1)
        for sign in (-1,1):
            a = (x+sign*dx,y+sign*dy)
            if kinds.get(a)!="asphalt" or cells[a] not in ((6,0,2),(6,1,2),z):
                continue
            # No paint through junctions, beside a third lane or on a bend.
            if any(kinds.get((x+i*sign*dx,y+i*sign*dy))=="asphalt" for i in (-1,2)):
                continue
            if any(kinds.get((u+j*dy,v+j*dx))!="asphalt"
                   for u,v in ((x,y),a) for j in (-1,1)):
                continue
            left,top = min(x,a[0]),min(y,a[1])
            lines[left,top] = 1 if vertical else 2
            lines[left+dx,top+dy] = 3 if vertical else 0
    # Mixed authored/generated stretches sometimes mark every tile. Thin
    # consecutive dashes in world order without changing isolated markings.
    for (x,y),side in sorted(lines.items()):
        if side==2 and lines.get((x-1,y))==2:
            del lines[x,y],lines[x,y+1]
        elif side==1 and lines.get((x,y-1))==1:
            del lines[x,y],lines[x+1,y]
    return lines


def asphalt(d,i,near,n,join,line):
    for k,other in enumerate(near):
        if other in PAVEMENT or other=="grass":
            for j,c in enumerate(("#383642","#46454f","#4d505e")):
                edge(d,k,[(0,j),(31,j)],c)
            if other=="grass":
                verge(d,k,n,False)
    if line is not None:
        edge(d,line,[(5,0),(26,0)],"#edb962")
        edge(d,line,[(7+n%4,0),(11+n%4,0)],"#ffd782" if n%3 else "#b08959")
    elif i in (20,21):
        k = i-20
        for y in range(2,32,8):
            edge(d,k,[(3,y),(28,y),(28,y+3),(3,y+3)],"#eee1c0")
            edge(d,k,[(5+n,y),(8+n,y),(6+n,y+1)],"#baaf98")
            edge(d,k,[(22,y+3),(24,y+2),(26,y+3)],"#d2c5a8")
    elif i==22:
        cover(d)
    elif i==37:
        d.line((24,3,24,28),"#f1dfb7",3)
    elif i==43:
        d.line((6,8,25,8),"#efb05d",2)
        for x in (5,26):
            for y in (8,17,27):
                d.line((x,y,x,y+3),"#efb05d")
    if join is not None:
        for y,c in ((13,"#817264"),(11,"#e1c499")):
            edge(d,join,[(0,0),(0,y),(31,y),(31,0)],c)
        for x in range(3,29,6):
            edge(d,join,[(x,5),(x+3,5),(x+3,6),(x,6)],"#fff0bd")


def timber(d,kind,near,n):
    axes = (0,2) if kind=="pier" else (1,3)
    for k in axes:
        if near[k]!=kind:
            for v,c in enumerate(("#392b30","#794530","#d08a4b","#f8c578","#70452e")):
                edge(d,k,[(0,v),(31,v)],c)
            for u in (2,26):
                edge(d,k,[(u,1),(u+3,1),(u+3,5),(u,5)],"#573a30")
                edge(d,k,[(u+1,2),(u+2,2),(u+2,3),(u+1,3)],"#c5ac86")
    for k in range(4):
        if k not in axes and near[k]!=kind:
            edge(d,k,[(0,0),(31,0),(31,2),(0,2)],"#4f3931")
            edge(d,k,[(0,3),(31,3)],"#fad195")


def tracks(d,x,y,adjacent):
    # Follow the longer axis of the road. One rut on each side of its centre.
    vertical = adjacent[0]+adjacent[2] > adjacent[1]+adjacent[3]
    if sum(adjacent) == 4:
        return
    cross = x if vertical else y
    along = y if vertical else x
    for a in range(32):
        s = along*32+a
        b = 16 + round(3*math.sin(s/34) + 1.5*math.sin(s/13))
        if s%81 in range(9,16) or s%113<4:
            continue
        for offset,c in [(-2,"#e7bb7f"),(-1,"#c8945e"),(0,"#bb8759"),(1,"#cc995f"),(2,"#e8b978")]:
            if s%7==0 and offset in (-1,0):
                c = "#aa754b"
            d.point((b+offset,a) if vertical else (a,b+offset),c)


def field_edge(d,k,n):
    for y,c in enumerate(("#745938","#e3bd69","#a78843","#6c7039","#4b6537")):
        edge(d,k,[(0,y),(31,y)],c)
    for u in range(4+n%4,29,8):
        edge(d,k,[(u,3),(u-2,7),(u+2,5)],"#879538")
        edge(d,k,[(u,3),(u-1,6)],"#c9c85c")


def court():
    im = Image.new("RGB",(192,128),"#6b9783")
    d = ImageDraw.Draw(im)
    for x in (0,48,96,144):
        d.rectangle((x,0,x+23,127),"#759e88")
    for x in (5,150):
        d.rectangle((x,38,x+37,89),"#b47d59")
        d.rectangle((x,38,x+37,89),outline="#f6dfb1",width=2)
    for x in (5,186):
        d.arc((x-59,8,x+59,119),-70 if x==5 else 110,70 if x==5 else 250,"#f6dfb1",2)
    d.rectangle((3,3,188,124),outline="#f6dfb1",width=2)
    d.line((96,4,96,124),"#f6dfb1",2)
    d.ellipse((78,46,114,82),outline="#f6dfb1",width=2)
    for x,y in [(20,29),(147,84),(62,111),(133,8)]:
        d.line((x,y,x+7,y-1),"#597f70")
        d.line((x+2,y+2,x+6,y+2),"#96b089")
    return im


def ground_cell(pos,cells,kinds,pitch,lines):
    x,y = pos
    s,u,v = cells[pos]
    kind = kinds[pos]
    n = variant(x,y)
    if kind=="asphalt" and n==6 and (x+2*y)%3:
        n=0
    if kind=="court":
        a,b = u*32,(v-5)*32
        return pitch.crop((a,b,a+32,b+32))
    im = tile(kind,n).copy()
    d = ImageDraw.Draw(im)
    neighbors = [(x+dx,y+dy) for dx,dy in DIR]
    near = [kinds.get(p,kind) for p in neighbors]
    i = v*8+u if s==6 else -1
    if kind=="asphalt":
        join = u if s==8 else (0 if i==32 else None)
        asphalt(d,i,near,n,join,lines.get(pos))
        if s==0 and v==5:  # Bus bay guides are not through lanes.
            d.rectangle((5,14,26,16),"#edb962")
    elif kind in ("concrete","shoulder","gravel"):
        country_surface(im,d,kind,near,n,x,y,kinds)
    elif kind in PAVEMENT:
        pavement(d,kind,i,near,n)
        if kind=="walk" and n==4 and "asphalt" in near and i not in RAMPS and (x+y)%3==0:
            grate(d,10)
    elif kind in PLANKS:
        timber(d,kind,near,n)
    elif kind=="water":
        for k,other in enumerate(near):
            if other in PLANKS:
                for offset,color in [(9,"#376c70"),(6,"#29565e"),(2,"#233e49")]:
                    edge(d,k,[(0,0),(31,0),(31,offset),(0,offset)],color)
            elif other!=kind:
                bank(d,k,(n+k)%12)
    elif kind in PADDY:
        for k,other in enumerate(near):
            if other!=kind:
                field_edge(d,k,n)
    elif kind=="earth":
        if (s,u,v)==(0,2,6):
            tracks(d,x,y,[int(cells.get(p)==(s,u,v)) for p in neighbors])
        elif (s,u,v) in ((6,3,3),(8,9,0)):
            # Only the two inner strips of a four-wide farm lane carry ruts.
            for dx,dy in ((0,1),(1,0)):
                if all(kinds.get((x+j*dx,y+j*dy))=="earth" for j in (-1,1)):
                    outer = [kinds.get((x+j*dx,y+j*dy))=="earth" for j in (-2,2)]
                    if sum(outer)==1 and all(kinds.get((x+j*dy,y+j*dx))=="earth" for j in (-1,1)):
                        tracks(d,x,y,[dx,dy,dx,dy])
                        break
        for k,other in enumerate(near):
            if other=="grass":
                verge(d,k,n+k,True)
            elif other in PADDY and n%3:
                for a in (4,8,15):
                    edge(d,k,[(a,4+n),(a+5,2+n)],"#ae7d43")
                    edge(d,k,[(a,3+n),(a+5,1+n)],"#f5cf72")
            elif other=="water":
                lip(d,k,[(0,5),(8,9),(18,6),(25,10),(31,5)],0,"#b48654")
    if kind in ("earth","water",*PAVEMENT):
        for k,(dx,dy) in enumerate(DIR):
            # Fill diagonal notches and round convex corners on exposed verges.
            ex,ey = DIR[(k+1)%4]
            diag = kinds.get((x+dx+ex,y+dy+ey))
            a,b = near[k],near[(k+1)%4]
            if a==b=="grass" or (a==b==kind and diag=="grass"):
                r = 14 if a=="grass" else 6
                for size,c in ((r+3,"#746f46" if kind=="water" else "#c7a16b"),(r,GRASS)):
                    edge(d,k,[(31-size,0),(31-size//3,size//3),(31,size),(31,0)],c)
    return im


def landscape(canvas,kinds,props,origin):
    # Broad clusters cross tile boundaries. Clip every motif to its own material.
    ox,oy = origin
    for kind in ("grass","earth","water","young","ripe"):
        shapes = Image.new("RGBA",canvas.size)
        d = ImageDraw.Draw(shapes)
        mask = Image.new("1",canvas.size)
        m = ImageDraw.Draw(mask)
        for (x,y),mat in kinds.items():
            if mat!=kind:
                continue
            a,b = (x-ox)*32,(y-oy)*32
            m.rectangle((a,b,a+31,b+31),1)
            n = variant(x,y)
            a += (x*13+y*7)%29
            b += (x*19+y*11)%27
            if kind=="grass" and n in (0,4,7,10):
                patch(d,a-27,b-12,55+n*3,21+n,"#678340" if n==4 else "#bdc355",n%3)
                patch(d,a-8,b+4,30+n*2,13,"#7b9343")
            if kind=="earth" and n in (2,3,7,11):
                patch(d,a-25,b-8,58,17,"#f7ca85" if n%2 else "#b77549",n%2)
                patch(d,a-18,b,35,6,"#f1c37d" if n%2 else "#ac754d")
            if kind in PADDY and n in (0,1,3,6,9):
                shade = ("#e8b344","#a68a32") if kind=="ripe" else ("#a6bf53","#4b9769")
                patch(d,a-30,b-15,69+n,30,shade[n%2],n%3)
            if kind=="water" and n in (0,4,6,8,11):
                patch(d,a-23,b+2,71,17,"#5aa69d" if n<6 else "#2b686f",n%2)
                d.line((a-2,b+14,a+26,b+14),"#a7cda7")
                d.line((a+14,b+16,a+31,b+16),"#6ba7a4")
        mixed = Image.blend(canvas,shapes.convert("RGB"),0.4)
        alpha = Image.composite(shapes.getchannel("A"),Image.new("L",canvas.size),mask)
        canvas.paste(mixed,(0,0),alpha)
    d = ImageDraw.Draw(canvas)
    for (x,y),kind in kinds.items():
        a,b = (x-ox)*32,(y-oy)*32
        n = variant(x,y)
        u,v = a+5+(x*7+y*11)%19,b+9+(x*11+y*5)%21
        if kind=="grass" and n in (1,2,3,5,8,10,11):
            if kinds.get((x+1,y))!="grass":
                u = min(u,a+10)
            meadow(d,u,v,n)
        if kind=="earth" and n in (1,4,6,8,9):
            if n in (1,8):
                stone(d,u,v)
            d.line((u+4,v+2,u+6,v+2),"#a1724b")
            d.line((u+4,v+1,u+5,v+1),"#ffdfa0")
            d.point((u-3,v+1),"#a47247")
        if kind=="earth" and n%2:
            for k,(dx,dy) in enumerate(DIR):
                if kinds.get((x+dx,y+dy))=="grass":
                    tu,tv = ((a+14,b+4),(a+28,b+12),(a+18,b+31),(a+3,b+20))[k]
                    tuft(d,tu,tv,n)
    # Dappled tree shadows based on actual trunk cells. The pilot has live shadows.
    shade = Image.new("L",canvas.size)
    d = ImageDraw.Draw(shade)
    for (x,y),(s,u,v) in props.items():
        if not (s==4 or (s,u,v)==(7,0,9)) or (0<=x<19 and 0<=y<20):
            continue
        a,b = (x-ox)*32+29,(y-oy)*32+21
        for dx,dy,w,h in [(-16,0,39,12),(2,-6,33,15),(11,5,36,9),(30,-1,22,12),
                          (21,-12,20,9),(49,3,6,4),(36,13,9,3)]:
            patch(d,a+dx,b+dy,w,h,62)
        for dx,dy in [(10,7),(23,1),(30,9),(33,6),(40,5),(17,-1)]:
            d.line((a+dx,b+dy,a+dx+3,b+dy-1),0,2)
    canvas.paste("#332d43",(0,0,*canvas.size),shade)


def pack(canvas,kinds,origin):
    # The map and each painted tile stay on the 32px grid. Internally, the
    # texture shares identical 8px blocks across tiles, even on long shorelines.
    side = 8
    columns = 192
    w,h = canvas.width//side,canvas.height//side
    lookup = Image.new("RGB",(w,h))
    unique = {}
    for (x,y),kind in sorted(kinds.items(),key=lambda pair:pair[1]):
        left,top = (x-origin[0])*32,(y-origin[1])*32
        for a in range(left,left+32,side):
            for b in range(top,top+32,side):
                block = canvas.crop((a,b,a+side,b+side)).tobytes()
                i = unique.setdefault(block,len(unique))
                if i>=columns*255:
                    raise ValueError("Packed terrain exceeds the two-byte address space")
                lookup.putpixel((a//side,b//side),(1+i%columns,1+i//columns,255 if kind=="water" else 0))
    atlas = Image.new("RGB",(side*columns,side*((len(unique)+columns-1)//columns)))
    for pixels,i in unique.items():
        atlas.paste(Image.frombytes("RGB",(side,side),pixels),(side*(i%columns),side*(i//columns)))
    return atlas,lookup


def verify(canvas,kinds,origin,atlas,lookup):
    # Decode exactly as the shader does, including the negative world origin.
    for v in range(lookup.height):
        for u in range(lookup.width):
            x,y,water = lookup.getpixel((u,v))
            pos = u//4+origin[0],v//4+origin[1]
            if pos not in kinds:
                assert (x,y,water)==(0,0,0)
                continue
            assert 0<x<=atlas.width//8 and 0<y<=atlas.height//8
            assert (water==255)==(kinds[pos]=="water")
            block = atlas.crop((8*x-8,8*y-8,8*x,8*y))
            if block.tobytes()!=canvas.crop((8*u,8*v,8*u+8,8*v+8)).tobytes():
                raise ValueError(f"Changed pixel in tile {pos}")


def compile_map(check=False):
    cells,props = read_map()
    kinds = {p:material(*z) for p,z in cells.items()}
    index = json.loads((CHUNKS/"index.json").read_text(encoding="utf8"))
    origin = tuple(map(int,index["bounds"]["origin"]))
    w,h = map(int,index["bounds"]["size"])
    canvas = Image.new("RGB",(w*32,h*32))
    pitch = court()
    country_roads(cells,kinds)
    lines = center_lines(cells,kinds)
    for x,y in cells:
        canvas.paste(ground_cell((x,y),cells,kinds,pitch,lines),((x-origin[0])*32,(y-origin[1])*32))
    landscape(canvas,kinds,props,origin)
    atlas,lookup = pack(canvas,kinds,origin)
    if check:
        verify(canvas,kinds,origin,atlas,lookup)
    print(f"{len(cells)} cells, atlas {atlas.size}, {sum(k=='water' for k in kinds.values())} river cells")
    return {"terrain":atlas,"terrain_index":lookup}


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check",action="store_true")
    check = parser.parse_args().check
    for name,im in compile_map(check).items():
        path = OUT / (name+".png")
        if check:
            with Image.open(path) as saved:
                if im.size!=saved.size or im.tobytes()!=saved.tobytes():
                    raise SystemExit(f"Stale terrain art: {path}")
        else:
            im.save(path)
