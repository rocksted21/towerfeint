const sharp=require('sharp');
const path=require('path');
const fs=require('fs');
const {Grid}=require('../campanarios-craftpix-nativos/desenhar.cjs');
(async()=>{
const g=new Grid(32,48);
// All shapes authored in the final pixel grid. No resizing of source art.
g.floor(2,41,28);
// Small stone apse and blue fabric behind the reliquary keeper.
g.r(5,12,22,29,'stone0');g.r(7,10,18,31,'stone1');
g.r(9,8,14,31,'blue0');g.r(10,9,12,29,'blue1');g.r(11,11,2,23,'blue2');
g.r(12,5,8,2,'stone0');g.r(10,7,12,2,'stone0');g.r(8,9,16,2,'stone0');
g.r(12,6,8,1,'stone3');g.r(10,8,12,1,'stone2');g.r(8,10,3,1,'stone3');g.r(21,10,3,1,'stone2');
g.r(5,13,3,27,'stone1');g.r(6,13,1,26,'stone3');g.r(24,13,3,27,'stone0');g.r(24,13,1,26,'stone2');
for(const y of [20,28,36]){g.r(5,y,3,1,'stone0');g.r(24,y,3,1,'stone0');}
// Gilded sacred emblem, distinct from the base tower's bells.
g.r(15,1,2,7,'gold0');g.r(12,3,8,2,'gold0');g.r(15,1,1,7,'gold2');g.r(13,3,5,1,'gold2');
g.r(12,11,8,1,'gold1');g.r(11,12,1,5,'gold1');g.r(20,12,1,5,'gold0');g.r(12,17,8,1,'gold0');
g.p(15,12,'gold2');g.r(14,13,3,3,'gold1');g.r(15,13,1,3,'gold3');
// Same original Craftpix monk at native size; face fully exposed.
const monk=await sharp(path.resolve(__dirname,'../../tilesets/mapas/chapel-pixel-art-top-down-asset-pack/PNG/Animation/Mon1k_Idle_without_shadow.png')).extract({left:0,top:0,width:32,height:32}).ensureAlpha().raw().toBuffer();
for(let y=0;y<32;y++)for(let x=0;x<32;x++){const i=(y*32+x)*4;if(monk[i+3])g.data.set(monk.subarray(i,i+4),((y+15)*32+x)*4);}
// Small chest held at waist height, under the hands and well below the face.
g.r(10,36,12,6,'gold0');g.r(11,35,10,1,'gold0');g.r(11,36,10,1,'gold2');g.r(11,37,10,3,'wood0');g.r(12,37,8,2,'wood1');
g.r(11,40,10,1,'gold1');g.r(11,37,1,3,'gold2');g.r(20,37,1,3,'gold1');g.r(15,37,2,3,'gold2');g.p(15,38,'gold3');
g.candle(3,32);g.candle(26,32);
const filename=path.join(__dirname,'relicario_n1_32x48.png');
await sharp(g.data,{raw:{width:32,height:48,channels:4}}).png().toFile(filename);
await sharp(g.data,{raw:{width:32,height:48,channels:4}}).resize(64,96,{kernel:'nearest'}).png().toFile(path.join(__dirname,'preview_2x.png'));
const m=await sharp(filename).metadata();if(m.width!==32||m.height!==48)throw Error('wrong canvas');console.log({width:m.width,height:m.height,bytes:fs.statSync(filename).size});
})();
