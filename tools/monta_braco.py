#!/usr/bin/env python3
"""Monta as folhas PARADO e ATAQUE do braco da torre de ALCANCE do Slime.

O braco é desenhado por CODIGO, nao gerado: a haste é uma linha do pivo ate o
balde e o balde é um recorte da propria arte, movido pelo arco. Duas tentativas
com `animate_image` apagaram os bracos no meio do ciclo — ver
docs/notas/torres__slime_alcance.md secao 4.

Uso: python3 tools/monta_braco.py
"""
import math, sys
from PIL import Image, ImageDraw

RAMPA = {(184,203,147),(140,192,82),(107,161,70),(83,138,60),(55,93,75),(41,77,42)}
PRETO = (17,13,13,255)
HASTE = (93,72,61,255)
CAIXA = 64

# por nivel: arte, corte da faixa dos bracos, x do tronco, pivos, recorte do
# balde (x0,x1,y0,y1), ancora dentro do recorte, vetor pivo->balde em repouso
NIVEIS = {
    1: dict(arte="r0.png",       corte=14, meio=(22,37), piv=((21,13),(38,13)),
            balde=(2,11,3,14),  anc=(4,5), v0=(-15.0,-5.0)),
    2: dict(arte="rec_n2.png",   corte=17, meio=(19,34), piv=((19,16),(34,16)),
            balde=(0,9,6,17),   anc=(3,5), v0=(-16.0,-5.0)),
    3: dict(arte="rec_n3a.png",  corte=18, meio=(19,44), piv=((19,17),(44,17)),
            balde=(4,13,7,18),  anc=(4,4), v0=(-12.0,-5.0)),
}
# desce = negativo (impulso), sobe = positivo; o True esvazia o balde
ATAQUE = [(0,False),(-12,False),(-22,False),(-28,False),(-10,False),
          (18,False),(42,True),(34,True),(14,True),(3,True)]
PARADO = [(0,False),(-3,False),(0,False),(3,False)]


def monta(cfg, passos, base_dir):
    src = Image.open(base_dir + cfg["arte"]).convert("RGBA")
    W, H = src.size
    sp = src.load()
    corte, (me, md) = cfg["corte"], cfg["meio"]

    corpo = Image.new("RGBA", (W, H), (0,0,0,0)); cp = corpo.load()
    for y in range(H):
        for x in range(W):
            if sp[x,y][3] < 128:
                continue
            if y >= corte or me <= x <= md:
                cp[x,y] = sp[x,y]

    x0,x1,y0,y1 = cfg["balde"]
    balde_e = src.crop((x0,y0,x1,y1))
    balde_d = balde_e.transpose(Image.FLIP_LEFT_RIGHT)
    anc = cfg["anc"]
    ancd = (balde_e.width - 1 - anc[0], anc[1])

    def vazio(b):
        o = b.copy(); p = o.load()
        for y in range(o.height):
            for x in range(o.width):
                if p[x,y][3] > 128 and p[x,y][:3] in RAMPA:
                    p[x,y] = (0,0,0,0)
        return o

    quadros = []
    for ang, solta in passos:
        q = Image.new("RGBA", (W, H), (0,0,0,0))
        for piv, balde, a, ancora in ((cfg["piv"][0], balde_e,  ang, anc),
                                      (cfg["piv"][1], balde_d, -ang, ancd)):
            dx, dy = cfg["v0"]
            if piv is cfg["piv"][1]:
                dx = -dx
            ra = math.radians(a)
            fx = piv[0] + dx*math.cos(ra) - dy*math.sin(ra)
            fy = piv[1] + dx*math.sin(ra) + dy*math.cos(ra)
            d = ImageDraw.Draw(q)
            d.line([piv, (round(fx), round(fy))], fill=HASTE, width=2)
            d.line([(piv[0], piv[1]+1), (round(fx), round(fy)+1)], fill=PRETO, width=1)
            q.alpha_composite(vazio(balde) if solta else balde,
                              (int(round(fx))-ancora[0], int(round(fy))-ancora[1]))
        q.alpha_composite(corpo)
        c = Image.new("RGBA", (CAIXA, CAIXA), (0,0,0,0))
        c.alpha_composite(q, ((CAIXA-W)//2, CAIXA-H))
        quadros.append(c)
    return quadros


def folha(quadros, caminho):
    f = Image.new("RGBA", (CAIXA*len(quadros), CAIXA), (0,0,0,0))
    for i, q in enumerate(quadros):
        f.alpha_composite(q, (i*CAIXA, 0))
    f.save(caminho)
    return f


if __name__ == "__main__":
    base_dir = sys.argv[1] if len(sys.argv) > 1 else "./"
    for nivel, cfg in NIVEIS.items():
        d = "tilesets/torres_recorte/Torre_Slime_Alcance_Nivel%d/" % nivel
        p = monta(cfg, PARADO, base_dir); folha(p, d + "parado_n%d.png" % nivel)
        a = monta(cfg, ATAQUE, base_dir); folha(a, d + "ataque_n%d.png" % nivel)
        print("n%d: parado %d quadros, ataque %d quadros" % (nivel, len(p), len(a)))
