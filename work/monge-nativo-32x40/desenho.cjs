const sharp=require('sharp');
const fs=require('fs');
const path=require('path');
const W=32,H=40;
const palette={D:'291A18',B:'573625',M:'89563A',L:'BB804B',H:'E5BA7D',S:'96554C',P:'D48B6E',F:'F0B792',I:'FFE1C1',E:'0E0716',G:'9C642B',Y:'FFD36B'};
// Each character is exactly one output pixel. No resize or source-image sampling.
const rows=[
'.........DDDD.........',
'.......DDBBBBDD.......',
'......DBBMMMBBBD......',
'.....DBMMLMMMBBBD.....',
'....DBMMLLMMMBBBBD....',
'...DBMMLLMMMMBBBBBD...',
'...DBMLMMMMMMBBBBBD...',
'..DBMLMMMMMMMMBBBBBD..',
'..DBMMMMDDDDDDMBBBBD..',
'.DBMMMDDPPFFPPDDBBBBD.',
'.DBMMDPFFFFIFFFPDBBBD.',
'.DBMMDFFFFFIFFFFDBBBD.',
'.DBMMDFFEFFFEFFFDBBBD.',
'.DBMMDPEEFFPEEFPDBBBD.',
'.DBMMDPFFFPPFFFPDBBBD.',
'..DBMMDPPFFFFPPDBBBD..',
'..DBBMDDPPPPPDDBBBD...',
'...DBBBBDDDDDDBBBD....',
'....DBMBBBBBBBBBD.....',
'...DBMLMMBBBBMBBBD....',
'..DBMLLMMBBBMMLBBBD...',
'..DBMLMMBBBBMMLBBBD...',
'..DBMMDPFBBDPFDM BBD..'.replace(/ /g,''),
'..DBMMDPPBBDPPDM BBD..'.replace(/ /g,''),
'...DBMMDDDDDDMMBBD....',
'....DBMMMGGMMM BBD....'.replace(/ /g,''),
'....DBMLMGYMMMBBD.....',
'....DBMLMMGMMMBBD.....',
'...DBMLMMM MBBB BBD....'.replace(/ /g,''),
'...DBMMMMMMBBBBBBD....',
'....DBBBBBBBBBBBD.....',
'.....DDDDD DDDDD......'.replace(/ /g,'')
];
// Center each native row; empty margin is part of the 32x40 canvas.
const raw=Buffer.alloc(W*H*4);
rows.forEach((row,y)=>{
if(row.length>W)throw Error('row wider than canvas');
const left=Math.floor((W-row.length)/2);
[...row].forEach((c,x)=>{if(c==='.')return;if(!palette[c])throw Error('invalid pixel'); const rgb=[0,2,4].map(i=>parseInt(palette[c].slice(i,i+2),16));raw.set([...rgb,255],((y+4)*W+x+left)*4);});
});
(async()=>{
const out=path.join(__dirname,'monge_32x40.png');
await sharp(raw,{raw:{width:W,height:H,channels:4}}).png().toFile(out);
const m=await sharp(out).metadata();
const master=fs.readFileSync(path.resolve(__dirname,'../../paletas/arcane_feint_master.gpl'),'utf8').split('\n').filter(l=>/^\s*\d+\s+\d+\s+\d+/.test(l)).map(l=>l.trim().split(/\s+/).slice(0,3).map(Number).join(','));
const used=new Set();for(let i=0;i<raw.length;i+=4)if(raw[i+3])used.add([...raw.subarray(i,i+3)].join(','));
if([...used].some(c=>!master.includes(c)))throw Error('off palette');
if(m.width!==32||m.height!==40)throw Error('wrong size');
console.log(JSON.stringify({width:m.width,height:m.height,colors:used.size,bytes:fs.statSync(out).size,source:'native pixel grid',resizing:false}));
})();
