"""Empilha v3_attack{,_up,_left,_right}.png de uma pasta de arte numa imagem 3x com os índices dos quadros.
uso: python3 tools/ve_folhas_slime.py <pasta_arte> <saida.png>"""
import sys, os
from PIL import Image, ImageDraw
pasta, out = sys.argv[1:3]
rows = []
for n in ("v3_attack", "v3_attack_up", "v3_attack_left", "v3_attack_right"):
    p = os.path.join(pasta, n + ".png")
    if os.path.exists(p): rows.append((n, Image.open(p).convert("RGBA")))
W = max(im.width for _, im in rows); H = sum(im.height + 14 for _, im in rows)
o = Image.new("RGBA", (W + 90, H), (70, 70, 70, 255)); d = ImageDraw.Draw(o); y = 0
for n, im in rows:
    o.alpha_composite(im, (90, y + 12)); d.text((2, y + 2), n, fill=(255, 255, 255, 255))
    # índice de quadro: a folha é quadros iguais lado a lado; largura do quadro = altura da folha? não — usa a caixa do primeiro nível conhecido
    y += im.height + 14
o = o.resize((o.width * 3, o.height * 3), Image.NEAREST); o.save(out); print(out, [ (n, im.size) for n, im in rows])
