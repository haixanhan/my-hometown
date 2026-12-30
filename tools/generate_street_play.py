"""Build small neighbourhood surprises on clear cells of the compiled map."""
import json,base64,pathlib
p=pathlib.Path(__file__).resolve().parents[1]/'data/world/chunks'
out={}
a=json.loads((p/'index.json').read_text(encoding='utf8'));g=base64.b64decode(a['minimap'])
ox,oy=map(int,a['bounds']['origin']);w=int(a['bounds']['size'][0]);block=set();houses=set()
for f in a['chunks']:
 c=json.loads((p/f['file']).read_text(encoding='utf8'))
 u,v=c['origin_tile']
 for layer in ('Buildings','Props'):
  for x,y,*_ in c['layers'].get(layer,[]):
   block.add((x+u,y+v))
   if layer=='Buildings':houses.add((x+u,y+v))
for k,d in a['regions'].items():
 x0,y0=map(int,d['origin']);nx,ny=map(int,d['size'])
 def val(x,y):
  if not (0<=x<nx and 0<=y<ny):return 0
  x+=x0;y+=y0
  return 0 if (x,y) in block else g[(y-oy)*w+x-ox]
 used=[]
 rows=[]
 def add(kind,x,y):
  cells=[(i,j) for i in range(1,nx-1) for j in range(1,ny-1)
         if val(i,j) in (1,2) and (kind!='door' or (i+x0,j+y0-1) in houses)
         and all((i-u)**2+(j-v)**2>=4 for u,v in used)]
  if not cells: return
  pt=min(cells,key=lambda q:(q[0]-x)**2+(q[1]-y)**2)
  used.append(pt)
  rows.append([kind,*pt])
 if k=='bo_song':
  add('boat',30,6)
  add('stone',37,12)
  add('boat',33,19)
  add('stone',31,22)
 if k in ('truong_hoc','cong_vien','neighborhood'):
  x,y={'truong_hoc':(27,24),'cong_vien':(14,15),'neighborhood':(15,19)}[k]
  add('ball',x,y)
  if k!='neighborhood':add('swing',x-4,y+2)
 if k in ('neighborhood','trung_tam','ngoai_o'):
  for x,y in [(9,18),(26,12),(35,25)]:add('door',x,y)
 if k not in ('canh_dong','bo_song'):
  add('bike',9,10)
  add('bike',nx-3 if k=='truong_hoc' else nx-9,ny-7)
  add('can',11,10)
  add('bin',15,10)
  add('can',nx-6 if k=='truong_hoc' else nx-12,ny-5)
  if k!='cong_vien':
   add('awning',nx//2,ny//2)
 for i in range(3):
  add('leaves',7+i*10,ny//2+(-1)**i*4)
  add('flowers',9+i*10,ny//2-(-1)**i*5)
 if k in ('canh_dong','ngoai_o','bo_song'):
  for x,y in [(10,14),(12,14),(25,12),(29,19)]:add('mimosa',x,y)
 out[k]=rows
(p.parent/'street_play.json').write_text(json.dumps(out,indent=1)+'\n',encoding='utf8')
print(sum(map(len,out.values())), 'spots')
