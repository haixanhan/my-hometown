const fs = require('node:fs'), z = require('node:zlib');
const palette = {
 '.':'000000', x:'29353B', h:'38303A', m:'513D40', l:'79544A', a:'A87255',
 s:'FFCB91', t:'E99B70', b:'D97961', w:'FFFCED', c:'EBDBC0', d:'B4BDC0',
 r:'A7544C', R:'DF8057', q:'773F40', y:'FFCD65', j:'42688A', J:'6994A6',
 n:'304A68', f:'F8AE77', g:'F6E8CD', u:'D9C8A9',
 V:'26243F', Z:'F64C38', Y:'FFF58B', T:'FF932E', K:'952C36', P:'6D4461'
};
const keys=Object.keys(palette);
const rgb=Object.values(palette).map(hex=>Buffer.from(hex,'hex'));
function addColors(colors){
 for(const [key,hex] of Object.entries(colors)){
  if(keys.includes(key)||keys.length>=64)throw Error('Invalid palette entry '+key);
  keys.push(key);
  rgb.push(Buffer.from(hex,'hex'));
 }
}
const head=[
'........xx..........',
'.....xxxmmxxxx......',
'...xxmmmlmmmmmxx....',
'..xhmllmmmmmmlmmx...',
'.xhmlammmmhmmlmlmx..',
'.xmmmhhmmmhmmhmmmx..',
'xhmhhmmmhmmhhmmhmhx.',
'xhhmmmhhmmhthmhmmhx.',
'xhmmhhmmhhtsthhhmhx.',
'.xhhthhhtsssssthhx..',
'.xhhtstssssssssthx..',
'.xthssxsssssxsshtx..',
'.xttssxsssssxssttx..',
'..xstbbsssssbbstx...',
'...xtssssssssstx....',
'....xxtssssstxx.....',
'......xxxtxxx.......'
];
function south(phase,cycle='walk',dir='S',hideArms=[]) {
 const data = Array.from({length:48},()=>Array(48).fill('.'));
 const stamp=(x,y,rows,flip=false)=>rows.forEach((row,i)=>[...row].forEach((col,k)=>{
   if(col!=='.')data[y+i][x+(flip?row.length-1-k:k)]=col;
 }));
 const neutral=phase<0||cycle==='idle';
 const run=cycle==='run';
 const blink=neutral&&phase===6;
 const lift=neutral&&[2,3,4].includes(phase)?-1:0;
 const step=neutral?0:[1,.7,0,-.7,-1,-.7,0,.7][phase];
 const bob=neutral?lift:run?[0,1,0,-2,0,1,0,-2][phase]:[0,0,-1,-1,0,0,-1,-1][phase];
 if(dir==='E'){
   const lean=run?2:0;
   // Draw the far arm first, then the two legs, torso, bag and near arm.
   const swing=Math.round(step*(run?6:4));
   const arm=(near)=>{
     if(hideArms.includes(near?1:-1))return;
     const dx=near?-swing:swing;
     const x=(near?23:27)+lean;
     const y=25+bob;
     const dy=run?2:5-Math.round(Math.abs(dx)/3);
     for(const outline of [true,false])for(let i=0;i<=6;i++){
       stamp(x-2+Math.round(dx*i/6),y+Math.round(dy*i/6),
        outline?['.xxx.','xxxxx','xxxxx','.xxx.']:
        i<3?['.....','.wwc.','.ccd.']:['.....','.tst.','.tss.']);
     }
   };
   arm(false);
   for(const near of [false,true]){
     const k=(phase+(near?0:4))%8;
     const dx=neutral?(near?-2:2):(run?[8,4,0,-7,-8,-6,-1,6]:[5,3,0,-3,-5,-3,0,3])[k];
     const up=neutral?0:(run?[0,0,0,3,5,6,5,2]:[0,0,0,0,1,3,3,2])[k];
     const hip=23+(near?-1:1), foot=23+dx;
     for(const outline of [true,false])for(let i=0;i<=7;i++){
       const knee=Math.round(Math.sin(i*Math.PI/7)*(up>1?3:1));
       const x=Math.round(hip+(foot-hip)*i/7)+knee;
       const y=Math.round(30+bob+(6-up-bob)*i/7);
       stamp(x-3,y,outline?['xxxxxx','xxxxxx','xxxxxx','xxxxxx']:
         ['......',near?'.Jjjn.':'.jnnn.',near?'.jjjn.':'.nnnn.']);
     }
     stamp(foot-3,36-up,['xxxxxx..','xhhhmxx.','xwwcccxx','xddddddx','xxxxxxxx']);
   }
   stamp(18+lean,20+bob,['..xxxxxxxx..','.xwcttttcxx.','xwwwwccwwwx.','xcwwwwwwwwwx',
     'xcwwwwwwwwwx','xdccwwwwwwwx','xdccwwwwwwwx','xdccwwwwwwcx','xdccwwwwwccx','xdccccccccdx','xxxxxxxxxxxx']);
   stamp(13+lean,20+bob,['..xxxxx.','.xRRRrrx','xRrrrrqx','xRrrrrqx','xRrrrrqx','xqqqqrqx',
    'xRRRyrqx','xRrrxrqx','xRrrxrqx','xrrrqqqx','.xxxxxx.']);
   stamp(22+lean,21+bob,['xrrx.','.xRrx','.xRrx','.xrrx','.xqyx','.xqrx','xrrx.']);
   arm(true);
   stamp(15+lean,6+bob,[...head.slice(0,6),
    'xhmhmhmmmmhmmhhmhx.','xhhmmmhmhhmmhthhhx.','xhmmhmmhmmhhtssthx.',
    'xhhhmmhmhhhtsssstx.','.xhhhmhhthtsssstx..','.xhhhtsthtssssxsx..',
    '..xhhxtthtssssxsx..','...xhhxhtsssbbsx...','....xhhxtssssstx...',
    '.....xxxxtttttx....','.........xxxxx.....'].map((row,i)=>blink&&i===11?row.replace('ssxs','ssss'):row));
   return data;
 }
 for(const side of [-1,1]){
   const px=side===-1?18:24;
   const sole=40+(neutral?0:(run?[0,-3,-5,-4,0,0,0,-2]:[0,-1,-3,-2,0,0,0,0])[(phase+(side===1?4:0))%8]);
   stamp(px,30+bob,['xxxxxx','xJJjjx','xJjjnx','xjjjnx','xjjnnx','xnnnnx','xxxxxx'].slice(0,sole-35-bob),side===1);
   stamp(px,sole-5,['xJJjjx','xnnnnx','xhhmhx',dir==='N'?'xrrrqx':'xwcccx','xddddx','xxxxxx'],side===1);
 }
 stamp(15,21+bob,[
 '...xxxxxxxxxxxx...',
 '..xRrrxxxxxxrrRx..',
 '.xRrqwcttttcwqrRx.',
 'xrrqwwwccccwwwqrrx',
 'xrqRwwwwwwwwwwRqrx',
 'xqqrwwwwwwwwwwrqqx',
 'xrqrwwwwwwwwwcrqrx',
 'xqqqwcwwwwwwccqqqx',
 '.xxxdccwwwwccdxxx.',
 '...xccccccccccx...',
 '....xxxxxxxxxx....'
 ]);
 for(const side of [-1,1]){
   const swing=side*step*(dir==='N'?-1:1);
   const x=(side===-1?14:29)-side*Math.round(Math.max(0,swing)*3);
   const y=23+bob+Math.round(swing)-(run&&swing>0?3:0);
   stamp(side===-1?18:27,22+bob,['xrx','xRx','xrx','xrx','xyx','xqx','.x.'],side===1);
   if(hideArms.includes(side))continue;
   stamp(side===-1?14:29,23+bob,['..xx.','.xwcx','xwwwx','xwccx','xdddx'],side===1);
   if(swing>0) stamp(side===-1?15:28,y+4,['xtttx','xtssx','.xxx.'],side===1);
   stamp(x,y+5,['.xxxx','.xttx','.xssx','.xstx','..xx.'],side===1);
 }
 if(dir==='N'){
   stamp(17,20+bob,['..xxxxxxxxxx..','.xRRRRRRRRrrx.','xRrrrrrrrrrrqx','xRrrrrrrrrrrqx',
    'xRrqxxxxxxqrqx','xRqxRRRRRRxqqx','xRqrrrryrrrqqx','xRqrrrrrrrrqqx','xrqrrrrrrrrqqx',
    'xqqqqqqqqqqqqx','.xxxxxxxxxxxx.']);
   stamp(14,6+bob,[...head.slice(0,7),'xhhmmmhmhmhmhmmhmhx.','xhmhmhmmmmmmhmhmmhx.',
    'xhhmmhmmmmhmhmmhmhx.','.xhmhhmhmhmmhmmhhx..','.xthmhmmhmhhmhhhtx..',
    '.xtthhmhhhhhhmhhtx..','..xxhhhhmhhhhhhxx...','....xhhhhhhhhhx.....',
    '.....xxhxhxhxx......','.......xxxxx........']);
 } else stamp(14,6+bob,head.map((row,i)=>blink&&i===11?row.replaceAll('xsssssx','sssssss'):row));
 return data;
}
const crop=frame=>frame.slice(4,44).map(row=>row.slice(4,44));
const strip=frames=>frames[0].map((_,i)=>frames.flatMap(f=>f[i]));
const scale=(img,n)=>img.flatMap(row=>Array(n).fill(row.flatMap(c=>Array(n).fill(c))));
const int=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b};
function chunk(id,buf){
 const body=Buffer.concat([Buffer.from(id),buf]);
 return Buffer.concat([int(buf.length),body,int(z.crc32(body))]);
}
function png(name,img){
 const bytes=img.flatMap(row=>[0,...row.flatMap(c=>[...rgb[keys.indexOf(c)],c==='.'?0:255])]);
 fs.writeFileSync(name,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
 chunk('IHDR',Buffer.concat([int(img[0].length),int(img.length),Buffer.from([8,6,0,0,0])])),
 chunk('IDAT',z.deflateSync(Buffer.from(bytes))),chunk('IEND',Buffer.alloc(0))]));
}
function gif(frames,name='walk_S.gif',delay=10){
 const h=frames[0].length,w=frames[0][0].length, dims=[w&255,w>>8,h&255,h>>8];
 const depth=keys.length>32?6:5, clear=1<<depth;
 const bytes=[...Buffer.from('GIF89a'),...dims,239+depth,0,0,...Buffer.concat(rgb,clear*3),
 33,255,11,...Buffer.from('NETSCAPE2.0'),3,1,0,0,0];
 for(const frame of frames){
   bytes.push(33,249,4,4,delay,0,0,0,44,0,0,0,0,...dims,0,depth);
   const block=[];let bits=0,acc=0;
   function emit(v){acc|=v<<bits;bits+=depth+1;if(bits>=8){block.push(acc&255);bits-=8;acc>>=8;}}
   frame.flat().forEach((v,i)=>{if(i%(clear-4)===0)emit(clear);emit(keys.indexOf(v==='.'?'g':v))});
   emit(clear+1);if(bits)block.push(acc);
   for(let i=0;i<block.length;i+=255){const part=block.slice(i,i+255);bytes.push(part.length,...part)}
   bytes.push(0);
 }
 fs.writeFileSync(name,Buffer.from([...bytes,59]));
}
module.exports={south,png,gif,strip,scale,addColors};
if(require.main===module){
process.chdir(__dirname);
const ref=south(-1), frames=Array.from({length:8},(_,i)=>south(i));
png('ref1.png',ref);
png('walk_S_48.png',strip(frames));
png('walk_S_40.png',strip(frames.map(crop)));
png('preview.png',scale(strip([ref,frames[0],frames[2]]),5));
gif(frames.map(f=>scale(f,6)));
const dirs=['S','E','N','W'], actions=['idle','walk','run'];
const fps=[4,10,14], atlas=[], clips=[], resources=[];
const sheet = actions.map((cycle,c)=>{
 const rows=dirs.map(dir=>Array.from({length:8},(_,i)=>{
   if(dir==='W')return south(i,cycle,'E').map(row=>row.reverse());
   return south(i,cycle,dir);
 }));
 fs.mkdirSync('strips/'+cycle,{recursive:true});
 rows.slice(0,3).forEach((r,i)=>png('strips/'+cycle+'/pho_'+dirs[i]+'_2x4.png',strip(r)));
 png(cycle+'_48.png',rows.flatMap(strip));
 png(cycle+'_40.png',rows.flatMap(r=>strip(r.map(crop))));
 gif(Array.from({length:8},(_,i)=>scale(strip(rows.map(r=>r[i])),3)),cycle+'.gif',Math.round(100/fps[c]));
 for(const [i,d] of [0,3,1,2].entries()){
   const row=atlas.length;
   atlas.push(strip(rows[d].map(crop)));
   const anim=cycle+'_'+['down','left','right','up'][i];
   const sequence=rows[d].map((_,k)=>{
     const id='cell_'+row+'_'+k;
     resources.push('[sub_resource type="AtlasTexture" id="'+id+'"]\natlas = ExtResource("1")\nregion = Rect2('+k*40+', '+row*40+', 40, 40)\nfilter_clip = true\n');
     return '{"duration": 1.0, "texture": SubResource("'+id+'")}';
   });
   clips.push('{"frames": ['+sequence.join(', ')+'], "loop": true, "name": &"'+anim+'", "speed": '+fps[c]+'.0}');
 }
 return rows;
});
png('player_40.png',atlas.flat());
png('directions.png',scale(strip(sheet[0].map(row=>row[0])),5));
png('poses.png',scale(sheet.flatMap(rows=>strip(rows.map(row=>row[1]))),4));
// A common 20 Hz preview clock keeps the three loops at independent speeds.
gif(Array.from({length:80},(_,tick)=>scale(sheet.flatMap((rows,c)=>
 strip(rows.map(row=>row[Math.floor(tick*fps[c]/20)%8]))),3)),'preview.gif',5);
fs.writeFileSync('player_frames.tres',[
 '[gd_resource type="SpriteFrames" format=3]\n',
 '[ext_resource type="Texture2D" path="res://pixel_chars/pho_nho/player_40.png" id="1"]\n',
 ...resources,'[resource]','animations = [\n'+clips.join(',\n')+'\n]\n'
].join('\n'));
}
