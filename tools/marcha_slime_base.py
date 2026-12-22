"""ENVIAR TORRE — baixa transform/walk/death de um character do PixelLab, encaixa
nas 16 cores do red16 sul e grava em <pasta>/red16/{transform,walk,death}/i.png
(o que monta_torre_slime_base.py lê). Também monta <pasta>/marcha.png (tira 3x).
uso: python3 tools/marcha_slime_base.py <pasta> <char_id> transform=<anim>=<t>=<dir>=<n> walk=<anim>=<t>=<dir>=<n> death=<anim>=<t>=<dir>=<n>"""
import os, sys, urllib.request
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from direcoes_slime_base import paleta_de, encaixa
URL = 'https://backblaze.pixellab.ai/file/pixellab-characters/6ad3528d-46f6-4d6e-b8b1-434c393314b7/%s/animations/%s/%s/%d.png?t=%s'
pasta, cid = sys.argv[1:3]
paleta = paleta_de(os.path.join(pasta, "red16", "0.png"))
rows = []
for a in sys.argv[3:]:
    nome, aid, t, d, n = a.split("=")
    sub = os.path.join(pasta, "red16", nome); os.makedirs(sub, exist_ok=True)
    ims = []
    for i in range(int(n)):
        req = urllib.request.Request(URL % (cid, aid, d, i, t), headers={'User-Agent': 'Mozilla/5.0'})
        p = os.path.join(sub, "%d.png" % i)
        open(p, "wb").write(urllib.request.urlopen(req).read())
        im = encaixa(Image.open(p).convert("RGBA"), paleta); im.save(p); ims.append(im)
    rows.append((nome, ims)); print(nome, len(ims), ims[0].size)
W = max(im.width for _, ims in rows for im in ims); H = max(im.height for _, ims in rows for im in ims)
out = Image.new("RGBA", (W * 9 + 70, (H + 12) * len(rows)), (70, 70, 70, 255)); dr = ImageDraw.Draw(out)
for r, (nome, ims) in enumerate(rows):
    for i, im in enumerate(ims): out.alpha_composite(im, (70 + i * W, r * (H + 12) + 12))
    dr.text((2, r * (H + 12) + 2), nome, fill=(255, 255, 255, 255))
out.resize((out.width * 3, out.height * 3), Image.NEAREST).save(os.path.join(pasta, "marcha.png")); print("->", os.path.join(pasta, "marcha.png"))
