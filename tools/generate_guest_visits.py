"""Draw the visiting cast at native resolution on the town's existing rig."""
from pathlib import Path
from PIL import Image, ImageDraw
from generate_neighborhood_cast import Person, draw_person, INK, arm, SKIN, SKIN_SHADE, SKIN_LIGHT
from generate_street_life import scooter, scooter_vertical
from generate_town_details import bike

OUT = Path(__file__).resolve().parents[1] / "assets/characters"
PEOPLE = [
    Person("den","#463631","#dd7445","#a44a3e","#4b6b76","#355263","bag"),
    Person("loc","#342e38","#fff1ca","#c5a77d","#c84338","#4a4b51","shirt"),
    Person("tu","#8d8073","#619c98","#345967","#f2cb66","#554042","elder_cap"),
    Person("visitor","#493642","#91cce2","#536987","#fbdb9e","#42455c","shirt"),
    Person("vintage","#61524b","#ddb36d","#ac643e","#803733","#424c54","shirt"),
]
CREAM = "#fff1c8"


def guest(row, f):
    im = Image.new("RGBA",(64,56))
    d = ImageDraw.Draw(im)
    if row==5:
        bike(d,f%6,0,False)
        d.rectangle((20,10,35,16),"#61524b",INK)
        d.line((25,19,32,19),INK,2)
        d.rectangle((23,23,30,29),"#ddb36d")
        d.line((23,30,30,30),"#803733")
        return im
    if row==6:
        im.alpha_composite(draw_person(PEOPLE[3],"right",f%6,True),(12,14))
        return im
    spec = PEOPLE[row]
    body = draw_person(spec,"down",int(f==5))
    body.paste((0,0,0,0),(27,21,32,31))
    im.alpha_composite(body,(12,14))
    beat = (0,1,3,5,6,4,2,0)[f]
    def reach(x,y):
        arm(d,(38,35),(x,y),spec.shade,(SKIN,SKIN_SHADE,SKIN_LIGHT))
    if row==0:
        d.line((26,23,41,23),INK,3)
        d.line((26,22,41,22),CREAM,2)
        reach(44,39-beat)
        d.line((44,41-beat,49,26-beat),INK,2)
        d.rounded_rectangle((45,18-beat,52,29-beat),1,"#43617a",INK)
        d.rectangle((46,19-beat,48,21-beat),INK)
        d.point((47,20-beat),CREAM)
        d.line((47,26-beat,50,26-beat),"#86b1bb")
        d.line((25,42,32,34+beat//2),INK,2)
        d.ellipse((30,32+beat//2,34,34+beat//2),CREAM,INK)
    elif row==1:
        d.rectangle((26,35,37,42),"#963d33",INK)
        for x in [27,36,31]:
            d.ellipse((x-5,11,x+5,21),CREAM,INK)
        d.rectangle((25,17,39,23),CREAM,INK)
        d.line((26,22,38,22),"#d35235",2)
        y = 40-beat
        reach(43,y)
        d.line((41,y,49,y),INK,3)
        d.pieslice((46,y-5,62,y+5),0,180,"#485566",INK)
        d.line((47,y,61,y),"#9aa6ae")
        for j,c in enumerate(["#ed8c37","#87b454","#fada7c","#d95932","#e8af47"]):
            h=(0,4,10,15,17,13,6,0)[(f+j//2)%8]
            x=48+j*3
            d.rectangle((x,y-h-3,x+2,y-h-1),c,INK)
            d.point((x+1,y-h-2),c)
        d.rectangle((18,46,44,51),"#914734",INK)
        d.line((18,46,44,46),CREAM)
        d.line((21,44,41,44),INK,3)
    elif row==2:
        d.line((27,27,39,27),INK)
        for x in (30,36):
            d.ellipse((x-2,25,x+2,29),"#f6dcae",INK)
            d.point((x,27),INK)
        d.rectangle((24,36,37,45),CREAM,INK)
        d.line((30,37,30,44),"#c09c6a")
        for y in [38,40,42]:
            d.line((26,y,28,y),"#887261")
        reach(39,38+beat)
        d.line((40,34+beat,34,39+beat),"#733522",2)
        d.rectangle((20,47,45,50),"#f4c456",INK)
        for x in range(22,45,3):
            d.point((x,48),INK)
    elif row==3:
        d.polygon([(25,23),(21,19),(28,20),(27,15),(32,18),(38,15),(39,21)],spec.hair,INK)
        d.line((32,35,33,41),"#ad3940",2)
        reach(42,33-beat)
        d.line((42,33-beat,42,29-beat),SKIN_LIGHT,2)
        for j in range(3):
            y=8+j*2
            d.line((23+j,y,29+j+beat,y),"#85f2eb")
            d.line((37,y,41+j,y),"#ffe88a")
    elif row==4:
        d.rectangle((26,26,39,28),INK)
        d.line((29,26,30,27),"#88cbce")
        d.line((35,26,36,27),"#88cbce")
        reach(42-beat,32-beat)
        d.line((26,41,37,41),"#603c30",2)
        for x in [14,47]:
            d.ellipse((x-8,34,x+8,50),outline=INK,width=2)
            d.ellipse((x-6,36,x+6,48),outline="#a8a79b")
        d.line((14,42,23,30,31,43,14,42,31,43,43,30,47,42),"#31585a",2)
        d.line((18,30,26,30),INK,3)
        d.line((42,31,43,27,49,27),INK,2)
    return im


def generate():
    sheet = Image.new("RGBA",(64*8,56*7))
    for row in range(7):
        for f in range(8):
            sheet.alpha_composite(guest(row,f),(64*f,56*row))
    sheet.save(OUT/"guest_visits.png")
    pair = Image.new("RGBA",(48*6,32*3))
    for row in range(3):
        for f in range(6):
            frame = Image.new("RGBA",(48,32))
            d = ImageDraw.Draw(frame)
            if row==0:
                scooter(d,f)
                d.polygon([(7,17),(9,10),(15,9),(18,17),(13,19)],"#65aeba",INK)
                d.line((11,17,16,20,16,24),INK,3)
                d.line((14,12,19,15,21,14),SKIN,2)
                d.ellipse((8,1,18,11),"#e08645",INK)
                d.line((10,3,14,2),CREAM)
                d.line((15,7,18,7),INK)
                d.line((10,13,5,10-f//2),SKIN,2)
            else:
                scooter_vertical(d,f,row==1)
                d.ellipse((15,0,23,8),"#e08645",INK)
                d.line((17,2,20,1),CREAM)
            pair.alpha_composite(frame,(48*f,32*row))
    pair.save(OUT/"guest_scooter.png")


if __name__=="__main__":
    generate()
