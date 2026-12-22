#!/usr/bin/env python3
"""Foto de perfil da BAIT GAMES (1080x1080, recortada em circulo pelo Insta).

    python3 tools/marca/gerar_perfil.py

Saida:
  marca/perfil_simples_1080.png     so a mordida
  marca/perfil_halo_1080.png        a mordida com luz e anel de mira

So o SIMBOLO: no feed o avatar aparece com ~110px e nos comentarios com ~38,
onde qualquer palavra vira borrao. A versao com a palavra e o lockup deitado,
que e pra capa e nao pra avatar.

Pecas comuns em _arte.py. Regras da marca: docs/GAMEDESIGN_marca.md
"""
import os
from PIL import Image, ImageDraw, ImageFilter
from _arte import RAIZ, ISCA, POLPA, NOITE, icone, halo, vinheta

L = 1080
TAM = (L, L)
CENTRO = (L / 2, L / 2)

## O Insta corta em circulo: nada de importante pode passar deste raio.
RAIO_SEGURO = L * 0.46

## O bitmap tem as migalhas soltas na direita, entao a CAIXA do simbolo e mais
## larga que o disco: centralizar pela caixa joga o disco pra esquerda. Uma
## celula de correcao devolve o peso visual ao meio.
def _centraliza(img, peca, celula=0, desloca_y=0):
    x = (L - peca.width) // 2 + celula
    img.alpha_composite(peca, (x, (L - peca.height) // 2 + desloca_y))

def simples():
    img = Image.new("RGBA", TAM, NOITE + (255,))
    img.alpha_composite(halo(TAM, ISCA, CENTRO, (L*0.40, L*0.40), forca=44, desfoque=120))
    _centraliza(img, icone(52), celula=52)   # 16px -> 832px, sobra margem no circulo
    img.alpha_composite(vinheta(TAM, 95, folga=(0.02, 0.02)))
    return img

def halo_completo():
    img = Image.new("RGBA", TAM, NOITE + (255,))
    img.alpha_composite(halo(TAM, (96, 66, 184), CENTRO, (L*0.46, L*0.46), forca=120, desfoque=120))
    img.alpha_composite(halo(TAM, POLPA, (L*0.60, L/2), (L*0.20, L*0.20), forca=70, desfoque=110))

    ## Anel de mira: continuo por fora, picotado por dentro. Fica dentro do
    ## raio seguro pra nao ser comido pelo recorte circular do Insta.
    anel = Image.new("RGBA", TAM, (0, 0, 0, 0))
    d = ImageDraw.Draw(anel)
    r1 = RAIO_SEGURO
    d.ellipse((L/2-r1, L/2-r1, L/2+r1, L/2+r1), outline=ISCA + (70,), width=4)
    r2 = RAIO_SEGURO - 34
    for i in range(0, 360, 30):
        d.arc((L/2-r2, L/2-r2, L/2+r2, L/2+r2), i, i + 16, fill=POLPA + (120,), width=6)
    img.alpha_composite(anel)

    ## Brilho: o proprio simbolo borrado por baixo dele mesmo.
    marca = icone(44)
    brilho = marca.filter(ImageFilter.GaussianBlur(26))
    brilho.putalpha(brilho.getchannel("A").point(lambda v: int(v * 0.55)))
    _centraliza(img, brilho, celula=44)
    _centraliza(img, marca, celula=44)

    img.alpha_composite(vinheta(TAM, 150, folga=(0.02, 0.02)))
    return img

if __name__ == "__main__":
    saida = os.path.join(RAIZ, "marca")
    simples().convert("RGB").save(os.path.join(saida, "perfil_simples_1080.png"))
    halo_completo().convert("RGB").save(os.path.join(saida, "perfil_halo_1080.png"))
    print("marca/perfil_simples_1080.png")
    print("marca/perfil_halo_1080.png")
