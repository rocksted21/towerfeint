"""grade de 32 com o escudo do nível composto na mão esquerda (do observador).
uso: grade.py <saida.png> <escudoN> nome=hx,hy ...  (hx,hy = centro da mão no crop)"""
import sys
from PIL import Image, ImageDraw
out=sys.argv[1]; sh=Image.open(f'arte_ideias/orc_porrada/shield{sys.argv[2]}.png')
n1=Image.open('arte_ideias/orc_porrada/N1_crop.png')
pieces=[('N1 (em jogo)',n1)]
for spec in sys.argv[3:]:
    n,h=spec.split('='); hx,hy=map(int,h.split(','))
    body=Image.open(f'arte_ideias/orc_porrada/{n}_crop.png')
    c=Image.new('RGBA',(body.width+20,body.height+8),(0,0,0,0)); c.alpha_composite(body,(10,8))
    c.alpha_composite(sh,(10+hx-sh.width//2,8+hy-sh.height//2)); c=c.crop(c.getbbox())
    c.save(f'arte_ideias/orc_porrada/ref/{n}_ref.png'); pieces.append((n,c))
G=32; cols=len(pieces)*2+1; rows=3
im=Image.new('RGBA',(cols*G,rows*G),(70,70,70,255)); d=ImageDraw.Draw(im)
for x in range(0,cols*G+1,G): d.line([(x,0),(x,rows*G)],fill=(120,120,120,255))
for y in range(0,rows*G+1,G): d.line([(0,y),(cols*G,y)],fill=(120,120,120,255))
for k,(n,p) in enumerate(pieces):
    cx=(k*2+1)*G+G//2; floor=2*G
    d.rectangle([(k*2+1)*G,G,(k*2+2)*G-1,2*G-1],fill=(90,90,60,255))
    im.alpha_composite(p,(cx-p.width//2,floor-p.height))
im=im.resize((im.width*4,im.height*4),Image.NEAREST); d=ImageDraw.Draw(im)
for k,(n,p) in enumerate(pieces): d.text(((k*2+1)*G*4,8),f'{n} {p.size}',fill=(255,255,255,255))
im.save(out); print(out)
