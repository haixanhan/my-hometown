"""Native four-way neighborhood residents and a small pushcart bell."""
import math
import wave
from array import array
from PIL import Image, ImageDraw
from generate_neighborhood_cast import Person, INK, ROOT, DIRECTIONS, draw_person

# Keep row numbers in sync with the role lists in pedestrian_manager.gd.
ROSTER = [
    ("cane","elder_cap","b8936e","755449"), ("granny","elder","aa7b91","784267"),
    ("gym","elder","91b896","468177"), ("office","shirt","aac4ca","508096"),
    ("worker","cap","477fa0","365471"), ("case","bob","f2dbac","b97657"),
    ("neighbor","ponytail","d8795f","99413f"), ("uncle","shirt","f1e6c4","b99579"),
    ("basket","bun","87a05d","4d7445"), ("boy","shirt","fff8da","91a7ab"),
    ("girl","ponytail","f7f2df","93a5bd"), ("pupil","bob","fdf5ce","85a6b9"),
    ("bag","bag","d6e5e1","6b9a99"), ("kid","shirt","e97446","a84835"),
    ("ribbon","ponytail","ed9c9b","ac5369"), ("junior","cap","7cc3ba","497986"),
    ("sport","shirt","f2c342","bd6640"), ("sticky","sunhat","c389a8","754678"),
    ("bread","cap","e39a50","a65430"), ("pole","sunhat","689e93","365d59"),
    ("cream","cap","d2edf2","70859b"), ("suitcase","bob","7889a1","4e5d85"),
    ("tourist","sunhat","bf664a","8c4236"), ("runner","ponytail","8db557","426a44"),
]


def frame(row, direction, t, alternate):
    key, style, top, shade = ROSTER[row]
    hair = ("#322b32","#513735","#613f39","#352e31")[(row+alternate)%4]
    if row < 3:
        hair = "#afa999"
    if alternate and row not in range(9,13):
        _,_,top,shade = ROSTER[(row+7)%len(ROSTER)]
    if alternate and 9<=row<=12:
        top,shade = [("fff6d6","ec9b57"),("f6ece3","db7165"),
                     ("a3ccd5","398498"),("98d2ab","469d78")][row-9]
        if key=="bag":
            style="shirt"
    spec = Person(key,hair,"#"+top,"#"+shade,("#a13b30","#406787")[alternate],
                  ("#384363","#604549","#3a5459")[row%3],style)
    im = draw_person(spec,direction,t%6,t<6)
    d = ImageDraw.Draw(im)
    front = direction=="down"
    side = -1 if direction=="left" else 1
    x = 20+side*10
    bob = int(t in (1,4))
    def box(x,y,w,h,color):
        d.rectangle((x,y-bob,x+w-1,y+h-1),color,INK)
    if key=="cane":
        d.line((x-2,24,x,23,x,34),"#4c352a",2)
    if key=="worker":
        box(11,4,18,6,"#f1b340")
        box(10,8,20,3,"#f6c962")
    if key in ("office","case","boy","girl","pupil","bag") and front:
        d.polygon([(17,18),(22,18),(20,24)],"#c43233" if row>=9 else "#35426b")
    if 9<=row<=12 and not front and not alternate:
        pack=14 if direction=="up" else 15-6*side
        d.rectangle((pack,17-bob,pack+10,28-bob),spec.accent,INK)
        d.rectangle((pack+1,22-bob,pack+9,26-bob),"#e59642",INK)
    if 9<=row<=12 and alternate:
        d.line((13,9-bob,26,9-bob),"#"+shade,2)
        d.line((15,23-bob,24,23-bob),"#"+shade,2)
    if key in ("basket","sticky","bread","case"):
        d.arc((x-4,20,x+4,28),180,360,INK,2)
        box(x-6,25,12,7,"#ba7a39" if row!=5 else "#5e4435")
        d.line((x-4,27,x+3,27),"#ffcd76")
    if key=="pole":
        d.line((3,18,36,18),"#664327",2)
        for a in (5,34):
            d.line((a,18,a,26),INK)
            box(a-4,25,9,5,"#d29349")
            d.line((a-3,24,a+2,24),"#589542",3)
    if key=="cream":
        box(x-6,20,13,11,"#63acbc")
        d.line((x-4,24,x+4,24),"#ffede0",2)
        box(x-2,22,5,6,"#e55b4b")
    if key=="suitcase":
        d.line((x,21,x+3,29),INK,2)
        box(x-2,24,9,10,"#ac6252")
        for a in (x,x+5):
            d.point((a,34),INK)
    if key=="tourist" and front:
        box(15,21,10,6,"#516978")
        d.ellipse((18,22,22,26),"#acbcca",INK)
    if key=="ribbon":
        box(10,7,6,4,"#fa484e")
    if key in ("gym","sport","runner"):
        d.line((12,9-bob,27,9-bob),"#f3e8b0",2)
    if 9<=row<=16:
        # Keep the original head pixels. Shorten the legs and torso at fixed rows.
        child=Image.new("RGBA",im.size)
        delta = 5 if row in (9,10,12) else 8
        for y in range(delta,40):
            src=y-delta if y<delta+18 else 18+int((y-18-delta)*17/(17-delta)) if y<35 else y
            child.paste(im.crop((0,src,40,src+1)),(0,y))
        im=child
    return im


def bake():
    sheet=Image.new("RGBA",(40*8,40*4*len(ROSTER)*2))
    for alt in range(2):
        for row in range(len(ROSTER)):
            for side,direction in enumerate(DIRECTIONS):
                for t in range(8):
                    sheet.paste(frame(row,direction,t,alt),(t*40,((row+alt*24)*4+side)*40))
    # Split the tall sheet into two columns for older GPUs.
    out=Image.new("RGBA",(640,3840))
    out.paste(sheet.crop((0,0,320,3840)))
    out.paste(sheet.crop((0,3840,320,7680)),(320,0))
    out.save(ROOT/"passersby.png")
    with wave.open(str(ROOT.parents[1]/"audio/sfx/cart_bell.wav"),"wb") as f:
        f.setparams((1,2,22050,0,"NONE",""))
        pcm=array("h")
        for i in range(22050):
            v=0
            for hit in (0,.18):
                t=i/22050-hit
                if t>0:
                    v+=sum(math.sin(math.tau*freq*t)*weight for freq,weight in
                           ((1733,1),(2951,.55),(4210,.25)))*math.exp(-10*t)*min(1,900*t)
            pcm.append(round(8900*v))
        f.writeframes(pcm.tobytes())


if __name__=="__main__":
    bake()
