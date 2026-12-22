# Baixa north/west do ataque de cada nível (zip do character) e monta a tira de conferência.
import sys, urllib.request, urllib.error, zipfile, io, os, time
from PIL import Image
out="arte_ideias/vamp_caixao_n1"
fam=sys.argv[1]  # C ou B
plan={"C":{1:("8639170a-d014-46a5-bb2f-b25e027cb0e5","attack_open"),2:("b56d3acd-87ff-4e36-813c-1655a398519c","attack_open2"),3:("98219639-a0dd-4049-9447-12e198a330be","attack_open")},
      "B":{1:("5f6703e7-def3-4852-bbb9-3ce1a14b90eb","attack_open"),2:("4ff3d32a-c728-4caf-ba8b-04a1529dc811","attack_open2"),3:("ba139e31-eece-4bea-bb6a-70cf55eafd54","attack_open")}}[fam]
niveis=[int(x) for x in sys.argv[2:]] or [1,2,3]
rows=[]
for lv in niveis:
    i,anim=plan[lv]
    for tries in range(15):
        try:
            z=zipfile.ZipFile(io.BytesIO(urllib.request.urlopen(f"https://api.pixellab.ai/mcp/characters/{i}/download").read()))
            names=z.namelist()
            if all(sum(1 for n in names if f"/animations/{anim}/{d}/" in n)==9 for d in ("north","west")): break
        except urllib.error.HTTPError as e: print(lv,e.code)
        time.sleep(20)
    d=f"{out}/anim_{fam}{lv}"
    for n in names:
        for dr in ("north","west"):
            if f"/animations/{anim}/{dr}/" in n:
                open(f"{d}/{anim}_{dr}_{n.split('/')[-1]}","wb").write(z.read(n))
    for dr in ("north","west"):
        rows.append([Image.open(f"{d}/{anim}_{dr}_frame_{j:03d}.png").convert("RGBA") for j in range(9)])
    print(lv,"ok")
cw=max(im.width for r in rows for im in r); ch=max(im.height for r in rows for im in r)
t=Image.new("RGBA",(cw*9,ch*len(rows)),(70,90,60,255))
for r,s in enumerate(rows):
    for j,im in enumerate(s): t.paste(im,(j*cw+(cw-im.width)//2, r*ch+ch-im.height),im)
t.resize((t.width*3,t.height*3),Image.NEAREST).save(f"{out}/{fam}_direcoes.png")
