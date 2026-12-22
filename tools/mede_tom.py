#!/usr/bin/env python3
"""Mede o TOM de uma peca contra as torres em campo (docs/notas/torres__gamedesign_historico_2026-09-11.md secao 10).

luz    = luminancia media dos pixels opacos
laranja= fracao laranja/vermelho (hue < 40, sat > 0.3)
vivo   = fracao de "vermelho vivo" na madeira (hue <25 ou >340, sat > 0.35)

Alvo: luz 73, laranja 50%, vivo >= 50% (o n1 aprovado da base tem vivo 65%).
Uso: python3 tools/mede_tom.py <png> [<png> ...]
"""
import sys, colorsys
from PIL import Image

RAMPA = {(184,203,147),(140,192,82),(107,161,70),(83,138,60),(55,93,75),(41,77,42)}

for caminho in sys.argv[1:]:
    im = Image.open(caminho).convert('RGBA')
    px = [p for p in im.getdata() if p[3] > 128]
    if not px:
        print(f'{caminho}: vazio'); continue
    luz = sum(0.299*r + 0.587*g + 0.114*b for r, g, b, _ in px) / len(px)
    sat_soma = laranja = vivo = madeira = 0
    for r, g, b, _ in px:
        h, s, v = colorsys.rgb_to_hsv(r/255, g/255, b/255)
        hg = h * 360
        sat_soma += s
        if hg < 40 and s > 0.3:
            laranja += 1
        if (r, g, b) not in RAMPA:
            madeira += 1
            if (hg < 25 or hg > 340) and s > 0.35:
                vivo += 1
    print(f'{caminho}: luz {luz:.0f}  sat {sat_soma/len(px):.2f}  '
          f'laranja {100*laranja/len(px):.0f}%  vivo {100*vivo/max(madeira,1):.0f}%')
