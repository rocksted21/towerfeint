#!/usr/bin/env python3
"""Amplia um recorte de uma folha com grade e rotulo de coluna/linha.

Serve pra LER o bloco de autotile com o olho e transcrever a mascara na mao.
Nao deduz nada: e so uma lupa com regua.

    python3 tools/tileset/label_sheet.py Water_coasts.png 1 8 0 14 /tmp/bloco.png [zoom]
                                         folha         r0 nr c0 nc saida

O primeiro argumento pode ser um caminho relativo a tilesets/ (pra alcancar
outro pack) ou so o nome da folha, que ai vale a pasta do Forest.
"""
import os
import sys

from PIL import Image, ImageDraw

TILE = 16
ZOOM = 9          # padrao; da pra passar outro como 7o argumento
PAD = 22          # faixa das reguas, em pixel de tela
GRID = (255, 0, 128, 190)


def render(path, r0, nrows, c0, ncols, out):
    sheet = Image.open(path).convert("RGBA")
    crop = sheet.crop((c0 * TILE, r0 * TILE, (c0 + ncols) * TILE, (r0 + nrows) * TILE))
    crop = crop.resize((crop.width * ZOOM, crop.height * ZOOM), Image.NEAREST)

    canvas = Image.new("RGBA", (crop.width + PAD, crop.height + PAD), (24, 24, 32, 255))
    canvas.paste(crop, (PAD, PAD), crop)
    draw = ImageDraw.Draw(canvas)
    step = TILE * ZOOM
    for i in range(ncols + 1):
        x = PAD + i * step
        draw.line([(x, PAD), (x, canvas.height)], fill=GRID)
        if i < ncols:
            draw.text((x + step // 2 - 4, 6), str(c0 + i), fill=(255, 255, 255))
    for j in range(nrows + 1):
        y = PAD + j * step
        draw.line([(PAD, y), (canvas.width, y)], fill=GRID)
        if j < nrows:
            draw.text((4, y + step // 2 - 4), str(r0 + j), fill=(255, 255, 255))
    canvas.save(out)
    print(f"{out}  {ncols}x{nrows} tiles  (col {c0}..{c0+ncols-1}, linha {r0}..{r0+nrows-1})")


if __name__ == "__main__":
    f, r0, nr, c0, nc, out = sys.argv[1:7]
    if len(sys.argv) > 7:
        ZOOM = int(sys.argv[7])
    sets = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tilesets")
    path = os.path.join(sets, f)
    if not os.path.exists(path):
        path = os.path.join(sets, "forest-top-down-tileset-pixel-art/Tiled_files", f)
    render(path, int(r0), int(nr), int(c0), int(nc), out)
