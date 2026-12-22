#!/usr/bin/env python3
"""Ataques por direção (GAMEDESIGN_torres.md §9) pro Pote/Tonel do Slime.

  baixar:   python3 tools/direcoes_slime_base.py baixar <pasta> <char_id> north=<anim_id>=<t> west=<anim_id>=<t> south-west=<anim_id>=<t>
            (cada direção tem o PRÓPRIO anim_id/t no get_character, mesmo dentro de um grupo)
            -> <pasta>/dir_raw/{north,west,south-west}/0..8.png + <pasta>/dir_raw/takes.png (tira 3x pra LER a arte)
  encaixar: python3 tools/direcoes_slime_base.py encaixar <pasta> up=north left=west right=south-west
            -> <pasta>/red16/{up,left,right}/0..8.png, cores encaixadas nas do red16 sul (sem crédito),
               right ESPELHADO (FLIP_LEFT_RIGHT). Depois: monta_torre_slime_base.py normal.

"lados" é o grupo do ataque sul com west + south-west adicionados; "norte" é
o grupo próprio de costas (o north do mesmo grupo não solta a cabeça — ver
docs/notas/torres__slime_base_n1.md, "Sentido").
"""
import os
import sys
import urllib.request
from PIL import Image, ImageDraw

URL = 'https://backblaze.pixellab.ai/file/pixellab-characters/6ad3528d-46f6-4d6e-b8b1-434c393314b7/%s/animations/%s/%s/%d.png?t=%s'


def baixar(pasta, cid, fontes):
    raw = os.path.join(pasta, "dir_raw")
    rows = []
    for d, (aid, t) in fontes.items():
        sub = os.path.join(raw, d)
        os.makedirs(sub, exist_ok=True)
        ims = []
        for i in range(9):
            req = urllib.request.Request(URL % (cid, aid, d, i, t), headers={'User-Agent': 'Mozilla/5.0'})
            p = os.path.join(sub, "%d.png" % i)
            open(p, 'wb').write(urllib.request.urlopen(req).read())
            ims.append(Image.open(p).convert('RGBA'))
        rows.append((d, ims))
        print(d, ims[0].size)
    W = max(im.width for _, ims in rows for im in ims)
    H = max(im.height for _, ims in rows for im in ims)
    out = Image.new('RGBA', (W * 9 + 60, (H + 12) * len(rows)), (70, 70, 70, 255))
    dr = ImageDraw.Draw(out)
    for r, (d, ims) in enumerate(rows):
        for i, im in enumerate(ims):
            out.alpha_composite(im, (60 + i * W, r * (H + 12) + 12))
        dr.text((2, r * (H + 12) + 2), d, fill=(255, 255, 255, 255))
    out = out.resize((out.width * 3, out.height * 3), Image.NEAREST)
    out.save(os.path.join(raw, "takes.png"))
    print("->", os.path.join(raw, "takes.png"))


def paleta_de(png):
    im = Image.open(png).convert("RGBA")
    return sorted({p[:3] for p in im.getdata() if p[3] > 0})


def encaixa(im, paleta):
    px = im.load()
    cache = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            k = (r, g, b)
            if k not in cache:
                cache[k] = min(paleta, key=lambda c: (c[0] - r) ** 2 + (c[1] - g) ** 2 + (c[2] - b) ** 2)
            px[x, y] = cache[k] + (255,)
    return im


def encaixar(pasta, mapa):
    paleta = paleta_de(os.path.join(pasta, "red16", "0.png"))
    for anim, d in mapa.items():
        sub = os.path.join(pasta, "red16", anim)
        os.makedirs(sub, exist_ok=True)
        for i in range(9):
            im = Image.open(os.path.join(pasta, "dir_raw", d, "%d.png" % i)).convert("RGBA")
            if anim == "right":
                im = im.transpose(Image.FLIP_LEFT_RIGHT)
            encaixa(im, paleta).save(os.path.join(sub, "%d.png" % i))
        print(anim, "<-", d, "(espelhado)" if anim == "right" else "")


if __name__ == "__main__":
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    if sys.argv[1] == "baixar":
        pasta, cid = sys.argv[2:4]
        kv = dict(a.split("=", 1) for a in sys.argv[4:])
        baixar(pasta, cid, {d: tuple(v.split("=")) for d, v in kv.items()})
    elif sys.argv[1] == "encaixar":
        pasta = sys.argv[2]
        mapa = dict(a.split("=") for a in sys.argv[3:])
        encaixar(pasta, mapa)
    else:
        raise SystemExit(__doc__)
