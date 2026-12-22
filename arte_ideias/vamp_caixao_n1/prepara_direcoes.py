# Quantiza north/west na paleta já usada pelo nível (pronto_*/00.png) e grava up/ left/.
import sys, os, glob
from PIL import Image
out="arte_ideias/vamp_caixao_n1"
fam=sys.argv[1]
anims={1:"attack_open",2:"attack_open2",3:"attack_open"}
for lv in (1,2,3):
    pronto=f"{out}/pronto_N{lv}" if fam=="C" else f"{out}/pronto_B_N{lv}"
    base=[Image.open(f).convert("RGBA") for f in sorted(glob.glob(f"{pronto}/[0-9][0-9].png"))]
    # paleta = cores dos quadros prontos
    pal=set()
    for im in base:
        for px in im.getdata():
            if px[3]>127: pal.add(px[:3])
    pal=list(pal)[:256]
    palim=Image.new("P",(1,1)); flat=sum([list(c) for c in pal],[])+[0]*(768-3*len(pal)); palim.putpalette(flat)
    for dr,sub in (("north","up"),("west","left")):
        d=f"{pronto}/{sub}"; os.makedirs(d,exist_ok=True)
        for j in range(9):
            im=Image.open(f"{out}/anim_{fam}{lv}/{anims[lv]}_{dr}_frame_{j:03d}.png").convert("RGBA")
            a=im.split()[3].point(lambda v:255 if v>127 else 0)
            q=im.convert("RGB").quantize(palette=palim,dither=Image.Dither.NONE).convert("RGBA"); q.putalpha(a)
            q.save(f"{d}/{j}.png")
    print(fam,lv,"paleta",len(pal),base[0].size)
