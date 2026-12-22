const sharp=require('sharp');
const fs=require('fs');
const path=require('path');
const W=32,H=48, data=Buffer.alloc(W*H*4);
const colors={o:'0E0716',d:'291A18',b:'573625',m:'89563A',l:'BB804B',h:'E5BA7D',s:'96554C',p:'D48B6E',f:'F0B792',i:'FFE1C1',g:'9C642B',y:'FFD36B',z:'FFE39A',r:'272835',t:'4D5363',u:'81889B',v:'BEC5D1'};
const rgb=Object.fromEntries(Object.entries(colors).map(([k,h])=>[k,[0,2,4].map(i=>parseInt(h.slice(i,i+2),16))]));
function pixel(x,y,c){if(x<0||y<0||x>=W||y>=H)throw Error('outside canvas'); data.set([...rgb[c],255],(y*W+x)*4);}
function rect(x,y,w,h,c){for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++)pixel(i,j,c);}
// Native 32x48 grid: stone footing, two posts and one brass bell.
rect(2,43,28,4,'o'); rect(1,44,30,2,'o');
rect(3,43,26,1,'v');rect(2,44,28,1,'u');rect(3,45,26,1,'t');rect(5,46,22,1,'r');
for(const x of [3,25]){rect(x,3,4,41,'o');rect(x+1,4,2,38,'b');rect(x+1,4,1,37,'l');rect(x+2,6,1,35,'m');rect(x-1,41,6,3,'r');rect(x,41,4,1,'u');rect(x,42,4,1,'t');}
rect(3,1,26,4,'o');rect(4,2,24,1,'l');rect(4,3,24,1,'m');pixel(5,3,'h');pixel(26,3,'h');
rect(15,5,2,1,'o');rect(14,6,4,1,'o');rect(13,7,6,3,'o');rect(12,10,8,2,'o');rect(14,7,4,3,'g');rect(14,7,2,3,'y');pixel(14,7,'z');rect(13,10,6,1,'y');rect(14,11,4,1,'g');pixel(15,12,'o');pixel(16,12,'o');
// Original hand-authored monk grid, 18x32. No source image sampling.
const monk=[
'......oooooo......',
'.....obmmmmoo.....',
'....obmmlmmboo....',
'...obmmlmmmbboo...',
'...obmlmmmmbbbo...',
'..obmlmmmmmbbbbo..',
'..obmmmddddmbbbo..',
'.obmmddffffddbbbo.',
'.obmddfiffffddboo.',
'.obmdpfiffffppdbo.',
'.obmdfooffoofpdbo.',
'.obmdfooffoofpdbo.',
'.obmdpfffffffpdbo.',
'..obmdpffffpdbbo..',
'..obmddppppddbbo..',
'...obbdddddbboo...',
'...obmbbbbbbbo....',
'..obmmmbbbmmboo...',
'.obmmlmbbmmlmbbo..',
'.obmmlbpppbmlbbo..',
'.obmmbpfifpbmbbo..',
'..obmbppppbbmbo...',
'..obmmddddmmbo....',
'...obmggggmbo.....',
'...obmyyyymbo.....',
'...obmmbymmbbo....',
'..obmlmbybmbbbo...',
'..obmlmbybmmbbo...',
'.obmmlmmbmmmmbbo..',
'.obbbbbbbbbbbbbo..',
'..ooooobboooooo...',
'...oddo....oddo...'
];
const monkLayer=Buffer.alloc(W*H*4);
monk.forEach((row,y)=>{if(row.length!==18)throw Error('row '+y+' length '+row.length);[...row].forEach((c,x)=>{if(c!=='.'){pixel(x+7,y+13,c);monkLayer.set([...rgb[c],255],((y+13)*W+x+7)*4);}})});
(async()=>{await sharp(data,{raw:{width:W,height:H,channels:4}}).png().toFile(path.join(__dirname,'campanario_nv1_32x48.png'));await sharp(monkLayer,{raw:{width:W,height:H,channels:4}}).png().toFile(path.join(__dirname,'monge_camada_32x48.png'));
const master=fs.readFileSync(path.resolve(__dirname,'../../paletas/arcane_feint_master.gpl'),'utf8').split('\n').filter(l=>/^\s*\d+\s+\d+\s+\d+/.test(l)).map(l=>l.trim().split(/\s+/).slice(0,3).map(Number).join(','));
let count=0;const used=new Set();for(let i=0;i<data.length;i+=4){if(data[i+3]){const c=[...data.subarray(i,i+3)].join(',');if(!master.includes(c))throw Error('off palette '+c);used.add(c);count++;}}
console.log(JSON.stringify({width:W,height:H,colors:used.size,opaquePixels:count,method:'direct integer pixel drawing; no resizing, no generated image input'}));})();
