"""Pixel art for Bác Năm's street kitchen. Run locally with generate_pho.py."""
from PIL import Image, ImageDraw
from generate_pho import ASSETS, INK, CREAM, NAM, TEAL
from generate_neighborhood_cast import Person, draw_person, CAST

DINERS = [
    ("driver", "#483537", "#53b06f", "#246651", "cap"),
    ("reader", "#aca590", "#fff0ce", "#bf9471", "elder"),
    ("clerk", "#433133", "#dfa6be", "#995966", "bob"),
    ("student", "#282630", "#f4f2d6", "#5386a5", "ponytail"),
    ("builder", "#473437", "#42809f", "#2e556d", "cap"),
    ("shopper", "#483130", "#c4604a", "#963d40", "bun"),
    ("regular", "#433534", "#80a7a2", "#456761", "shirt"),
    ("visitor", "#794335", "#dd9b44", "#ac5231", "sunhat")
]


def guests():
    sheet = Image.new("RGBA", (40*28, 40*10))
    people = [Person(key, hair, shirt, shade, "#b3372d", "#434557", style)
              for key, hair, shirt, shade, style in DINERS] + [NAM, CAST[0]]
    for row, person in enumerate(people):
        for col in range(28):
            direction = ("down", "up", "left", "right")[col//6] if col < 24 else ("down","down","left","right")[col-24]
            im = draw_person(person, direction, col % 6 if col < 24 else int(col == 25), col < 24)
            d = ImageDraw.Draw(im)
            y = -int(col < 24 and col % 6 in (1,4))
            if row in (0,4,8):
                hat, trim = [("#48a75c", "#eaca5a"), ("#efa637","#fff7b0"), (CREAM,"#c35039")][(0,4,8).index(row)]
                d.rounded_rectangle((11,2+y,28,9+y),3,hat,INK)
                d.line((12,7+y,27,7+y),trim,2)
                if row == 8:
                    d.rectangle((15,19+y,24,28+y),TEAL,INK)
                    d.rectangle((12,18+y,14,23+y),CREAM)
                    if direction == "down":
                        d.line((16,15+y,19,14+y,22,15+y),"#665649")
            if direction == "down":
                if row in (1,2,6):
                    for x in (14,21):
                        d.rectangle((x,10+y,x+4,13+y),outline="#584441")
                    d.line((18,11+y,21,11+y),INK)
                if row == 3:
                    d.polygon([(17,18+y),(22,18+y),(20,24+y)],"#cd352d")
                if row == 5:
                    for x,z in [(17,19),(22,21),(18,24)]:
                        d.rectangle((x,z+y,x+1,z+1+y),"#ffda58")
                if row == 7:
                    d.rectangle((17,21+y,23,25+y),"#52404b",INK)
                    d.ellipse((19,22+y,21,24+y),"#9aaba6")
            sheet.paste(im,(40*col,40*row))
    sheet.save(ASSETS/"characters/pho_customers.png")


def kitchen():
    im = Image.new("RGBA",(216,80))
    d = ImageDraw.Draw(im)
    def box(x,y,w,h,fill,border=INK):
        d.rectangle((x,y,x+w-1,y+h-1),fill,border)
    box(11,23,194,53,"#7e4030")
    for i in range(13):
        x = i*15+12
        box(x,28,12,40,"#a45d3b","#b97545")
        d.line((x+3,40,x+3,65),"#8c4c32")
    box(12,40,192,24,"#492e2e")
    for x in (13,199):
        box(x,25,4,45,"#dea059")
    box(7,60,202,13,"#883a2a")
    box(8,60,200,4,"#ebae62")
    for x in range(12,205,6):
        d.line((x,65,x+2,68,x+4,65),"#ffb04a")
    # Glass beef cabinet and rice noodle baskets
    box(148,31,43,32,"#7c9e98")
    box(151,34,37,25,"#574039")
    for x in range(153,186,8):
        d.line((x+2,34,x+2,38),"#c3cec0")
        d.ellipse((x,37,x+7,46),"#b94d38",INK)
        d.line((x+2,39,x+4,43),"#ef9870")
        d.ellipse((x,51,x+8,57),"#ffdf9e","#9e7258")
        d.arc((x+1,52,x+6,56),60,350,CREAM)
    d.line((149,48,189,48),"#cbdfc2",2)
    for x in (154,162,180):
        d.line((x,41,x+6,35),"#aee2dc")
    box(147,30,45,4,"#669699")
    # Blackboard, condiments, herbs and scallions
    box(23,33,23,25,"#c78e4f")
    box(25,35,19,21,"#314a42")
    for y in (39,44,49):
        d.line((27,y,34,y),CREAM)
        d.line((37,y,41,y),"#efb256")
    for x in (16,123):
        box(x,56,22,7,"#b77b3f")
        for i in range(10):
            k=x+i*2
            d.line((k,57,k-3,46+i%5),INK,3)
            d.line((k,57,k-3,46+i%5),"#83be53",2)
            d.point((k-3,46+i%5),"#daf273")
    for x in (39,78,111):
        for i in range(3 if x != 78 else 5):
            y=61-i*3
            d.polygon([(x,y-4),(x+12,y-4),(x+9,y),(x+3,y)],"#eff1db",INK)
            d.line((x+2,y-2,x+10,y-2),"#3a82a0")
    # Stock pot with handles
    box(50,51,31,11,"#532b24")
    box(49,39,33,5,"#929583")
    box(52,41,27,15,"#788181")
    box(55,42,4,13,"#bbcac2",None)
    box(61,42,2,13,"#e3e6c8",None)
    d.ellipse((51,36,79,44),"#dce2ce",INK)
    d.ellipse((53,38,77,42),"#c0803e","#71412a")
    for x in (55,60,67,73):
        d.point((x,40),CREAM)
    for x in (18,194):
        d.line((x,17,x,37),INK,2)
        d.ellipse((x-6,33,x+6,48),"#d84128",INK)
        d.ellipse((x-3,34,x+3,47),"#ff9339")
        d.line((x,35,x,46),"#ffe486")
        d.line((x,49,x,53),"#f9ae3a",2)
    # Wide striped canopy and scalloped hem
    for i in range(18):
        x=12*i
        a,b = (("#e55837","#9e332d") if i%2==0 else ("#f5d8a3","#c8935a"))
        u = 12+i*10.6
        d.polygon([(u,10),(u+11,10),(x+12,27),(x,27)],a,b)
        d.line((u+1,12,x+1,26),CREAM if i%2 else "#ff8d4f")
        d.rounded_rectangle((x,26,x+11,33),3,b,INK)
        d.line((x+2,29,x+9,29),a,2)
    box(9,7,198,5,"#88352b")
    box(40,3,136,16,"#88352b")
    box(41,4,134,14,"#a84829","#ffd388")
    im.save(ASSETS/"tilesets/pho_kitchen.png")


if __name__ == "__main__":
    guests()
    kitchen()
