const sharp=require('sharp');
const fs=require('fs');
const path=require('path');
const OUT=__dirname;
const root=path.resolve(OUT,'../..');
const C={ink:'291A18',wood0:'573625',wood1:'89563A',wood2:'BB804B',wood3:'E5BA7D',stone0:'272835',stone1:'4D5363',stone2:'81889B',stone3:'BEC5D1',gold0:'563819',gold1:'9C642B',gold2:'FFD36B',gold3:'FFE39A',blue0:'10183F',blue1:'1B2E86',blue2:'2A4FC4',blue3:'5A85EE',wax:'FFF4D1',fire:'FFA93A'};
const palette=Object.fromEntries(Object.entries(C).map(([k,v])=>[k,[0,2,4].map(i=>parseInt(v.slice(i,i+2),16))]));
class Grid{
 constructor(w,h){this.w=w;this.h=h;this.data=Buffer.alloc(w*h*4);}
 p(x,y,c){if(x<0||x>=this.w||y<0||y>=this.h)throw Error(`Outside ${x},${y}`);this.data.set([...palette[c],255],(y*this.w+x)*4);}
 r(x,y,w,h,c){for(let b=y;b<y+h;b++)for(let a=x;a<x+w;a++)this.p(a,b,c);}
 line(x,y,x2,y2,c){const dx=Math.abs(x2-x),sx=x<x2?1:-1,dy=-Math.abs(y2-y),sy=y<y2?1:-1;let err=dx+dy;while(true){this.p(x,y,c);if(x===x2&&y===y2)break;const e=err*2;if(e>=dy){err+=dy;x+=sx;}if(e<=dx){err+=dx;y+=sy;}}}
 beam(x,y,w){this.r(x,y,w,4,'ink');this.r(x+1,y,w-2,1,'wood2');this.r(x+1,y+1,w-2,1,'wood1');this.r(x+1,y+2,w-2,1,'wood0');}
 post(x,y,h){this.r(x,y,4,h,'ink');this.r(x+1,y,1,h-1,'wood2');this.r(x+2,y,1,h-1,'wood1');this.r(x,y+6,4,2,'wood0');this.p(x+1,y+6,'wood3');}
 stone(x,y,w,h){this.r(x,y,w,h,'stone0');this.r(x+1,y,w-2,1,'stone3');this.r(x+1,y+1,w-2,h-2,'stone2');this.r(x+1,y+h-2,w-2,1,'stone1');}
 floor(x,y,w){this.r(x+2,y,w-4,1,'stone1');this.r(x+1,y+1,w-2,2,'stone2');this.r(x,y+3,w,3,'stone0');this.r(x+1,y+3,w-2,1,'stone3');this.r(x+1,y+4,w-2,1,'stone1');for(let i=x+7;i<x+w-2;i+=8)this.p(i,y+4,'stone0');}
 bell(cx,y){this.r(cx-1,y,2,2,'ink');this.r(cx-2,y+2,4,1,'gold0');this.r(cx-3,y+3,6,4,'gold0');this.r(cx-2,y+3,4,4,'gold1');this.r(cx-2,y+3,2,4,'gold2');this.p(cx-2,y+3,'gold3');this.r(cx-4,y+7,8,2,'gold0');this.r(cx-3,y+7,6,1,'gold2');this.p(cx-3,y+7,'gold3');this.r(cx-1,y+9,2,1,'gold1');}
 roof(x,y,w,blue){const edge=blue?'blue0':'ink',shade=blue?'blue1':'wood0',base=blue?'blue2':'wood1',light=blue?'blue3':'wood2';for(let j=0;j<5;j++){const inset=5-j;this.r(x+inset,y+j,w-2*inset,1,edge);if(j>0)this.r(x+inset+1,y+j,w-2*inset-2,1,j<3?light:base);}this.r(x,y+5,w,2,edge);this.r(x+1,y+5,w-2,1,shade);for(let k=x+8;k<x+w-5;k+=7)this.line(k,y+2,k-2,y+4,shade);this.r(x+6,y,w-12,1,light);}
 pillar(x,y,h){this.r(x,y,6,h,'stone0');this.r(x+1,y,2,h-1,'stone2');this.r(x+3,y,2,h-1,'stone1');for(let j=y+6;j<y+h-3;j+=7){this.r(x+1,j,4,1,'stone0');this.p(x+1,j+1,'stone3');}this.stone(x-1,y-1,8,3);this.stone(x-1,y+h-2,8,4);}
 pennant(x,y){this.r(x,y,5,2,'gold0');this.r(x,y,5,1,'gold2');this.r(x,y+2,5,11,'blue0');this.r(x+1,y+2,3,10,'blue1');this.r(x+1,y+2,1,9,'blue2');this.r(x+2,y+5,1,4,'gold2');this.r(x+1,y+6,3,1,'gold2');this.p(x+1,y+13,'blue0');this.p(x+2,y+14,'blue0');this.p(x+3,y+13,'blue0');}
 candle(x,y){this.r(x-1,y+6,5,2,'gold0');this.r(x,y+6,3,1,'gold1');this.r(x,y+1,3,5,'gold1');this.r(x,y+1,2,4,'wax');this.p(x+1,y-1,'fire');this.p(x+1,y,'gold2');}
}
async function main(){
const monk=await sharp(path.join(root,'tilesets/mapas/chapel-pixel-art-top-down-asset-pack/PNG/Animation/Mon1k_Idle_without_shadow.png')).extract({left:0,top:0,width:32,height:32}).ensureAlpha().raw().toBuffer();
const levels=[];
// Level 1: small wooden bell shelter; total canvas 32x48.
let g=new Grid(32,48);g.floor(2,41,28);g.post(4,8,33);g.post(24,8,33);g.line(7,12,11,8,'wood0');g.line(23,12,19,8,'wood0');g.beam(3,6,26);g.roof(2,1,28,false);g.bell(16,8);g.stone(3,39,6,4);g.stone(23,39,6,4);g.line(20,17,20,30,'wood2');levels.push({g,n:1,mx:0,my:15});
// Width remains exactly 32 at every level. Growth is vertical only.
function slimPillar(g,x,y,h){
 g.r(x,y,4,h,'stone0');g.r(x+1,y,1,h-1,'stone2');g.r(x+2,y,1,h-1,'stone1');
 for(let j=y+6;j<y+h-2;j+=7){g.r(x+1,j,2,1,'stone0');g.p(x+1,j+1,'stone3');}
 g.stone(x-1,y-1,6,3);g.stone(x-1,y+h-2,6,4);
}
// N2: taller masonry belfry, paired bells and a little blue vaulted canopy.
g=new Grid(32,60);g.floor(2,53,28);slimPillar(g,4,18,35);slimPillar(g,24,18,35);
g.post(4,8,13);g.post(24,8,13);g.beam(3,7,26);g.roof(2,2,28,true);
g.bell(11,11);g.bell(21,11);
g.line(7,27,12,22,'wood0');g.line(24,27,19,22,'wood0');g.beam(7,22,18);
g.r(8,23,16,1,'blue1');g.r(9,22,14,1,'blue2');
g.line(20,25,20,41,'wood2');levels.push({g,n:2,mx:0,my:27});
// N3: narrow two-tier bell chamber, three bells and ceremonial gold trim.
g=new Grid(32,68);g.floor(2,61,28);slimPillar(g,4,28,33);slimPillar(g,24,28,33);
g.post(4,13,18);g.post(24,13,18);g.beam(3,11,26);g.roof(2,6,28,true);
g.r(15,0,2,6,'gold0');g.r(12,2,8,2,'gold0');g.r(15,0,1,6,'gold2');g.r(13,2,5,1,'gold2');
g.bell(16,13);g.beam(7,23,18);g.r(8,23,16,1,'gold1');g.r(10,23,12,1,'gold2');
g.bell(11,26);g.bell(21,26);g.r(4,36,4,2,'gold1');g.r(24,36,4,2,'gold1');
g.r(5,39,2,12,'blue1');g.r(25,39,2,12,'blue1');g.r(5,40,1,9,'blue2');g.r(25,40,1,9,'blue2');
g.p(5,43,'gold2');g.p(25,43,'gold2');g.line(20,36,20,48,'wood2');levels.push({g,n:3,mx:0,my:35});
function evolveMonk(level){
 const out=Buffer.from(monk);
 const set=(x,y,c)=>{const i=(y*32+x)*4;if(out[i+3])out.set(palette[c],i);};
 if(level===1)return out;
 // Original silhouette, face and hands stay fixed. Cloth evolves at native scale.
 for(let y=3;y<=28;y++)for(let x=8;x<=22;x++){
  const i=(y*32+x)*4; if(!monk[i+3])continue;
  const face=x>=11&&x<=19&&y>=10&&y<=16;
  const skin=monk[i]>170;
  if(face||skin)continue;
  const cloth=level===2?(y>=18&&x>=12&&x<=18):(y<=11||y>=17);
  if(cloth){const r=monk[i];set(x,y,r<55?'blue0':r<85?'blue1':r<120?'blue2':'blue3');}
 }
 // Gold stole, pendant and belt; never cover the face or resize the body.
 for(let y=19;y<=26;y++){set(12,y,y%3===0?'gold2':'gold1');set(18,y,'gold1');}
 set(14,18,'gold1');set(15,19,'gold2');set(16,18,'gold1');
 for(let x=13;x<=17;x++)set(x,24,x===14?'gold2':'gold1');
 if(level===3){
  for(const [x,y] of [[12,8],[11,9],[10,10],[10,11],[19,8],[20,9],[21,10],[21,11]])set(x,y,x<16?'gold2':'gold1');
  set(15,4,'gold2');set(15,5,'gold1');
  for(let x=12;x<=18;x++)set(x,27,x<15?'gold2':'gold1');
  set(15,21,'wax');set(14,21,'gold2');set(16,21,'gold1');set(15,20,'gold2');set(15,22,'gold1');
 }
 return out;
}
const checks=[];
for(const {g,n,mx,my} of levels){
 const scenery=Buffer.from(g.data);
 const character=evolveMonk(n);
 let preserved=0;
 for(let y=0;y<32;y++)for(let x=0;x<32;x++){const i=(y*32+x)*4;if(monk[i+3]!==character[i+3])throw Error('Monk silhouette changed');if(character[i+3]){g.data.set(character.subarray(i,i+4),((y+my)*g.w+x+mx)*4);preserved++;}}
 // Read back exported pixels to verify exact dimensions and monk preservation.
 const filename=`campanario_n${n}_${g.w}x${g.h}.png`;
 await sharp(g.data,{raw:{width:g.w,height:g.h,channels:4}}).png().toFile(path.join(OUT,filename));
 await sharp(scenery,{raw:{width:g.w,height:g.h,channels:4}}).png().toFile(path.join(OUT,`cenario_n${n}_${g.w}x${g.h}.png`));
 await sharp(character,{raw:{width:32,height:32,channels:4}}).png().toFile(path.join(OUT,`monge_n${n}_32x32.png`));
 const {data,info}=await sharp(path.join(OUT,filename)).ensureAlpha().raw().toBuffer({resolveWithObject:true});
 if(info.width!==g.w||info.height!==g.h)throw Error('dimensions changed');
 for(let y=0;y<32;y++)for(let x=0;x<32;x++){const i=(y*32+x)*4;if(character[i+3]&&!data.subarray(((y+my)*g.w+x+mx)*4,((y+my)*g.w+x+mx)*4+4).equals(character.subarray(i,i+4)))throw Error('monk changed');if(x>=11&&x<=19&&y>=10&&y<=16&&!character.subarray(i,i+4).equals(monk.subarray(i,i+4)))throw Error('face changed');}
 checks.push({level:n,width:info.width,height:info.height,monkSilhouettePixelsPreserved:preserved,monkVisibleDimensions:'15x26',faceUnchanged:true,clothesEvolved:n>1,bytes:fs.statSync(path.join(OUT,filename)).size});
 // Display preview only. Originals above are authored at native resolution.
 await sharp(g.data,{raw:{width:g.w,height:g.h,channels:4}}).resize(g.w*2,g.h*2,{kernel:'nearest'}).png().toFile(path.join(OUT,`preview_n${n}_2x.png`));
}
fs.writeFileSync(path.join(OUT,'verificacao.json'),JSON.stringify(checks,null,2)+'\n');
console.log(JSON.stringify(checks));
}
module.exports={Grid,palette};
if(require.main===module)main();
