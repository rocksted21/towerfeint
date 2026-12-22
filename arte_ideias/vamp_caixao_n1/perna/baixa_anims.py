import urllib.request, urllib.error, time, os, sys
from PIL import Image
out="arte_ideias/vamp_caixao_n1/perna"
jobs={1:{"transform":"e1f17579-b5d3-4f9c-9f1e-d394b8115a7d","walk":"d811b777-42b3-49cc-aa34-8425d7816afc","death":"81431154-01a5-4d24-ba4e-b4f73b469863"},
      2:{"transform":"c14d671e-c2bb-4b97-b49c-e881f682ddb9","walk":"84d33fc0-df39-4e66-8aa5-262cf10950db","death":"9c638a3e-ddad-4570-83a6-7fef1c2f40c4"},
      3:{"transform":"2e5e9aa9-8d10-4209-baf0-9240225dcc37","walk":"13331ba2-06ab-4078-8047-b3caa56a26bd","death":"6562e8e3-e0cc-467c-a82d-d402dcb21ba9"}}
nf={"transform":7,"walk":9,"death":9}
for lv,js in jobs.items():
    for anim,j in js.items():
        d=f"{out}/N{lv}_{anim}"; os.makedirs(d,exist_ok=True)
        for i in range(nf[anim]):
            f=f"{d}/{i}.png"
            if os.path.exists(f): continue
            for t in range(40):
                try:
                    open(f,"wb").write(urllib.request.urlopen(f"https://api.pixellab.ai/mcp/images/{j}/download?index={i}").read()); break
                except urllib.error.HTTPError as e:
                    time.sleep(10)
        print(lv,anim,"ok")
# tira por nível
for lv in (1,2,3):
    rows=[[Image.open(f"{out}/N{lv}_{a}/{i}.png").convert("RGBA") for i in range(nf[a])] for a in ("transform","walk","death")]
    cw=max(im.width for r in rows for im in r); ch=max(im.height for r in rows for im in r)
    t=Image.new("RGBA",(cw*9,ch*3),(70,90,60,255))
    for r,s in enumerate(rows):
        for i,im in enumerate(s): t.paste(im,(i*cw,r*ch),im)
    t.resize((t.width*3,t.height*3),Image.NEAREST).save(f"{out}/N{lv}_anims.png")
