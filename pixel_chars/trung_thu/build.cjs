const fs = require('node:fs');
const {south,png,gif,strip,scale}=require('../pho_nho/pilot.cjs');
process.chdir(__dirname);
const star=[
 '......K......',
 '.....KyK.....',
 '.....KYK.....',
 '....KTYTK....',
 'KKKKZTYTZKKKK',
 'KyYTTYYYTYYyK',
 '.KZTyYYYyTZK.',
 '..KZTyYyTZK..',
 '...KTyZyTK...',
 '..KTyZKZyTK..',
 '..KyKK.KKyK..',
 '..KK.....KK..'
];
function pose(action,dir,i){
 const walk=action==='parade', lamp=walk||action==='hold';
 const side=dir==='E', back=dir==='N';
 const bob=walk?[0,0,-1,-1,0,0,-1,-1][i]:[2,3,4].includes(i)?-1:0;
 const sign=dir==='S'?-1:1;
 const frame=south(i,walk?'walk':'idle',dir,lamp?[sign]:[-1,1]);
 const dot=(x,y,c)=>{if(x<0||x>=48||y<0||y>=48)throw Error('clipped');frame[y][x]=c};
 const stamp=(x,y,rows)=>rows.forEach((r,v)=>[...r].forEach((c,u)=>{if(c!=='.')dot(x+u,y+v,c)}));
 function line(x,y,a,b,c,size=0){
  const n=Math.max(1,Math.abs(a-x),Math.abs(b-y));
  for(let j=0;j<=n;j++)for(let v=-size;v<=size;v++)for(let u=-size;u<=size;u++)
   if(u*u+v*v<=size*size+1)dot(Math.round(x+(a-x)*j/n)+u,Math.round(y+(b-y)*j/n)+v,c);
 }
 function arm(s,x,y,elbowX,elbowY){
  const shoulder=side?23:24+7*s;
  for(const edge of [true,false]){
   line(shoulder,24+bob,elbowX,elbowY,edge?'x':'c',edge?2:1);
   line(elbowX,elbowY,x,y,edge?'x':'t',edge?2:1);
  }
  line(shoulder,24+bob,Math.round((shoulder+elbowX)/2),Math.round((24+bob+elbowY)/2),'w',1);
  stamp(x-2,y-2,['.xxx.','xsssx','xsstx','xtttx','.xxx.']);
 }
 if(lamp){
  // Raised hand from uni_toast_tea. The free arm follows the approved walk.
  const hx=side?33:sign<0?11:36,hy=24+bob+[0,-1,-1,0,1,1,0,0][i];
  const cx=sign<0?7:40;
  const cy=hy-10+(walk?[1,0,0,-1,0,1,1,0][i]:0);
  arm(sign,hx,hy,side?27:hx-2*sign,27+bob);
  line(hx-sign,hy+3,cx,cy,'q',1);
  line(hx-sign,hy+3,cx,cy,'y');
  stamp(hx-2,hy-1,['.xxx.','xsssx','xttsx','.xxx.']);
  const sway=[0,1,1,0,0,-1,-1,0][i];
  line(cx,cy+3,cx+sway,cy+8,'y');
  stamp(cx+sway-1,cy+8,['KyK','ZZZ','Z.Z']);
  stamp(cx-6,cy-5,star);
  if([1,2,5].includes(i))stamp(cx-1,cy,['.w.','www','.w.']);
 }
 if(!lamp){
  // Translate the four key poses of each studio_64 action to the player's proportions.
  const body=frame.map(r=>r.slice());
  const restoreBack=()=>{
   if(back)body.forEach((row,y)=>row.forEach((c,x)=>{if(c!=='.')dot(x,y,c)}));
  };
  if(action==='clap'){
   // uni_clap_cheer: open, meet, rebound, open again.
   const spread=[7,5,2,4,7,5,2,4][i];
   const y=24+bob+[1,0,-1,0,1,0,-1,0][i];
   if(side){
    arm(-1,34+Math.floor(spread/2),y-1,30,26+bob);
    arm(1,36-spread,y+1,27,28+bob);
   }else{
    for(const s of [-1,1])arm(s,24+s*spread,y,24+s*(spread>4?9:6),28+bob);
   }
   restoreBack();
   if(spread===2){
    if(side)stamp(33,y-6,['y..Y..y','.y...y.']);
    else for(const s of [-1,1])stamp(23+12*s,y-2,['.y.','yYy','.y.']);
   }
  }
  if(action==='mooncake'){
   // uni_snack: lift with both hands, bite, lower and chew.
   const y=[29,27,25,23,23,25,27,29][i]+bob;
   const x=side?34:24;
   if(!side)for(const s of [-1,1])arm(s,x+4*s,y+1,24+s*8,28+bob);
   else {
    arm(-1,x+2,y+1,30,28+bob);
    arm(1,x-2,y+1,26,29+bob);
   }
   const cake=['..qqqqq..','.qyTTTyq.','qTyYTYyTq','qyTYyYTyq','qTTyyyTTq','qrTRTRTrq','.qqqqqqq.'];
   if(i>=4){
    cake[0]='..qqq....';cake[1]='.qyTTq...';cake[2]='qTyYTq...';cake[3]='qyTYyYqq.';
   }
   stamp(x-4,y-3,cake);
   if(i===5)stamp(x+5,y-2,['y.','..','.T']);
   restoreBack();
  }
  if(action==='greet'){
   // uni_bow_greet: tilt the upper body while the shoes stay planted.
   const tilt=[0,1,2,4,4,2,1,0][i];
   for(const s of [-1,1]){
    if(side&&s<0)continue;
    arm(s,side?27+tilt:24+s*(8-tilt),31,side?24+tilt:24+8*s,27+bob);
   }
   const cut=21+bob;
   const top=frame.slice(0,cut).map(r=>r.slice());
   for(let y=0;y<cut;y++)frame[y].fill('.');
   top.forEach((row,y)=>row.forEach((c,x)=>{
    if(c!=='.')dot(x+(side?tilt:0),y+(back?-Math.min(tilt,1):tilt),c);
   }));
   if(back&&tilt>0)line(21,cut-1,26,cut-1,'h');
  }
 }
 return frame;
}
const night=img=>img.map(row=>row.map(v=>v==='.'?'V':v));
const loop=Array.from({length:8},(_,i)=>pose('hold','S',i));
png('hold_down.png',strip(loop));
png('hold.png',scale(night(strip([loop[0],loop[2],loop[5]])),5));
gif(loop.map(f=>scale(night(f),5)),'hold.gif',20);
// Rows match the game's player atlas. All sprites share the same centre.
const actions=['hold','parade','clap','mooncake','greet'];
const fps=[5,10,10,5,5], directions=['down','left','right','up'];
const atlas=[], resources=[], clips=[];
for(const [a,action] of actions.entries()){
 for(const [d,dir] of ['S','W','E','N'].entries()){
  const row=atlas.length, name=action+'_'+directions[d];
  const frames=Array.from({length:8},(_,i)=>dir==='W'?pose(action,'E',i).map(r=>r.reverse()):pose(action,dir,i));
  atlas.push(frames);
  const refs=frames.map((_,i)=>{
   const id='r'+row+'f'+i;
   resources.push('[sub_resource type="AtlasTexture" id="'+id+'"]\natlas = ExtResource("1")\nregion = Rect2('+48*i+', '+48*row+', 48, 48)\nfilter_clip = true\n');
   return '{"duration": 1.0, "texture": SubResource("'+id+'")}';
  });
  clips.push('{"frames": ['+refs.join(', ')+'], "loop": '+(a<3)+', "name": &"'+name+'", "speed": '+fps[a]+'.0}');
 }
}
png('festival.png',atlas.flatMap(strip));
fs.writeFileSync('festival.tres',[
 '[gd_resource type="SpriteFrames" format=3]\n',
 '[ext_resource type="Texture2D" path="res://pixel_chars/trung_thu/festival.png" id="1"]\n',
 ...resources,'[resource]','animations = [\n'+clips.join(',\n')+'\n]\n'
].join('\n'));
const view=(tick,dirs)=>night(dirs.flatMap(d=>strip(actions.map((_,a)=>atlas[4*a+d][Math.floor(tick*fps[a]/10)%8]))));
gif(Array.from({length:16},(_,i)=>scale(view(i,[0,2,3,1]),3)),'preview.gif',10);
png('poses.png',scale(view(6,[0,2,3,1]),3));
