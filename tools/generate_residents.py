"""Draw Phase 2 actors on the pilot's grid, without altering the legacy cast sources."""
from pathlib import Path
from dataclasses import dataclass
from PIL import Image, ImageDraw, ImageColor
from generate_block_player import FRONT, SIDE, BACK, INK, HAIR, frame as hero
from generate_neighborhood_cast import draw_tool, DIRECTIONS

OUT = Path(__file__).resolve().parents[1] / "assets" / "characters" / "residents"
BONE = "#fff0be"
CARAMEL = "#c17947"
NAVY = "#34314b"
SAGE = "#527665"
RED = "#b93d38"


@dataclass(frozen=True)
class Look:
    key: str
    crown: str
    height: int
    width: int
    fabric: str
    trim: str
    task: str = ""
    skin: int = 0


CAST = [
    Look("co_lan","bun",3,6,"#f7ac44","#b13c32","bread"),
    Look("co_hoa","bob",3,6,"#53ad92","#bd5437","bottle"),
    Look("ba_sau","silver",6,7,"#ae72a4","#f9d486","broom",1),
    Look("bac_tu","flatcap",4,7,"#cca268","#77504a","fan",1),
    Look("customer","part",2,5,"#448280","#f1cf79","watch",1),
    Look("co_mai","non",5,6,"#9eae45","#386452","greens",1),
    Look("chu_bay","cap",2,8,"#4390a3","#273e5b","fish",2),
    Look("co_hanh","ponytail",3,5,"#e3877d","#993d53","cloth"),
    Look("co_man","braid",4,7,"#df7a45","#478476","bottle",1),
]
VISITORS = [
    Look("tourist","braid",4,5,"#e58563","#7b4143"),
    Look("porter","cap",2,7,"#77a15c","#efc168",skin=2),
    Look("student","ponytail",5,5,"#8679b5","#f5bd61"),
]
STORY = [
    Look("tuan","tousled",3,5,"#db7845","#479383"),
    Look("ba_hai","knot",7,6,"#417b73","#d6bb90",skin=1),
    Look("electric_box","hardhat",2,7,"#497396","#f5b632",skin=2),
    Look("children","tails",9,4,"#f49292","#ab3452"),
    Look("drum_boy","crop",9,4,"#d74a36","#f6bc41",skin=1),
    Look("market_bench","scarf",5,7,"#7a9255","#bb5e39",skin=1),
]
SKINS = [("#b75e43","#ee995f","#ffce88"), ("#974738","#d77f50","#ffb578"),
         ("#863f35","#bb653e","#ea9752")]
DOME = [
    ".....xxxxxx.....", "...xxjjjjhhxx...", "..xjkkjjjjhhhx..",
    ".xjkkjjjhjhhhhx.", ".xjjjjhhjhhhhhx.", "xjjhhhhhhhhhhhhx",
]
FRINGES = {
    "bob": ["xhhjjjjjjhhhjjhx", "xhjttttttttttjhx", "xhttsssssssssthx"],
    "part": ["xhhjtttjhhjjjhhx", "xhttsssssttjhhxx", "xhtsssssssssthx."],
    "silver": ["xhjttttttttttjhx", "xhttssssssssstxx", "xhttrrrssrrrtthx"],
    "crop": ["xhhhhhhhhhhhhhhx", "xhthttthtthtthxx", "xhtsssssssssthx."],
}


def tint(color, amount):
    rgb = ImageColor.getrgb(color)
    target = (255,239,185) if amount > 0 else (35,23,45)
    return tuple(round(a+(b-a)*abs(amount)) for a,b in zip(rgb,target))


def head(im, a, face, y, blink):
    d = ImageDraw.Draw(im)
    back, side, left = face == "up", face in ("left","right"), face == "left"
    style = a.crown
    old = style in ("silver","flatcap","knot")
    hair, mid, shine = ("#595164","#aaa3a0","#fff0c8") if old else (
        ("#482839","#894339","#d77443") if style in ("braid","tails","tousled") else
        ("#2c2435","#503040","#855044"))
    colors = dict(zip("xhjkrtscf", (INK,hair,mid,shine,*SKINS[a.skin],"#e47459",BONE)))
    if style in ("bun","knot","silver","tails"):
        for cx in ([12,27] if style == "tails" else [26 if left else 13]):
            d.ellipse((cx-4,y-2,cx+4,y+6),hair,INK)
            d.line((cx-2,y,cx+1,y-1,cx+3,y+1),shine)
            d.line((cx-2,y+4,cx+2,y+3),a.trim,2)
    if style == "bob":
        d.rounded_rectangle((11,y+3,28,y+15),4,hair,INK)
        d.line((12,y+6,12,y+12),mid)
    if style == "ponytail":
        cx = 29 if left else (20 if back else 10)
        d.polygon([(cx-3,y+5),(cx+3,y+6),(cx+4,y+12),(cx+1,y+17),
                   (cx-4,y+16),(cx-2,y+11)],hair,INK)
        d.line((cx-1,y+7,cx+1,y+12,cx-1,y+15),mid,2)
        d.line((cx-2,y+6,cx+2,y+6),a.trim,2)
    if style == "braid":
        cx = 28 if left else 11
        if back:
            cx = 20
        dx = 1 if left else -1
        d.polygon([(cx-3,y+5),(cx+3,y+4),(cx+3,y+12),(cx+dx*4,y+18),
                   (cx+dx*3,y+11)],hair,INK)
        for k in range(4):
            x = cx + dx*(k//2)
            v = y+6+k*3
            d.ellipse((x-2,v,x+2,v+4),mid,hair)
            d.point((x-1,v+1),shine)
        d.line((cx-2,y+6,cx+2,y+6),a.trim,2)
    rows = (HAIR if style in ("tousled","part","tails") else DOME) + (BACK if back else SIDE if side else FRONT)
    if not side and not back and style in FRINGES:
        rows[6:9] = FRINGES[style]
    for row, pixels in enumerate(rows):
        for col, token in enumerate(pixels):
            if token == ".":
                continue
            if blink and row in (10,11) and not back and col in ((11,12) if side else (4,5,8,9)):
                token = "x" if row == 10 else "t"
            x = 15-col if left and row >= 6 else col
            d.point((12+x,y+row),colors[token])
    if not back:
        if not blink:
            for x in ([15 if left else 24] if side else [17,22]):
                d.line((x,y+10,x,y+11),INK)
                d.point((x-1,y+10),BONE)
        if style in ("tousled","bob","braid"):
            d.point((19 if not side else (15 if left else 24),y+13),"#ad4235")
        if style in ("silver","knot","part"):
            for x in ([14 if left else 24] if side else [17,22]):
                d.rounded_rectangle((x-2,y+9,x+2,y+12),1,outline="#59373b")
                d.point((x-1,y+10),BONE)
        if style in ("flatcap","cap") and a.key != "porter":
            x = (15 if left else 24) if side else 20
            d.line((x-2,y+12,x+2,y+12),mid,2)
            d.point((x-2,y+12),shine)
        if style in ("bun","braid","bob","ponytail","tails"):
            d.point((13 if not left else 26,y+12),"#ffc648")
            d.point((15 if not left else 24,y+11),"#eb7a59")
    if style == "non":
        y -= 2
        d.polygon([(6,y+8),(18,y-2),(21,y-2),(33,y+8),(28,y+10),(11,y+10)],"#ad6038",INK)
        d.polygon([(8,y+7),(19,y-1),(29,y+7)],"#f6bd63")
        for x in (10,14,18,22,26):
            d.line((19,y-1,x,y+7),"#ffe594")
        d.line((9,y+8,30,y+8),BONE)
    if style in ("flatcap","cap","hardhat","scarf"):
        cap = {"flatcap":"#b28959","cap":a.trim,"hardhat":"#f9af23","scarf":"#b35345"}[style]
        d.polygon([(11,y+7),(12,y+3),(16,y),(23,y),(27,y+2),(28,y+7)],tint(cap,-.43),INK)
        d.polygon([(13,y+5),(14,y+3),(17,y+1),(21,y+1),(24,y+4),(24,y+5)],cap)
        d.line((15,y+3,18,y+2,21,y+2),tint(cap,.5))
        ext = 4 if side and style != "scarf" else 0
        d.rectangle((11-(ext if left else 0),y+6,28+(0 if left else ext),y+8),cap,INK)
        d.line((13,y+7,20,y+7),tint(cap,.52))
        if style == "hardhat":
            d.line((20,y+1,20,y+6),BONE)
        if style == "scarf":
            for x in range(13,27,3):
                d.point((x,y+5),BONE)


def body(a, face, i, work=""):
    im = Image.new("RGBA", (40,40))
    d = ImageDraw.Draw(im)
    side, left, back = face in ("left","right"), face == "left", face == "up"
    sign = -1 if left else 1
    step = (0,0,-3,-2,1,3,2,-1)[i] if not work else 0
    sitting = work == "fan"
    y = a.height + int(abs(step)==3 or (bool(work) and i in (2,3,6))) + 3*int(sitting)
    w = a.width - int(side)
    shirt, trim = a.fabric, a.trim
    shade, lit = tint(shirt,-.44), tint(shirt,.46)
    low, skin, high = SKINS[a.skin]
    d.ellipse((10,32,31,36),(38,24,33,90))
    d.ellipse((14,33,27,35),(36,20,38,130))
    if sitting:
        d.rounded_rectangle((11,28,28,34),2,RED,INK)
        d.line((13,29,26,29),"#ff8e54")
    for direction in (-1,1):
        x = 20+direction*(1 if side else 3)
        ankle = x+(step*direction*sign if side else 0)
        foot = 34-int((i in (3,4) if direction < 0 else i in (6,7)) and not work)*2
        toe = ankle+(sign*2 if side else direction)
        d.line((x,26,ankle,foot-1),INK,6)
        d.line((x,26,ankle,foot-2),NAVY,4)
        d.line((x-1,27,ankle-1,foot-3),"#676083")
        d.rectangle((toe-2,foot-2,toe+2,foot),INK)
        d.line((toe-1,foot-1,toe+1,foot-1),high if a.skin else "#efbb80")
    collar = y+13
    bottom = 29 if a.crown in ("silver","knot","braid") else 27
    d.polygon([(20-w,collar+2),(18,collar-1),(22,collar-1),(20+w,collar+2),
               (21+w,bottom-1),(20+w,bottom),(20-w,bottom),(19-w,bottom-1)],shade,INK)
    d.polygon([(20-w+1,collar+2),(20,collar),(18+w,collar+1),
               (19+w,bottom-4),(21,bottom-3),(23,bottom-2),(20-w+1,bottom-1)],shirt)
    d.line((21-w,collar+2,19,collar+1),lit)
    d.line((21-w,bottom-2,19,bottom-2),lit)
    if a.task in ("bread","bottle","fish","greens","cloth") and not back:
        cx = 20+(3*sign if side else 0)
        d.polygon([(cx-3,collar+1),(cx+2,collar+1),(cx+4,bottom),(cx-4,bottom)],trim,INK)
        d.line((cx-2,bottom-3,cx+2,bottom-3),tint(trim,.64))
        d.line((cx-2,collar+2,cx-2,bottom-4),tint(trim,.28))
        if a.key == "co_lan":
            d.line((cx+1,collar+2,cx+1,bottom-1),"#ffe2a0")
        if a.key == "chu_bay":
            d.line((cx-1,collar+3,cx+1,collar+3),"#9cd6db")
    elif a.key in ("tuan","tourist","student"):
        d.line((16,collar,25,bottom-2),BONE,2)
        d.rounded_rectangle((21,bottom-5,28,bottom+1),1,trim,INK)
        d.line((22,bottom-3,27,bottom-3),tint(trim,.62))
        d.point((25,bottom-2),BONE)
    elif a.key in ("electric_box","porter"):
        for x in (16,23):
            d.line((x,collar,x,bottom-1),trim,2)
        d.line((14,bottom-3,26,bottom-3),BONE)
    elif a.height >= 9:
        d.line((16,bottom-2,24,bottom-2),trim,2)
        if a.key == "children":
            d.polygon([(17,25),(23,25),(26,30),(14,30)],"#71334c",INK)
    else:
        d.line((20,collar+1,20,bottom-1),shade)
        for r in range(collar+2,bottom,3):
            d.point((21,r),trim)
        if a.key == "ba_sau":
            for x,h in [(16,23),(24,25),(17,27)]:
                d.line((x-1,h,x+1,h),BONE)
                d.point((x,h-1),trim)
    head(im,a,face,y,i==1 and not work)
    hand = [(26,25),(24,23),(22,21),(25,22),(28,24),(29,26),(27,26),(26,25)][i]
    if sitting:
        hand = (25+i%3,25+i%2)
    for direction in ([sign] if side else [-1,1]):
        x = 20 if side else 20+direction*w
        hx,hy = (x-step*sign if side else x+direction), min(29,collar+8+direction*step//2)
        if work:
            hx,hy = hand if direction == 1 else (16,25)
        d.line((x,collar+2,hx,hy),INK,5)
        d.line((x,collar+2,hx,hy),skin,3)
        d.line((x,collar+2,(x+hx)//2,(collar+hy+2)//2),shirt if direction == -1 else shade,3)
        d.line((x-1,collar+2,x+1,collar+2),lit if direction == -1 else shirt)
        d.point((hx-1,hy-1),high)
    if work == "broom":
        tip = 29 + (-5,-2,1,3,5,3,0,-3)[i]
        x,h = hand
        d.line((x-2,h-6,tip,32),INK,3)
        d.line((x-2,h-6,tip,32),CARAMEL)
        d.polygon([(tip-1,29),(tip+1,29),(tip+4,35),(tip-4,35)],"#b67a45",INK)
        for dx in range(-2,3,2):
            d.line((tip,31,tip+dx,34),"#ffc967")
        d.line((tip-1,30,tip+1,30),RED)
    elif work and a.key == "co_man":
        x, h = hand
        d.line((x+2,h-4,x-1,h+2),BONE,2)
        d.ellipse((x-4,h,x+1,h+3), "#db9e5c", INK)
        d.rounded_rectangle((11,25,22,31),2,"#609085",INK)
        d.ellipse((11,24,22,27), "#edbd70",INK)
        d.line((13,29,19,29),"#bce4c0")
    elif work:
        draw_tool(d,work,*hand,i)
    if a.key == "drum_boy":
        d.rounded_rectangle((14,22,26,29),2,"#ac382b",INK)
        d.ellipse((14,21,26,25),"#ffe093",INK)
        d.line((15,27,25,27),"#ff9c46")
        d.line((12,20,17,24),CARAMEL,2)
    if a.key == "children":
        d.polygon([(28,20),(33,22),(34,28),(29,30),(25,26)],RED,INK)
        d.line((29,22,29,28),"#ffbd42",3)
        d.line((29,30,29,32),CARAMEL)
    return im


def frames(key, start, task):
    """The old work timing and pose IDs are part of NPC stream restoration."""
    texture = "res://assets/characters/residents/people.png" if task else "res://assets/block/player.png"
    lines = ['[gd_resource type="SpriteFrames" format=3]', '',
             f'[ext_resource type="Texture2D" path="{texture}" id="1"]']
    poses = []

    def pose(name, row, col, holds, speed, loop=True):
        cells = []
        for j, duration in enumerate(holds, col):
            k = f"{row}_{j}"
            lines.extend(["", f'[sub_resource type="AtlasTexture" id="{k}"]', 'atlas = ExtResource("1")',
                          f'region = Rect2({j*40}, {(start+row)*40}, 40, 40)', 'filter_clip = true'])
            cells.append(f'{{"duration": {duration}, "texture": SubResource("{k}")}}')
        poses.append(f'{{"frames": [{", ".join(cells)}], "loop": {str(loop).lower()}, '
                     f'"name": &"{name}", "speed": {speed}}}')

    for row, direction in enumerate(DIRECTIONS):
        pose("idle_"+direction,row,0,[2.5,0.16],1.0)
        pose("walk_"+direction,row,2,[1]*6,7.5 if task else 10.0)
    if task:
        pose("work",4,0,[1.7,1,1,1,1,1,1,1.6],5.5,False)
    if key == "co_hoa":
        pose("work_alt",5,0,[1.2,1,1,1,1,1.4],6.0,False)
    lines.extend(["","[resource]","animations = [",",\n".join(poses),"]",""])
    (OUT / f"{key}_frames.tres").write_text("\n".join(lines),encoding="utf-8",newline="\n")


def main():
    OUT.mkdir(exist_ok=True)
    frames("player",0,None)
    atlas = Image.new("RGBA",(320,(len(CAST)*5+1)*40))
    preview = Image.new("RGBA",(400,40*(len(CAST)+len(STORY)+len(VISITORS)+1)),"#f8dfb4")
    for col in range(8):
        preview.paste(hero("down",col),(40*col,0),hero("down",col))
    start = 0
    for index, a in enumerate(CAST):
        frames(a.key,start,a.task)
        for row, face in enumerate(DIRECTIONS):
            for i in range(8):
                image = body(a,face,i)
                atlas.paste(image,(40*i,40*(start+row)))
                if i in (0,3):
                    preview.paste(image,(40*(row*2+int(i>0)),40*(index+1)),image)
        for k, work in enumerate([a.task,"cloth"] if a.key == "co_hoa" else [a.task]):
            for i in range(6 if k else 8):
                image = body(a,"down",i,work)
                atlas.paste(image,(40*i,40*(start+4+k)))
                if not k and i in (0,4):
                    preview.paste(image,(320+10*i,40*(index+1)),image)
        start += 6 if a.key == "co_hoa" else 5
    atlas.save(OUT/"people.png")
    visitors = Image.new("RGBA",(240,len(VISITORS)*160))
    for j,a in enumerate(VISITORS):
        for row,face in enumerate(DIRECTIONS):
            for col in range(6):
                image = body(a,face,col+2)
                visitors.paste(image,(col*40,(4*j+row)*40))
                if col in (0,3):
                    preview.paste(image,(40*(row*2+int(col>0)),40*(1+len(CAST)+j)),image)
    visitors.save(OUT/"visitors.png")
    story = Image.new("RGBA",(80,40*len(STORY)))
    for row,a in enumerate(STORY):
        for col in range(2):
            image = body(a,"down",col)
            story.paste(image,(40*col,40*row))
            preview.paste(image,(40*col,40*(1+len(CAST)+len(VISITORS)+row)),image)
    story.save(OUT/"story.png")
    for sheet in [atlas,visitors,story]:
        for y in range(0,sheet.height,40):
            for x in range(0,sheet.width,40):
                box = sheet.crop((x,y,x+40,y+40)).getbbox()
                if box:
                    assert min(box[:2]) > 0 and box[2] < 40 and box[3] == 37, (x,y,box)
    board = Image.new("RGB",(400,560),"#f8dfb4")
    board.paste(preview.crop((0,0,400,520)))
    for j in range(6):
        y = 520+40*j
        board.paste(preview.crop((0,y,40,y+40)),(40*j+80,520))
    board.resize((1200,1680),Image.Resampling.NEAREST).save(
        OUT.parents[2]/"docs/images/graphics-overhaul/residents.png")


if __name__ == "__main__":
    main()
