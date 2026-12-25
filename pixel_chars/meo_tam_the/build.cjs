const {south,scale,strip,gif,png}=require('../pho_nho/pilot.cjs');
const {execFileSync}=require('node:child_process');
const path=require('node:path');
process.chdir(__dirname);
const python=path.resolve('../../build/nb3-venv/Scripts/python.exe');
const read=(...kinds)=>JSON.parse(execFileSync(python,['-B','rig.py',...kinds]));
const masks={
 S:['.T.........h.','.Tf.......mh.','.TbfTTwmhbhh.','.TffTwwwmhhm.','.TTTwwwwwhhh.','TTTwwwwwwwhhh','TTwxwwwwwxwwh','wwwxwwwwwxwww','cwffwwbwwffwc','.cwwwwwwwwwc.','...ccwwwcc...'],
 NE:['..h......T...','..hm....Tf...','..hhhhTTTff..','..hhhhTTTTT..','.hhhhhhwTTTw.','hhhhhhwwwwww.','hhhhwwwwwwww.','.hhwwwwwwwwc.','.cwwwwwwwwcc.','..ccwwwwwcc..','....cccccc...'],
 N:['.h.........T.','.hm.......fT.','.hmhhhTwwTfT.','.hhhhTTTTTTT.','.hhhhhTTTTTT.','hhhhhhwwTTTTT','hhhhwwwwwwTTT','whwwwwwwwwwww','cwwwwwwwwwwwc','.ccwwwwwwwcc.','...ccccccc...'],
 SE:['.T.........h.','.Tf......hmh.','.TbfTTwwhmhh.','.TffTTwwhhhh.','.TTTTwwwwhhh.','TTTwwwwwwwhhh','TTwxwwwwxwwwh','wwwxwwwwxwwww','cwffwwbwwwfwc','.cwwwwwwwwwc.','...ccwwwcc...'],
 E:['..T.....h....','..Tf...hmh...','..TbfTThmh...','..TTTTThhhh..','.TTTTTwhhhhw.','.TTTwwwwwhhw.','.RRTwwwwwxww.','.cRwwwwwwxwwb','..cwwwffwwww.','...cwwwwwwwc.','....cccccc...']
};
const render=(rig,d,i,kind='walk')=>{
 const p=structuredClone(rig[d][i]),a=['S','SE','E','NE','N','NW','W','SW'].indexOf(d)*Math.PI/4;
 const sn=Math.sin(a),cs=Math.cos(a);
 const sit=kind==='sit', wag=kind==='wag', rear=cs<-.1;
 const angle=i*Math.PI/4;
 if(sit){
  p.RUMP=[0,6,-3];p.WAIST=[0,10,1];p.CHEST[2]=4;
  p.HEAD=[0,23.4+.7*Math.cos(angle),5];
  p.TAIL=[[0,5,-6],[-6,3,-10],[-10,2,-6],[-11+Math.sin(angle)*1.5,2,4+Math.cos(angle)*2]];
 }else if(wag){
  p.TAIL=p.TAIL.map(([x,y,z],k)=>{
   const t=angle-k*.36;
   return [x+Math.sin(t)*k*2.7,y-3*k/2+k*1.7*Math.cos(t),z+2*k*Math.sin(t)**2];
  });
 }else if(kind==='idle'){
  p.TAIL=rig[d][0].TAIL;
 }
 const grid=Array.from({length:32},()=>Array(48).fill('.'));
 const proj=([x,y,z])=>[Math.round(23.5+.70*(z*sn+x*cs)),Math.round(24-.63*y+.22*(z*cs-x*sn))];
 function put(x,y,c){if(x<1||x>=47||y<1||y>=31)throw Error('clipped');grid[y][x]=c}
 function disk([x,y],w,h,c){
  for(let j=-Math.floor(h);j<=h;j++)for(let k=-Math.floor(w);k<=w;k++)
   if((j/h)**2+(k/w)**2<=1)put(x+k,y+j,c);
 }
 function stroke(u,v,r,c){
  const n=Math.max(1,...v.map((x,j)=>Math.abs(x-u[j])));
  for(let j=0;j<=n;j++)disk(u.map((x,k)=>Math.round(x+(v[k]-x)*j/n)),r,r,c);
 }
 function tail(){
  const pts=p.TAIL.map(proj).map(([x,y],k)=>{
   if(!sit&&Math.abs(sn)<.1){
    const sweep=wag?Math.sin(angle-.6)*3:0;
    return [Math.round(24-cs*([0,6,10,11][k]+sweep*k/3)),
            Math.round([rear?17:16,18,15,10][k]+(y-12)*.2)];
   }
   return [x,Math.max(3,y)];
  });
  for(let j=0;j<3;j++)stroke(pts[j],pts[j+1],1.45,['T','h','T'][j]);
  disk(pts[3],1.4,1.5,'w');
 }
 function leg(label,far){
  if(sit&&label[1]==='R'){
   const s=label[0]==='R'?-1:1;
   disk(proj([s*4,6,-2]),3.2,3.4,far?'a':'T');
   stroke(proj([s*5,2,-2]),proj([s*5,2,2]),1.35,far?'u':'w');
   return;
  }
  const [hip,knee,paw,toe]=p[label+'_LEG'].map(proj);
  stroke(hip,knee,1.55,far?'d':label[1]==='R'?'R':'c');
  stroke(knee,paw,1.15,far?'a':'c');
  stroke(paw,toe,1,far?'u':'w');
 }
 function body(){
  const rump=proj(p.RUMP),chest=proj(p.CHEST);
  stroke(rump,chest,4.3,'c');
  stroke(rump.map((v,k)=>v-k),chest.map((v,k)=>v-k),3.7,'w');
  disk([rump[0],rump[1]-1],4,3.4,'T');
  disk([rump[0]-1,rump[1]-2],2,2,'f');
  disk([proj(p.WAIST)[0],proj(p.WAIST)[1]-2],3,2.3,'h');
 }
 function face(){
  const [x,rawY]=proj(p.HEAD),y=Math.max(8,rawY);
  const mirror=sn<-.1,sign=mirror?-1:1;
  const mask=masks[({SW:'SE',W:'E',NW:'NE'})[d]||d];
  disk([x-sign,y+4],4,1.6,'K');
  disk([x-sign,y+4],3,1,'Z');
  const blink=(kind==='idle'&&i===6)||(sit&&i>=2&&i<=6);
  mask.forEach((row,v)=>[...row].forEach((c,u)=>{
   if(c==='.')return;
   if(mirror&&v<7)c=({T:'h',R:'m',f:'m',m:'f',h:'T'})[c]||c;
   if(c==='x'&&blink&&v===6)c='w';
   put(x+sign*(u-6),y-6+v,c);
   if(c==='x'&&blink&&v===7)put(x+sign*(u-7),y+1,'x');
  }));
  if(!rear){disk([x+sign,y+5],1,1,'q');put(x+sign,y+5,'y');put(x+sign,y+4,'Y')}
 }
 const [far,near]=sn<0?['R','L']:['L','R'];
 const tailInFront=sit?sn>.1||rear:rear;
 if(!tailInFront)tail();
 if(rear)face();
 leg(far+'R',true);leg(far+'F',true);body();
 leg(near+'R',false);
 if(sit&&!rear){
  for(const s of [-1,1]){
   if(s===1&&Math.abs(sn)>.9)continue;
   const start=proj([4*s,12,5]),end=proj([4*s,2,6]);
   stroke(start,end,1.65,'u');stroke(start,end,1,'w');
   disk(end,1.7,1,'w');
  }
 }else leg(near+'F',false);
 if(tailInFront)tail();
 if(!rear)face();
 const out=grid.map(r=>r.slice());
 grid.forEach((row,y)=>row.forEach((c,x)=>{
  if(c!=='.')for(const [dx,dy] of [[0,1],[1,0],[-1,0],[0,-1]])
   if(grid[y+dy][x+dx]==='.')out[y+dy][x+dx]='x';
 }));
 return out;
};
const pilot=read('idle','walk','run');
const seq=Array.from({length:8},(_,i)=>['SE','E'].map(d=>render(pilot.walk,d,i)));
function compare(pair){
 const hero=south(-1);
 const lineup=strip([hero,...pair.map(f=>{
  const pad=40-f.findLastIndex(row=>row.some(c=>c!=='.'));
  return [...Array(pad).fill(Array(48).fill('.')),...f,...Array(16-pad).fill(Array(48).fill('.'))];
 })]);
 return lineup.map((r,y)=>r.map(c=>c==='.'?(y>=41?'u':'g'):c));
}
png('ref1.png',seq[0][0]);
png('compare.png',scale(compare(seq[0]),5));
gif(seq.map(f=>scale(compare(f),5)),'walk_test.gif',12);
png('walk_test.png',scale([0,1].flatMap(j=>strip(seq.map(f=>f[j]))),3));
const fs=require('node:fs');
const dirs=['S','SE','E','NE','N','NW','W','SW'];
const actions=['idle','walk','run','sit','wag'];
const rates=[4,8,14,4,8];
const clips=[],textures=[],rows=[];
for(const [k,kind] of actions.entries()){
 for(const dir of dirs){
  const rig=pilot[kind]||pilot.idle;
  const y=rows.length*32;
  const frames=Array.from({length:8},(_,i)=>render(rig,dir,i,kind));
  rows.push(frames);
  const refs=frames.map((_,i)=>{
   const id=kind+'_'+dir+'_'+i;
   textures.push('[sub_resource type="AtlasTexture" id="'+id+'"]\natlas = ExtResource("1")\nregion = Rect2('+48*i+', '+y+', 48, 32)\nfilter_clip = true\n');
   return '{"duration": 1.0, "texture": SubResource("'+id+'")}';
  });
  clips.push('{"frames": ['+refs.join(', ')+'], "loop": true, "name": &"'+kind+'_'+dir.toLowerCase()+'", "speed": '+rates[k]+'.0}');
 }
}
png('calico.png',rows.flatMap(strip));
fs.writeFileSync('calico.tres',[
 '[gd_resource type="SpriteFrames" format=3]\n',
 '[ext_resource type="Texture2D" path="res://pixel_chars/meo_tam_the/calico.png" id="1"]\n',
 ...textures,'[resource]','animations = [\n'+clips.join(',\n')+'\n]\n'
].join('\n'));
const board=(tick,order)=>order.flatMap(d=>strip(actions.map((_,k)=>rows[8*k+d][Math.floor(tick*rates[k]/20)%8])));
const order=[0,1,2,3,4,5,6,7];
png('poses.png',scale(board(12,order),3));
gif(Array.from({length:80},(_,t)=>scale(board(t,[1,2,4]),3)),'preview.gif',5);
gif(Array.from({length:8},(_,i)=>scale(order.flatMap(d=>strip(actions.map((_,k)=>rows[8*k+d][i]))),2)),'directions.gif',12);
