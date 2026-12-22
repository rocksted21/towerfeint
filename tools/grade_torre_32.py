"""Baixa souths do PixelLab e monta a grade de 32 (pé no chão, eixo no centro da célula).
uso: python3 tools/grade_torre_32.py <pasta_saida> <nome>=<id>=<t> ...   (nome termina em N1/N2/N3 pra escolher a linha)
ver docs/GAMEDESIGN_torres.md §3"""
import sys, urllib.request
from PIL import Image, ImageDraw
out_dir=sys.argv[1]; specs=[a.split('=') for a in sys.argv[2:]]
URL='https://backblaze.pixellab.ai/file/pixellab-characters/6ad3528d-46f6-4d6e-b8b1-434c393314b7/%s/rotations/south.png?t=%s'
pieces=[]
for n,i,t in specs:
    p=f'{out_dir}/{n}_south.png'
    req=urllib.request.Request(URL%(i,t),headers={'User-Agent':'Mozilla/5.0'})
    open(p,'wb').write(urllib.request.urlopen(req).read())
    im=Image.open(p).convert('RGBA'); im=im.crop(im.getbbox()); im.save(f'{out_dir}/{n}_crop.png')
    pieces.append((n,im)); print(n,im.size)
G=32; cols=len(pieces)*2+1; rows=3
out=Image.new('RGBA',(cols*G,rows*G),(70,70,70,255)); d=ImageDraw.Draw(out)
for x in range(0,cols*G+1,G): d.line([(x,0),(x,rows*G)],fill=(120,120,120,255))
for y in range(0,rows*G+1,G): d.line([(0,y),(cols*G,y)],fill=(120,120,120,255))
for k,(n,im) in enumerate(pieces):
    cell_x=(k*2+1)*G; cx=cell_x+G//2; floor=2*G
    d.rectangle([cell_x,G,cell_x+G-1,2*G-1],fill=(90,90,60,255))
    out.alpha_composite(im,(cx-im.width//2,floor-im.height))
out=out.resize((out.width*4,out.height*4),Image.NEAREST); d=ImageDraw.Draw(out)
for k,(n,im) in enumerate(pieces): d.text(((k*2+1)*G*4,8),f'{n} {im.size}',fill=(255,255,255,255))
out.save(f'{out_dir}/grade_32.png'); print(out.size)
