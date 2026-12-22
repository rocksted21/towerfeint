# uso (da raiz do projeto): python3 arte_ideias/vamp_alcance_n1/baixa_anim.py rotulo:character_id:anim ...
# baixa o zip, extrai animations/<anim>/south, salva quadros + gif x4 + tira de conferência
import sys, urllib.request, urllib.error, zipfile, io, os, time
from PIL import Image
out="arte_ideias/vamp_alcance_n1"
for arg in sys.argv[1:]:
    rot,cid,anim=arg.split(":")
    names=[]; z=None
    for tries in range(30):
        try:
            z=zipfile.ZipFile(io.BytesIO(urllib.request.urlopen(f"https://api.pixellab.ai/mcp/characters/{cid}/download").read()))
            names=[n for n in z.namelist() if f"/animations/{anim}/south/" in n and n.endswith(".png")]
            if len(names)>=9: break
        except (urllib.error.HTTPError, zipfile.BadZipFile) as e: pass
        time.sleep(20)
    if len(names)<9: print(rot,"FALHOU"); continue
    d=f"{out}/anim/{rot}"; os.makedirs(d,exist_ok=True)
    fr=[]
    for n in sorted(names):
        p=f"{d}/{anim}_{n.split('/')[-1]}"; open(p,"wb").write(z.read(n)); fr.append(Image.open(p).convert("RGBA"))
    big=[]
    for im in fr:
        bg=Image.new("RGBA",im.size,(58,64,56,255)); bg.alpha_composite(im); big.append(bg.resize((im.width*4,im.height*4),Image.NEAREST))
    big[0].save(f"{out}/{rot}_{anim}.gif",save_all=True,append_images=big[1:],duration=90,loop=0)
    t=Image.new("RGBA",(fr[0].width*len(fr),fr[0].height),(58,64,56,255))
    for j,im in enumerate(fr): t.alpha_composite(im,(j*im.width,0))
    t.resize((t.width*3,t.height*3),Image.NEAREST).save(f"{out}/{rot}_{anim}.png")
    print(rot,anim,"ok",len(fr))
