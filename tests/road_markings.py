"""Check actual painted tiles and a two-lane road straddling a chunk edge."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import generate_terrain as terrain

cells, _ = terrain.read_map()
kinds = {p: terrain.material(*z) for p,z in cells.items()}
terrain.country_roads(cells,kinds)
lines = terrain.center_lines(cells,kinds)
pitch = terrain.court()
assert set(lines.values()) == {0,1,2,3}
for (x,y),side in lines.items():
    dx,dy = terrain.DIR[side]
    assert lines[x+dx,y+dy] == (side+2)%4
    assert (x+dy,y+dx) not in lines
    im = terrain.ground_cell((x,y),cells,kinds,pitch,lines)
    pixels = {(u,v) for u in range(32) for v in range(32)
              if im.getpixel((u,v)) in ((237,185,98),(255,215,130),(176,137,89))}
    assert len(pixels)==22 and all((v,31-u,31-v,u)[side]==0 for u,v in pixels)

crossings = 0
for pos,z in cells.items():
    if z not in ((6,4,2),(6,5,2)):
        continue
    im = terrain.ground_cell(pos,cells,kinds,pitch,lines)
    if z[1]==5:
        im = im.transpose(terrain.Image.Transpose.ROTATE_90)
    white = (238,225,192)
    assert sum(im.getpixel((4,y))==white for y in range(32))==16
    assert all(im.getpixel((x,4)) in (white,(210,197,168)) for x in range(3,29))
    assert pos not in lines
    crossings += 1
assert crossings==40

strip = {(x,y):(6,2 if x==0 else 0,2) for y in (31,32) for x in (-1,0,1)}
surface = dict.fromkeys(strip,"asphalt")
assert terrain.center_lines(strip,surface)=={(0,31):2,(0,32):0}
strip[0,30] = (6,0,2)
surface[0,30] = "asphalt"
assert not terrain.center_lines(strip,surface)
assert kinds[10,-12]=="concrete" and kinds[10,-13]=="shoulder"
assert kinds[-17,-12]=="earth" and kinds[63,-14]=="gravel"
assert not any(y < (-3 if x>=48 else 0) for x,y in lines)
print(f"Roads verified: {len(lines)//2} dashes, {crossings//2} zebra crossings.")
