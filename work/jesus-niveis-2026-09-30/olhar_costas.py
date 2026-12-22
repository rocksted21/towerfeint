import sys; sys.path.insert(0,"."); sys.path.append("../lider-andar-v2-2026-09-30")
from PIL import Image
from andar import quadros
from frente import COSTAS as FRENTE
from zoom import tira, pilha
rows=[]; gifs=[]
for n,cfg in FRENTE.items():
    base=Image.open(cfg["img"]).convert("RGBA")
    fr=quadros(base,cfg)
    print(n,"topo",[f.getbbox()[1] for f in fr],"pé",[f.getbbox()[3] for f in fr])
    rows.append(tira(fr,S=6)); gifs.append(fr)
pilha(rows).save("costas_v1.png")
W=sum(g[0].width for g in gifs)+20; H=max(g[0].height for g in gifs)
frames=[]
for i in range(6):
    c=Image.new("RGBA",(W,H),(74,92,58,255)); x=0
    for g in gifs:
        c.alpha_composite(g[i],(x,H-g[i].height)); x+=g[i].width+10
    frames.append(c.resize((W*4,H*4),Image.NEAREST).convert("RGB"))
frames[0].save("andar_costas.gif",save_all=True,append_images=frames[1:],duration=100,loop=0)
