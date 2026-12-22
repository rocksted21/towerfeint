"""Juntas do monge pela proporção do corpo (calibrada no N2 de frente, marcado à mão)
+ ritmo CraftPix do Super Heroes. Lado: o monge olha pra ESQUERDA; espelha pra 'east',
gera, e espelha de volta depois."""
import json, os, sys, base64, io
sys.path.insert(0, "/Users/lucian/Projetos Rocksted/Super Heroes/teste_pecas")
import esqueleto_andar as E
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__))
E.CABECA = [0, -2, -1, 0, -2, -1]
E.CORPO = [0, -1, 0, 0, -1, 0]
esc = lambda l: [(round(x * 0.6), round(y * 0.6)) for x, y in l]
for d in E.MOVIMENTO:
    for parte in ("pe", "mao"):
        for lado in ("RIGHT", "LEFT"):
            E.MOVIMENTO[d][parte][lado] = esc(E.MOVIMENTO[d][parte][lado])

def juntas(im, direcao):
    x0, y0, x1, y1 = im.getbbox(); w, h = x1 - x0, y1 - y0; cx = (x0 + x1) / 2
    Y = lambda f: y0 + f * h
    if direcao in ("south", "north"):
        s = -1 if direcao == "south" else 1   # direita do personagem: esquerda da imagem de frente
        j = {"NOSE": (cx, Y(0.44)), "NECK": (cx, Y(0.53))}
        for nome, k in (("RIGHT", s), ("LEFT", -s)):
            j[nome + " EYE"] = (cx + k * 0.22 * w, Y(0.37))
            j[nome + " EAR"] = (cx + k * 0.33 * w, Y(0.37))
            j[nome + " SHOULDER"] = (cx + k * 0.28 * w, Y(0.58))
            j[nome + " ELBOW"] = (cx + k * 0.36 * w, Y(0.68))
            j[nome + " ARM"] = (cx + k * 0.40 * w, Y(0.78))
            j[nome + " HIP"] = (cx + k * 0.14 * w, Y(0.78))
            j[nome + " KNEE"] = (cx + k * 0.16 * w, Y(0.88))
            j[nome + " LEG"] = (cx + k * 0.18 * w, Y(0.96))
        return j
    # east (olhando pra direita)
    j = {"NOSE": (cx + 0.30 * w, Y(0.44)), "RIGHT EYE": (cx + 0.18 * w, Y(0.37)), "LEFT EYE": (cx + 0.24 * w, Y(0.37)),
         "RIGHT EAR": (cx - 0.08 * w, Y(0.38)), "LEFT EAR": (cx - 0.02 * w, Y(0.38)), "NECK": (cx, Y(0.53))}
    for nome, dx in (("RIGHT", -1), ("LEFT", 1)):
        j[nome + " SHOULDER"] = (cx + dx, Y(0.58)); j[nome + " ELBOW"] = (cx + dx, Y(0.68)); j[nome + " ARM"] = (cx + 0.1 * w + dx, Y(0.77))
        j[nome + " HIP"] = (cx + dx, Y(0.78)); j[nome + " KNEE"] = (cx + dx, Y(0.88)); j[nome + " LEG"] = (cx + dx, Y(0.96))
    return j

def b64(im):
    px = list(im.getdata())
    px = [p if p[3] == 255 else ((p[0], p[1], p[2], 255) if p[3] >= 128 else (0, 0, 0, 0)) for p in px]
    op = sorted(set(p for p in px if p[3] == 255)); idx = {c: i + 1 for i, c in enumerate(op)}
    q = Image.new("P", im.size); q.putdata([0 if c[3] == 0 else idx[c] for c in px]); fl = [0, 0, 0]
    for c in op: fl += list(c[:3])
    q.putpalette(fl); b = io.BytesIO(); q.save(b, format="PNG", optimize=True, transparency=0)
    return base64.b64encode(b.getvalue()).decode()

def main(nivel, face):
    direcao = {"down": "south", "up": "north", "side": "east"}[face]
    im = Image.open(os.path.join(AQUI, "parado_n%d_%s.png" % (nivel, face))).convert("RGBA")
    if face == "side": im = im.transpose(Image.FLIP_LEFT_RIGHT)
    j0 = juntas(im, direcao); w, h = im.size
    qs = [E.quadro(j0, i, direcao) for i in range(6)]
    r = lambda l: [{"label": k["label"], "x": round(k["x"], 3), "y": round(k["y"], 3), "z_index": k["z_index"]} for k in l]
    nome = "n%d_%s" % (nivel, face)
    json.dump({"first_frame_keypoints": r(E.para_json(j0, w, h, direcao)), "keypoints": [r(E.para_json(q, w, h, direcao)) for q in qs],
               "b64": b64(im), "direction": direcao}, open(os.path.join(AQUI, "sk_%s.json" % nome), "w"))
    fundo = Image.new("RGBA", im.size, (100, 107, 120, 255)); fundo.alpha_composite(im)
    return E.desenhar(fundo, j0, 5)

if __name__ == "__main__":
    tiles = [main(n, f) for n, f in ((2, "up"), (2, "side"), (3, "down"), (3, "up"), (3, "side"))]
    W = sum(t.width for t in tiles); H = max(t.height for t in tiles)
    c = Image.new("RGBA", (W, H)); x = 0
    for t in tiles: c.paste(t, (x, 0)); x += t.width
    c.save(os.path.join(AQUI, "sk_conferir.png")); print("ok")
