const sharp = require('sharp');
const fs = require('fs');
(async () => {
const src='/Users/lucian/.codex/generated_images/01a0d7f5-f114-7512-b234-8833e28a7057/exec-4fa2a90f-e2dc-4767-9796-f70c1ef612d5.png';
const palette=['0E0716','291A18','573625','89563A','BB804B','E5BA7D','96554C','D48B6E','F0B792','FFE1C1','9C642B','FFD36B','4D5363'].map(h=>[0,2,4].map(i=>parseInt(h.slice(i,i+2),16)));
const {data,info}=await sharp(src).extract({left:285,top:182,width:550,height:1044}).resize(18,34,{kernel:'nearest'}).removeAlpha().raw().toBuffer({resolveWithObject:true});
const out=Buffer.alloc(32*40*4);
for(let y=0;y<34;y++)for(let x=0;x<18;x++){
const i=(y*18+x)*3; const rgb=[data[i],data[i+1],data[i+2]];
if(Math.min(...rgb)>130 && Math.max(...rgb)-Math.min(...rgb)<32)continue;
const p=palette.reduce((best,c)=>c.reduce((s,v,j)=>s+(v-rgb[j])**2,0)<best.d?{c,d:c.reduce((s,v,j)=>s+(v-rgb[j])**2,0)}:best,{c:null,d:Infinity}).c;
const j=((y+3)*32+x+7)*4;out.set([...p,255],j);
}
const path=__dirname+'/monge_32x40.png';
await sharp(out,{raw:{width:32,height:40,channels:4}}).png().toFile(path);
console.log(JSON.stringify({path,dimensions:[32,40],colors:[...new Set(Array.from({length:1280},(_,i)=>out[i*4+3]?out.subarray(i*4,i*4+3).toString('hex'):null).filter(Boolean))],alpha:'0 or 255'}));
})();
