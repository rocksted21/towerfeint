#!/usr/bin/env python3
"""Monta a PALETA FORCADA que o PixelLab usa pra gerar torre de um heroi.

O problema que isto resolve (2026-09-12): forcar `paletas/<heroi>.gpl` inteiro
num objeto de madeira pinta a MADEIRA de verde — aquele .gpl e a paleta da
CRIATURA (so a rampa de gosma + azul escuro), nao a do mundo. O resultado
ficava todo teal e ilegivel.

A receita que o usuario aprovou:
  - a COR DO HEROI vem do .gpl dele (so as familias de rampa, nao os escuros)
  - MADEIRA, PEDRA e FERRO vem das torres que JA estao no jogo (vampiro,
    infernal, orc) — assim a torre nova nasce com os neutros do mundo

Uso:
    python3 tools/palette/paleta_torre.py slime paletas/torre_slime_pixellab.png

Depois e so passar o PNG gerado em `color_image_base64` na chamada do PixelLab.
Ver docs/notas/torres__gamedesign_historico_2026-09-11.md secao 4.6.
"""
import base64, glob, io, re, sys, colorsys
from PIL import Image

FAMILIAS_DE_RAMPA = ("familia2", "familia3", "familia4", "familia5")
TORRES_DO_MUNDO = [
    "Torre_Vampire_MeleeEspecial_Nivel1", "Torre_Infernal_MeleeBase_Nivel1",
    "Torre_Orc_Especial_Nivel1", "Torre_Vampire_MeleeBase_Nivel1",
    "Torre_Infernal_Alcance_Nivel1",
]

def cor_do_heroi(gpl, maximo=14):
    cores = []
    for linha in open(gpl):
        m = re.match(r"\s*(\d+)\s+(\d+)\s+(\d+)\s+(familia\d)", linha)
        if m and m.group(4) in FAMILIAS_DE_RAMPA:
            cores.append(tuple(int(x) for x in m.groups()[:3]))
    return cores[::2][:maximo]

def neutros_do_mundo(maximo=16):
    conta = {}
    for pasta in TORRES_DO_MUNDO:
        for p in glob.glob(f"tilesets/torres_recorte/{pasta}/*.png"):
            im = Image.open(p).convert("RGBA"); px = im.load()
            for y in range(im.height):
                for x in range(im.width):
                    r, g, b, a = px[x, y]
                    if a <= 60:
                        continue
                    h, s, _ = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
                    if h * 360 < 70 or h * 360 > 300 or s < 0.18:
                        conta[(r, g, b)] = conta.get((r, g, b), 0) + 1
    return [c for c, _ in sorted(conta.items(), key=lambda kv: -kv[1])[:maximo]]

def main():
    heroi = sys.argv[1] if len(sys.argv) > 1 else "slime"
    saida = sys.argv[2] if len(sys.argv) > 2 else f"paletas/torre_{heroi}_pixellab.png"
    cores = cor_do_heroi(f"paletas/{heroi}.gpl") + neutros_do_mundo()
    pal = Image.new("RGB", (len(cores), 1))
    for i, c in enumerate(cores):
        pal.putpixel((i, 0), c)
    pal.save(saida)
    buf = io.BytesIO(); pal.save(buf, "PNG", optimize=True)
    print(f"{saida}  —  {len(cores)} cores")
    print("color_image_base64:")
    print(base64.b64encode(buf.getvalue()).decode())

if __name__ == "__main__":
    main()
