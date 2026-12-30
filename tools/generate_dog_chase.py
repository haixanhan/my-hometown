"""Original 48x32 dog frames. Rows are right, toward camera and away.
Frames 0..7 gallop, 8 alert, 9 bark, 10 brake, 11 pant, 12 play, 13 tired.
"""
from math import sin, pi
from pathlib import Path
from PIL import Image, ImageDraw

INK, FUR, DARK, BIB = "#392a36", "#df8746", "#93462c", "#ffdd98"
RED, GOLD = "#bb3834", "#ffc152"


def dog(frame, view):
    tile = Image.new("RGBA", (48, 32))
    d = ImageDraw.Draw(tile)
    running = frame < 8
    phase = frame*pi/4 if running else 0
    bob = [0,-2,-3,-2,0,1,0,-1][frame] if running else {9:2,10:2,11:1,12:2,13:5}.get(frame,0)
    y = 18+bob

    def stroke(path, tone, width):
        d.line(path, INK, width+2, joint="curve")
        d.line(path, tone, width, joint="curve")

    def oval(x, z, w, h, tone, outline=INK):
        d.ellipse((x-w,z-h,x+w,z+h), tone, outline)

    def face(x,z,side):
        if side:
            oval(x,z,7,6,FUR)
            tip = (x-10,z-5) if running or frame==9 else (x-6,z-10) if frame==8 else (x-10,z+2)
            d.polygon([(x-2,z-5),tip,(x-7,z+3),(x-3,z+2)],DARK,INK)
            d.line((x-6,z-2,x-4,z),FUR)
            if running or frame in (9,11,12,13):
                oval(x+4,z+5,4,2,INK)
                d.rectangle((x+4,z+5,x+6,z+7),RED)
            oval(x+6,z+2,5,2,BIB)
            oval(x+10,z+1,1,1,INK)
            d.line((x+2,z-4,x+5,z-3),INK)
            d.rectangle((x+3,z-2,x+4,z),INK)
            d.point((x+3,z-2),"white")
        else:
            oval(x,z,8,7,FUR)
            for s in [-1,1]:
                d.polygon([(x+s*4,z-6),(x+s*11,z-(6 if running else 2)),(x+s*7,z+2)],DARK,INK)
                if view==1:
                    d.line((x+s*5,z-3,x+s*2,z-2),INK)
                    oval(x+s*4,z,1,1,INK)
                    d.point((x+s*4,z-1),"white")
            if view==1:
                oval(x,z+4,5,2,BIB)
                oval(x,z+2,2,1,INK)
                if frame!=8:
                    oval(x,z+6,2,2,RED)

    if view==0:
        stretch = [0,1,2,1,0,-1,-2,-1][frame] if running else 0
        hip, chest = 16-stretch, 28+stretch
        tail = [(hip,y),(9,y-2),(3,y-2+round(2*sin(phase)))] if running else [(hip,y),(10,y-3),(8,y-8),(12,y-10)]
        if frame==13:
            tail = [(hip,y),(9,25),(4,24)]
        stroke(tail,FUR,3)
        d.point(tail[-1],BIB)
        for i in [0,2,1,3]:
            x = hip if i<2 else chest
            s = -1 if i<2 else 1
            swing = round(7*sin(phase-(i%2)*.9))*s if running else (s*5 if frame in (10,13) else 0)
            foot = 27 - (round(max(0,sin(phase+(i%2)*1.3))*4) if running else 0)
            x += 2*(i%2)-1
            stroke([(x,y),(x+s*2+swing//2,y+4),(x+swing,foot-1)],DARK if i%2==0 else FUR,3)
            d.line((x+swing-1,foot-1,x+swing+1,foot-1),BIB)
        oval(22,y,11+stretch,5,FUR)
        d.line((14,y-2,20,y-3,25,y-3),"#ffc477",2)
        d.line((22,y+3,29,y+3),BIB,2)
        d.line((chest-2,y-3,chest+2,y+4),RED,3)
        d.point((chest+1,y+4),GOLD)
        face(chest+4,y-(7 if frame==8 else 3),True)
    else:
        for i in range(4):
            s = -1 if i%2==0 else 1
            x = 24+s*(4+i//2)
            foot = 27-round(5*max(0,sin(phase+i*1.7))) if running else 27
            stroke([(x,y),(x+s*2,foot-1)],DARK if i<2 else FUR,3)
            d.line((x+s*2-1,foot-1,x+s*2+1,foot-1),BIB)
        if view==2:
            face(24,y-8,False)
        oval(24,y,8,6,FUR)
        if view==1:
            oval(24,y+1,5,5,BIB,DARK)
            d.line((18,y,30,y),RED,2)
            face(24,y-6,False)
        else:
            stroke([(24,y+2),(24+round(5*sin(phase)),y-4),(26,y-7)],BIB,3)
    return tile


if __name__ == "__main__":
    atlas = Image.new("RGBA", (48*14,32*3))
    for row in range(3):
        for col in range(14):
            atlas.paste(dog(col,row),(48*col,32*row))
    atlas.save(Path(__file__).resolve().parents[1]/"assets/characters/dog_chase.png")
