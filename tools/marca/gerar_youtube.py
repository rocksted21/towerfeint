#!/usr/bin/env python3
"""Artes 16:9 da marca BAIT GAMES pro YouTube.

    python3 tools/marca/gerar_youtube.py

Saida:
  marca/youtube_simples_1920x1080.png        miniatura/capa, so a marca
  marca/youtube_elenco_1920x1080.png         miniatura/capa, com os herois
  marca/youtube_banner_2560x1440.png         arte do canal, so a marca
  marca/youtube_banner_elenco_2560x1440.png  arte do canal, com o elenco

Pecas comuns em _arte.py. Regras da marca: docs/GAMEDESIGN_marca.md
"""
import os
from PIL import Image, ImageDraw
from _arte import (RAIZ, ISCA, NOITE, lockup, halo, vinheta, sombra,
                   recorte, escala_cabivel)

CAPA = (1920, 1080)

## Arte do canal: o YouTube pede 2560x1440, mas cada aparelho corta uma faixa
## diferente do meio. Nada que precise ser lido pode sair da menor delas.
BANNER = (2560, 1440)
SEGURO_CELULAR = (1546, 423)     # "visivel em todos os dispositivos"
SEGURO_DESKTOP = (2560, 423)     # "visivel em computadores"

HEROIS = [
    ("scenes/herois/Orc/spritesnovos/idle_down.gif", 1),
    ("scenes/herois/Infernal/sprites/infernal_idle.png", 8),
    ("scenes/herois/Vampire/sprites/vampire_idle.png", 8),
    ("scenes/herois/slime/sprites/slime_idle.png", 8),
]

def fundo(tam):
    return Image.new("RGBA", tam, NOITE + (255,))

def grade(tam, passo=60, alpha=12, ate=0.72):
    """Colunas finas sumindo pra cima: o tabuleiro, sem virar papel quadriculado."""
    W, H = tam
    cam = Image.new("RGBA", tam, (0, 0, 0, 0))
    d = ImageDraw.Draw(cam)
    topo = int(H * (1 - ate))
    for x in range(0, W, passo):
        d.line((x, topo, x, H), fill=(120, 96, 190, alpha), width=2)
    for y in range(topo, H, passo):
        t = (y - topo) / (H * ate)
        d.line((0, y, W, y), fill=(120, 96, 190, int(alpha * (0.25 + t))), width=2)
    return cam

def poe_no_chao(img, f, x, chao):
    s = sombra(int(f.width * 0.70), 26, 150, desfoque=12)
    img.alpha_composite(s, (x + (f.width - s.width) // 2, chao - 34))
    img.alpha_composite(f, (x, chao - f.height))

# ---------------------------------------------------------------- capa 16:9

def capa_simples():
    W, H = CAPA
    img = fundo(CAPA)
    img.alpha_composite(halo(CAPA, ISCA, (W/2, H/2), (W*0.34, H*0.34), forca=52, desfoque=140))
    m = lockup(11)
    img.alpha_composite(m, ((W - m.width) // 2, (H - m.height) // 2 - 18))
    img.alpha_composite(vinheta(CAPA, 130))
    return img

def capa_elenco():
    W, H = CAPA
    img = fundo(CAPA)
    img.alpha_composite(grade(CAPA))
    img.alpha_composite(halo(CAPA, (104, 72, 196), (W/2, H*0.74), (W*0.46, H*0.30), forca=165, desfoque=110))
    img.alpha_composite(halo(CAPA, ISCA, (W/2, H*0.255), (W*0.34, H*0.13), forca=54, desfoque=130))

    recortes = [recorte(rel, col) for rel, col in HEROIS]
    vao = 60
    esc = escala_cabivel(recortes, vao // 8, int(W * 0.84), int(H * 0.54))
    frames = [r.resize((r.width * esc, r.height * esc), Image.NEAREST) for r in recortes]
    largura = sum(f.width for f in frames) + vao * (len(frames) - 1)
    x = (W - largura) // 2
    chao = int(H * 0.92)
    for f in frames:
        poe_no_chao(img, f, x, chao)
        x += f.width + vao

    ImageDraw.Draw(img).line((140, chao + 4, W - 140, chao + 4), fill=(126, 100, 196, 105), width=3)
    m = lockup(10)
    img.alpha_composite(m, ((W - m.width) // 2, int(H * 0.19)))
    img.alpha_composite(vinheta(CAPA, 165))
    return img

# ------------------------------------------------------- arte do canal 16:9

def banner(com_elenco=False):
    W, H = BANNER
    img = fundo(BANNER)
    img.alpha_composite(halo(BANNER, (104, 72, 196), (W/2, H/2), (W*0.30, H*0.34), forca=120, desfoque=140))
    img.alpha_composite(halo(BANNER, ISCA, (W/2, H/2), (W*0.18, H*0.16), forca=54, desfoque=140))
    faixa_topo = (H - SEGURO_CELULAR[1]) // 2

    if com_elenco:
        ## O elenco fica FORA da faixa do celular: quem abre no computador ou
        ## na TV ganha os herois, quem abre no celular ve a marca limpa e nada
        ## cortado. Eles se sobrepoem de proposito — enfileirados na sobra
        ## estreita da beirada, os quatro virariam formiga.
        SOBREPOR = 0.44
        recortes = [recorte(rel, col) for rel, col in HEROIS]
        margem = 60
        util = (W - SEGURO_CELULAR[0]) / 2 - margem
        alto = max(r.height for r in recortes)

        def cabe(par):
            largura = par[0].width + par[1].width * (1 - SOBREPOR)
            return min(int(util // largura), int(SEGURO_CELULAR[1] * 0.92 // alto))

        esc = max(1, min(cabe(recortes[:2]), cabe(recortes[2:])))
        f = [r.resize((r.width * esc, r.height * esc), Image.NEAREST) for r in recortes]
        chao = faixa_topo + SEGURO_CELULAR[1] - 14

        poe_no_chao(img, f[1], margem + int(f[0].width * (1 - SOBREPOR)), chao)
        poe_no_chao(img, f[0], margem, chao)
        x_frente = int(W - margem - f[3].width)
        poe_no_chao(img, f[2], x_frente - int(f[2].width * (1 - SOBREPOR)), chao)
        poe_no_chao(img, f[3], x_frente, chao)

    m = lockup(10)                     # 1100x160, dentro dos 1546 seguros
    img.alpha_composite(m, ((W - m.width) // 2, (H - m.height) // 2))
    img.alpha_composite(vinheta(BANNER, 150))
    return img

if __name__ == "__main__":
    saida = os.path.join(RAIZ, "marca")
    def salva(img, nome):
        img.convert("RGB").save(os.path.join(saida, nome))
        print("marca/" + nome)
    salva(capa_simples(), "youtube_simples_1920x1080.png")
    salva(capa_elenco(),  "youtube_elenco_1920x1080.png")
    salva(banner(),       "youtube_banner_2560x1440.png")
    salva(banner(True),   "youtube_banner_elenco_2560x1440.png")
