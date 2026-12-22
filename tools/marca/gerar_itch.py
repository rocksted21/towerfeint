#!/usr/bin/env python3
"""Capa da pagina do itch.io (630x500), montada com a arte real do jogo.

    python3 tools/marca/gerar_itch.py

Saida: itch/cover_630x500.png e itch/cover_mini_315x250.png
Cores e regras da assinatura do estudio: docs/GAMEDESIGN_marca.md
"""
import os
from PIL import Image, ImageDraw, ImageFont

RAIZ   = os.path.join(os.path.dirname(__file__), "..", "..")
FONTE  = os.path.join(RAIZ, "ui", "fonts", "PressStart2P-Regular.ttf")
LOCKUP = os.path.join(RAIZ, "marca", "lockup_h.png")

NOITE   = (11, 7, 22)        # fundo do menu do jogo
LILAS   = (201, 168, 255)    # UIKit.TINT_IDLE
AZUL    = (84, 201, 255)     # UIKit.TINT_SELECTED
MUTED   = (138, 124, 168)
OSSO    = (223, 242, 255)    # a marca em uma cor so, ver doc secao 4.5

# frame de frente de cada heroi: (arquivo, colunas da folha, escala)
HEROIS = [
    ("scenes/herois/Orc/spritesnovos/idle_down.gif", 1, 2),
    ("scenes/herois/Infernal/sprites/infernal_idle.png", 8, 2),
    ("scenes/herois/Vampire/sprites/vampire_idle.png", 8, 2),
    ("scenes/herois/slime/sprites/slime_idle.png", 8, 2),
]

def primeiro_frame(rel, colunas, escala):
    im = Image.open(os.path.join(RAIZ, rel))
    im.seek(0) if getattr(im, "is_animated", False) else None
    im = im.convert("RGBA")
    w, h = im.size
    if colunas > 1:
        fw = w // colunas
        im = im.crop((0, 0, fw, h // 3))
    return im.resize((im.width * escala, im.height * escala), Image.NEAREST)

def texto(d, xy, txt, size, cor, centro=True, sombra=4):
    f = ImageFont.truetype(FONTE, size)
    x, y = xy
    l, t, r, b = d.textbbox((0, 0), txt, font=f)
    if centro:
        x -= (r - l) / 2 + l
    if sombra:
        d.text((x + sombra, y + sombra), txt, font=f, fill=(0, 0, 0, 200))
    d.text((x, y), txt, font=f, fill=cor)
    return r - l

def marca_mono(altura_escala):
    m = Image.open(LOCKUP).convert("RGBA")
    # o lockup sai em escala 16; volta pro bitmap e sobe na escala pedida
    base = m.resize((m.width // 16, m.height // 16), Image.NEAREST)
    px = base.load()
    for y in range(base.height):
        for x in range(base.width):
            if px[x, y][3]:
                px[x, y] = OSSO + (235,)
    return base.resize((base.width * altura_escala, base.height * altura_escala), Image.NEAREST)

def capa():
    W, H = 630, 500
    img = Image.new("RGBA", (W, H), NOITE + (255,))
    d = ImageDraw.Draw(img)

    # halo frio atras do time, em vez de gradiente chapado
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    for i in range(46, 0, -1):
        a = int(38 * (i / 46) ** 2.4)
        hd.ellipse((W/2 - i*9, 300 - i*3.4, W/2 + i*9, 300 + i*3.4), fill=(76, 52, 138, a))
    img.alpha_composite(halo)

    # titulo: mesma divisao de cor do GameLogo dentro do jogo
    texto(d, (W/2, 44), "TOWER", 62, LILAS)
    texto(d, (W/2, 116), "FEINT", 62, AZUL)
    texto(d, (W/2, 196), "TOWER DEFENSE PvP 1x1", 14, MUTED, sombra=2)

    # o elenco, apoiado na mesma linha de chao
    frames = [primeiro_frame(*h) for h in HEROIS]
    chao, vao = 392, 8
    largura = sum(f.width for f in frames) + vao * (len(frames) - 1)
    x = (W - largura) // 2
    for f in frames:
        img.alpha_composite(f, (x, chao - f.height))
        x += f.width + vao

    d.line((70, chao + 6, W - 70, chao + 6), fill=(58, 44, 92, 255), width=2)

    selo = marca_mono(2)
    img.alpha_composite(selo, ((W - selo.width) // 2, H - selo.height - 34))

    saida = os.path.join(RAIZ, "itch")
    os.makedirs(saida, exist_ok=True)
    img.convert("RGB").save(os.path.join(saida, "cover_630x500.png"))
    img.convert("RGB").resize((315, 250), Image.LANCZOS).save(os.path.join(saida, "cover_mini_315x250.png"))
    print("itch/cover_630x500.png")
    print("itch/cover_mini_315x250.png  (so pra conferir como fica pequena na vitrine)")

if __name__ == "__main__":
    capa()
