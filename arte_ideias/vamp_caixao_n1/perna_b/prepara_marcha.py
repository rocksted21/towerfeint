# ENVIAR TORRE: gera em pronto_N{lv}/ as subpastas transform/ walk/ death/ (quantizadas na
# paleta do nível + pernas) e walk_attack*/ (cada quadro do ataque com as pernas paradas embaixo).
import os, glob
from PIL import Image
out="arte_ideias/vamp_caixao_n1"; P=f"{out}/perna_b"
N_IDLE=9
def paleta_de(ims):
    pal=set()
    for im in ims:
        for px in im.getdata():
            if px[3]>127: pal.add(px[:3])
    pal=list(pal)[:256]
    palim=Image.new("P",(1,1)); palim.putpalette(sum([list(c) for c in pal],[])+[0]*(768-3*len(pal)))
    return palim
def quant(im,palim):
    a=im.split()[3].point(lambda v:255 if v>127 else 0)
    q=im.convert("RGB").quantize(palette=palim,dither=Image.Dither.NONE).convert("RGBA"); q.putalpha(a); return q
for lv in (1,2,3):
    pronto=f"{out}/pronto_B_N{lv}"
    base=[Image.open(f).convert("RGBA") for f in sorted(glob.glob(f"{pronto}/[0-9][0-9].png"))]
    pernas=Image.open(f"{P}/N{lv}_pernas2.png").convert("RGBA")
    W,H=pernas.size
    palim=paleta_de(base+[pernas])
    # 1) transform / walk / death
    for anim,n in (("transform",7),("walk",9),("death",9)):
        d=f"{pronto}/{anim}"; os.makedirs(d,exist_ok=True)
        for i in range(n):
            quant(Image.open(f"{P}/N{lv}_{anim}/{i}.png").convert("RGBA"),palim).save(f"{d}/{i}.png")
    # 2) walk_attack*: quadro do ataque (tela 48x48 -> 48x64, encostado em cima) + tira das pernas
    corpo_fundo=base[0].getbbox()[3]  # linha abaixo do corpo no idle
    tira=pernas.crop((0,corpo_fundo,W,H))
    atk={"attack":base[N_IDLE:2*N_IDLE]}
    if len(base)>2*N_IDLE: atk["attack_b"]=base[2*N_IDLE:3*N_IDLE]
    for d in ("up","left","right"):
        sub=f"{pronto}/{d}"
        if os.path.isdir(sub):
            atk["attack_"+d]=[Image.open(f"{sub}/{i}.png").convert("RGBA") for i in range(N_IDLE)]
    for nome,frames in atk.items():
        d=f"{pronto}/walk_{nome}"; os.makedirs(d,exist_ok=True)
        for i,f in enumerate(frames):
            novo=Image.new("RGBA",(W,H),(0,0,0,0))
            novo.paste(f,((W-f.width)//2,0))
            novo.paste(tira,(0,corpo_fundo),tira)
            novo.save(f"{d}/{i}.png")
    print(lv,"ok",W,H,"corpo_fundo",corpo_fundo,list(atk))
