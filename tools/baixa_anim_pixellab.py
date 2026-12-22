"""Baixa idle (0..8) + attack (9..17) de um character v3 pra <pasta>/raw/N.png
e monta uma tira de conferência <pasta>/tira.png (idle em cima, attack embaixo, 4x).
uso: python3 tools/baixa_anim_pixellab.py <pasta> <char_id> <idle_anim_id>=<t> <attack_anim_id>=<t>"""
import os, sys, urllib.request
from PIL import Image
pasta, cid, idle, atk = sys.argv[1:5]
os.makedirs(f'{pasta}/raw', exist_ok=True)
URL='https://backblaze.pixellab.ai/file/pixellab-characters/6ad3528d-46f6-4d6e-b8b1-434c393314b7/%s/animations/%s/south/%d.png?t=%s'
ims=[]
for k,(aid,t) in enumerate([idle.split('='), atk.split('=')]):
    for i in range(9):
        req=urllib.request.Request(URL%(cid,aid,i,t),headers={'User-Agent':'Mozilla/5.0'})
        p=f'{pasta}/raw/{k*9+i}.png'; open(p,'wb').write(urllib.request.urlopen(req).read())
        ims.append(Image.open(p).convert('RGBA'))
W,H=ims[0].size
tira=Image.new('RGBA',(W*9,H*2),(70,70,70,255))
for i,im in enumerate(ims): tira.alpha_composite(im,((i%9)*W,(i//9)*H))
tira=tira.resize((tira.width*4,tira.height*4),Image.NEAREST); tira.save(f'{pasta}/tira.png'); print(W,H,len(ims))
