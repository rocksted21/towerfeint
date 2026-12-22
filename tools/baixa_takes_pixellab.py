"""Baixa N takes (9 quadros cada) de um character e monta uma tira comparativa <pasta>/takes.png (uma linha por take, 4x).
uso: python3 tools/baixa_takes_pixellab.py <pasta> <char_id> <nome>=<anim_id>=<t> ..."""
import os, sys, urllib.request
from PIL import Image, ImageDraw
pasta, cid = sys.argv[1:3]; takes=[a.split('=') for a in sys.argv[3:]]
URL='https://backblaze.pixellab.ai/file/pixellab-characters/6ad3528d-46f6-4d6e-b8b1-434c393314b7/%s/animations/%s/south/%d.png?t=%s'
rows=[]
for nome,aid,t in takes:
    d=f'{pasta}/{nome}'; os.makedirs(d,exist_ok=True); ims=[]
    for i in range(9):
        req=urllib.request.Request(URL%(cid,aid,i,t),headers={'User-Agent':'Mozilla/5.0'})
        p=f'{d}/{i}.png'; open(p,'wb').write(urllib.request.urlopen(req).read()); ims.append(Image.open(p).convert('RGBA'))
    rows.append((nome,ims))
W,H=rows[0][1][0].size
out=Image.new('RGBA',(W*9+40,(H+12)*len(rows)),(70,70,70,255)); d=ImageDraw.Draw(out)
for r,(nome,ims) in enumerate(rows):
    for i,im in enumerate(ims): out.alpha_composite(im,(40+i*W,r*(H+12)+12))
    d.text((2,r*(H+12)+2),nome,fill=(255,255,255,255))
out=out.resize((out.width*3,out.height*3),Image.NEAREST); out.save(f'{pasta}/takes.png'); print(out.size)
