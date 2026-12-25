const fs=require('node:fs');
const {south,scale,png,gif,strip,addColors}=require('../pho_nho/pilot.cjs');
process.chdir(__dirname);
addColors({A:'9EAE45',B:'386452',C:'D4B471',D:'4390A3',E:'273E5B',F:'729C9A',
 G:'E3877D',H:'993D53',I:'D8B789',L:'D2DB63',M:'74C4C5',N:'FFB19A',
 O:'FFD791',Q:'CE7949',S:'FFB578',U:'EA9752',W:'94C844',X:'418451'});
const ids=['co_mai','chu_bay','co_hanh'];
const down=[
 '..xxxxxxxxxx..','.xmmlllllmmmx.','xhhmmmmmhhhhhx','xhmhhhmhhhtthx','xhhtthtttttthx',
 'xhtssssssssshx','xhtssssssssshx','xtssxssssxsstx','xtssxssssxsstx','.xtbbssssbbtx.',
 '..xtsssssstx..','...xxttttxx...','.....xxxx.....'
];
function vendor(v,act='idle',i=0,dir='down'){
 const mai=v===0,bay=v===1,hanh=v===2;
 const [cloth,trim,light,skin]=['ABLS','DEMU','GHNs'][v];
 const grid=Array.from({length:40},()=>Array(40).fill('.'));
 const put=(x,y,c)=>{
  if(!Number.isInteger(x)||!Number.isInteger(y)||x<0||x>=40||y<0||y>=40)throw Error([v,act,i,x,y]);
  grid[y][x]=c;
 };
 function stamp(x,y,art){art.forEach((row,b)=>[...row].forEach((c,a)=>{if(c!=='.')put(x+a,y+b,c)}))}
 function box(x,y,w,h,c){for(let a=x;a<x+w;a++)for(let b=y;b<y+h;b++)put(a,b,c)}
 function line(x,y,a,b,c,r=0){
  const n=Math.max(Math.abs(a-x),Math.abs(b-y),1);
  for(let k=0;k<=n;k++)for(let u=-r;u<=r;u++)for(let t=-r;t<=r;t++)
   if(u*u+t*t<=r*r+1)put(x+Math.round((a-x)*k/n)+u,y+Math.round((b-y)*k/n)+t,c);
 }
 const work=act==='work'||act==='work_alt',wave=act==='wave';
 const side=dir==='left'||dir==='right',back=dir==='up',walk=act==='walk';
 const rest=act==='rest',talk=act==='talk',alt=act==='work_alt';
 const lean=work?[0,1,2,1,0,0,1,0][i]:walk?[0,1,0,0,1,0][i]:talk?[0,1,0,0][i]:0;
 const width=(bay?7:6)-(side?2:0);
 const center=hanh?21:20;
 const stride=walk?[1,.5,-.5,-1,-.5,.5][i]:0;
 for(const leg of [-1,1]){
  const base=20+leg*(side?1:bay?4:3);
  const x=base-3+(side?Math.round(stride*leg*5):0);
  const lift=walk?[0,0,1,2,3,1][(i+(leg===1?3:0))%6]:0;
  for(let row=26;row<=32-lift;row++){
   const xx=Math.round(base-3+(x-base+3)*(row-26)/(6-lift));
   box(xx,row,6,1,'x');box(xx+1,row,4,1,bay?'E':'n');put(xx+1,row,'j');
  }
  stamp(x,32-lift,bay?['xEEnEx','xEEEnx','xnnnnx','xhhhhx','xxxxxx']:['xnnnnx','xhhhhx','xssstx','xrrrrx','xxxxxx']);
 }
 const y=17+lean;
 box(center-width,y,2*width,12,'x');
 box(center-width+1,y+1,width*2-2,10,cloth);
 box(center-width+1,y+1,2,9,light);
 box(center+width-3,y+2,2,9,trim);
 if(back){
  if(!mai){line(15,y+2,24,y+8,trim);line(24,y+2,15,y+8,trim);box(15,y+8,10,1,trim)}
 }else if(side){
  if(!mai)box(center+1,y+2,3,10,trim);
 }else if(mai){
  box(20,y+2,1,9,'B');for(let k=3;k<10;k+=3)put(19,y+k,'y');
  box(15,y+9,3,1,'B');
 }else{
  for(const s of [-1,1])box(center+s*3,y,2,6,trim);
  box(center-4,y+4,9,8,trim);
  box(center-3,y+6,7,1,hanh?'I':'F');
  box(center-2,y+8,4,2,hanh?'r':'j');
  if(hanh){put(16,y+3,'w');put(17,y+2,'y');put(25,y+3,'w')}
 }
 const h=center+(mai?-1:0)+(side?1:0),top=6+lean;
 function head(){
  if(hanh&&!back)stamp(h-11,top-4,['..xxxxx...','.xmmllmxx.','xhmmlmmhhx','xhmhmhhhhh','xhmhhxxrx.','xhhhx..x..','xhhhx.....','.xhhx.....','.xhhx.....','..xhx.....','...xx.....']);
  const profile=['..xxxxxxxxx..','.xmmllmmmhxx.','xhhmmmmhhhhtx','xhmmhhhhhhttx','xhhhhhhtttssx',
   'xhhhhhhtssssx','xhhhtthtssssx','xhhhtshtssxsx','xhhhtthtssxsx','.xhhhhstbbstx','..xhhhtssstx.','...xxxxxtxx..','......xxx....'];
  const behind=down.map(row=>row.replaceAll(/[tsb]/g,'h')).map((r,k)=>k===7||k===8?'xhhhhhhhhhhhhx':r);
  stamp(h-7,top,(back?behind:side?profile:down).map((row,k)=>{
   if(act==='idle'&&i===1&&k===7&&!back)row=side?row.replace('ssxs','ssss'):row.replace('xssssx','ssssss');
   return row.replaceAll('s',skin).replaceAll('t',bay?'Q':'t');
  }));
  if(mai&&!rest){
   for(let j=0;j<7;j++){
    const r=j*2+1;
    box(h-r,top-5+j,r*2+1,1,'x');
    if(j>0)box(h-r+2,top-5+j,r*2-3,1,j===6?'C':'O');
    if(j>1)for(const side of [-1,1])put(h+j*side,top-5+j,'C');
   }
   box(h-12,top+2,25,1,'x');
   box(h-10,top+3,21,1,'l');
   if(side)line(h-2,top+4,h+1,top+11,'r');
   else if(!back)for(const s of [-1,1])line(h+s*8,top+4,h+s*4,top+11,'r');
  }
  if(bay)stamp(h-9,top-4,['.....xxxxxxxx.....','...xxMMMDDDDDxx...','..xMDDDDDDDDDDnx..','.xMDDDDwwDDDDDnEx.','.xDDDDDyyDDDDDnEx.','.xEEEEEEEEEEEEEEx.','xMMMMMMMMDDDDDDDDx','xxxxxxxxxxxxxxxxxx']);
  if(hanh){
   stamp(h-8,top-3,['....xxxxxxxx....','..xxmlllllmmxx..','.xhmmlmmmmmhmhx.','xhmmlmmhhmmhmhhx','xhmhmhhhthhmhhhx','xhmhhhhttthhhhhh','xhhhtttsssttthhx','xhhx........xhhx']);
   if(!back)put(h-7,top+9,'y');
   if(!side&&!back)put(h+6,top+9,'y');
  }
  if(back)stamp(h-7,top+3,['xhmhmmhmmhmhhx','xhhmhhmmhhmhhx','xhhhhhmmhhmhhx','xhmhhhhhhhmhhx','xhhhhhhhhhhhhx','.xhhhhhhhhhhx.','..xhhhhhhhhx..']);
  if(side&&bay)stamp(h+4,top+2,['xxxxxx','DDDDDx','xxxxxx']);
  if(hanh&&back)stamp(h-3,top+3,['xrrrrrx','xhhmhhx','xhmmlhx','xhmhhhx','.xhmhhx','.xhmhhx','..xhmhx','..xhhhx','...xxx.']);
 }
 head();
 function arm(s,x2,y2,elbowX,elbowY){
  const sx=side?center:center+s*width;
  for(const outline of [true,false]){
   const r=outline?2:1;
   line(sx,y+3,elbowX,elbowY,outline?'x':cloth,r);
   line(elbowX,elbowY,x2,y2,outline?'x':bay?skin:cloth,r);
  }
  line(sx-1,y+3,elbowX-1,elbowY,light);
  stamp(x2-2,y2-1,['.xxx.','xsssx','xtttx','.xxx.'].map(r=>r.replaceAll('s',skin)));
 }
 const reach=work?(!mai&&!alt?[0,2,3,0,0,3,2,0]:[0,1,2,3,3,2,1,0])[i]:0;
 const offset=work&&!mai&&!alt?[0,2,5,8,8,5,2,0][i]:0;
 for(const s of [-1,1]){
  if(side&&s===1)continue;
  const sign=side?1:-1;
  if(wave&&s===-1){
   arm(s,center+sign*(12+[0,2,0,-2][i]),y+[3,0,-1,1][i]+(mai?2:0),center+sign*11,y+6);
  }else if(rest&&s===-1){
   const dx=mai?11:9;
   arm(s,center+sign*dx,mai?23+[0,2,0,-2][i]:12+[3,0,1,3][i],center+sign*11,21);
  }else if(talk&&s===-1){
   arm(s,center+sign*(9+[0,2,3,1][i]),21+[3,0,-1,1][i],center+sign*8,25);
  }else if(work){
   arm(s,20+offset+s*(alt?5-Math.round(reach/2):5),28-reach,center+s*(width+1)+Math.round(offset/2),y+8);
  }else if(side){
   arm(s,center-Math.round(stride*6),y+10-Math.abs(stride)*2,center-Math.round(stride*3),y+7);
  }else{
   arm(s,center+s*(width+(mai?2:0)),y+10+2*s*stride,center+s*(width+1),y+7);
  }
 }
 if(mai&&rest){
  const cx=side?31:9;
  stamp(cx-6,20+[0,2,0,-2][i],['.....xxx.....','...xxOOOxx...','.xxOOOCOOOxx.','xOOOOOCOOOOOx','xCCCCCCCCCCCx','.xxxxxxxxxxx.']);
 }
 if(hanh&&rest)stamp(side?26:10,12+[3,0,1,3][i],['xwwwx','xwccx','xwccx','.xcx.']);
 if(work){
  const goods=mai?['.x..xx..x..','xWxxWLxxWx.','xXWWXLWWXx.','.xXXWXXXx..','..xBBWBx...','...xyyx....','...xBBx....','....xx.....']:
   bay?['..xxxx.....','xxJdwwxxx.x','xMwwwwJJxxM','xMxJMMMJMMM','xxJJnnnxx.x','..xxxxx....']:
   ['...xxxxx...','..xwwwwwx..','.xwccrccwx.','xwcccrcccwx','xrrrrrrrrrx','xccccrccccx','.xxxxxxxxx.'];
  if(!mai&&!alt)stamp(14+offset,28-reach,['xxxxxxxxxxxxx','.xdddddddddx.','..xxxxxxxxx..']);
  if(alt&&hanh&&i<4)stamp(14,23,['.xxxxxxxxxx.','xwwwrrrwwwwx','xwwrrrrrwwwx','xccccccccccx','.xxxxxxxxxx.']);
  else stamp(15+offset,28-reach-goods.length,goods);
  if(alt&&mai)box(18,26-reach,5,1,i>=3?'y':'B');
  if(alt&&bay)stamp(24,22+Math.abs(4-i),['.www','wwcc','wcc.']);
 }
 return dir==='left'?grid.map(row=>row.reverse()):grid;
}
const hero=south(-1).slice(4,44).map(r=>r.slice(4,44));
const sheet=(act,i)=>strip([hero,...ids.map((_,v)=>vendor(v,act,i))]);
const bg=frame=>frame.map((r,y)=>r.map(c=>c==='.'?(y>=37?'u':'g'):c));
png('lineup.png',scale(bg(sheet('idle',0)),6));
png('pilot.png',scale(['idle','work','wave'].flatMap((a,i)=>bg(sheet(a,[0,3,2][i]))),5));
gif(Array.from({length:16},(_,i)=>scale(bg(sheet(i<8?'work':i<12?'wave':'idle',i<8?i:i<12?i-8:0)),5)),'pilot.gif',17);
const dirs=['down','left','right','up'];
function exportVendor(v){
 const key=ids[v],atlas=[],resources=[],clips=[];
 fs.mkdirSync(key,{recursive:true});
 function clip(act,dir,row,col,durations,fps,loop){
  const name=act.startsWith('work')?act:act+'_'+dir;
  const refs=durations.map((duration,i)=>{
   const id='cell_'+row+'_'+(col+i);
   (atlas[row]??=[])[col+i]=vendor(v,act,i,dir);
   resources.push('[sub_resource type="AtlasTexture" id="'+id+'"]\natlas = ExtResource("1")\nregion = Rect2('+(col+i)*40+', '+row*40+', 40, 40)\nfilter_clip = true\n');
   return '{"duration": '+duration+', "texture": SubResource("'+id+'")}';
  });
  clips.push('{"frames": ['+refs.join(', ')+'], "loop": '+loop+', "name": &"'+name+'", "speed": '+fps+'}');
 }
 dirs.forEach((d,r)=>{
  clip('idle',d,r,0,[2.5,.16],1,true);
  clip('walk',d,r,2,Array(6).fill(1),7.5,true);
  clip('wave',d,6+r,0,[1,1,1,1],6,false);
  clip('talk',d,6+r,4,[1,1,1,1],4,true);
  clip('rest',d,10+Math.floor(r/2),4*(r%2),[1,1,1,1],2,true);
 });
 for(const [i,a] of ['work','work_alt'].entries())clip(a,'down',4+i,0,[1.7,1,1,1,1,1,1,1.6],5.5,false);
 png(key+'/atlas.png',atlas.flatMap(strip));
 fs.writeFileSync(key+'/frames.tres',[
  '[gd_resource type="SpriteFrames" format=3]\n',
  '[ext_resource type="Texture2D" path="res://pixel_chars/cho/'+key+'/atlas.png" id="1"]\n',
  ...resources,'[resource]','animations = [\n'+clips.join(',\n')+'\n]\n'
 ].join('\n'));
}
ids.forEach((_,v)=>exportVendor(v));
// The two dial positions correspond to an empty and a loaded pan.
png('scale.png',strip([0,1].map(i=>[
 'xxxxxxxxxxxxx','.xdddddddddx.','..xxxxxxxxx..','....xBBBx....',
 '...xBwwwBx...','...xwwwwwx...',i?'...xwwxrwx...':'...xwrxwwx...',
 '...xBwwwBx...','..xBBBBBBBx..','.xXXXXXXXXXx.','.xxxxxxxxxxx.'
].map(row=>[...row]))));
const board=(act,i,dir)=>strip(ids.map((_,v)=>vendor(v,act,i,dir)));
png('directions.png',scale(dirs.flatMap(d=>bg(board('idle',0,d))),4));
const poses=[['walk',6],['wave',4],['talk',4],['rest',4]];
png('check.png',scale(poses.flatMap(([a])=>strip(dirs.map(d=>board(a,1,d)))),3));
gif(poses.flatMap(([a,n])=>Array.from({length:n},(_,i)=>scale(bg(dirs.flatMap(d=>board(a,i,d))),3))),'directions.gif',19);
gif(['work','work_alt','wave','talk','rest'].flatMap(a=>Array.from({length:a.startsWith('work')?8:4},(_,i)=>scale(bg(board(a,i,'down')),5))),'market.gif',22);
