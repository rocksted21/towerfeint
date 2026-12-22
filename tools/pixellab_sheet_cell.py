#!/usr/bin/env python3
"""pixellab_sheet_cell.py -- recorta UMA célula de uma folha de variantes do PixelLab.

O gerador de UI Elements do PixelLab não devolve uma imagem: devolve uma FOLHA
de 4x4 com 16 versões do mesmo prompt, pra você escolher. Uma folha de 256x256
são 16 células de 64x64 -- exatamente o tamanho que os botões do dock querem.
Este script tira a célula escolhida e salva sozinha, com o alfa intacto.

    python3 tools/pixellab_sheet_cell.py <folha.png> --linha 3 --coluna 3 \\
        --out ui/icones/botoes_ui/acao_interromper.png

Linha e coluna contam de 1, de cima pra esquerda -- a mesma numeração das
grades de conferência (L1 C1 ... L4 C4).

`--matiz` gira a cor de ACENTO da célula pra um tom novo, preservando
luminosidade e saturação de cada pixel. Serve pra quando a geração saiu na cor
errada (aconteceu com o PROFANAR: veio dourado em vez de roxo, o que o fazia
colidir com o CAPTURAR -- o defeito que a troca de ícone existia pra
resolver). Só mexe em pixel COLORIDO: pedra, osso e aço têm saturação baixa e
passam intactos, então o material continua o mesmo e só a magia muda de cor.
Regerar no PixelLab com a cor certa continua sendo melhor -- isto é o conserto
de dez segundos.
"""
from __future__ import annotations

import argparse
import colorsys
from pathlib import Path

from PIL import Image

## Abaixo disto o pixel é considerado NEUTRO (pedra/osso/aço/sombra) e o giro
## de matiz não o toca. Mesmo limiar de tools/palette/build_icon_palette.py.
NEUTRAL_SATURATION = 0.22


def shift_hue(img: Image.Image, hex_target: str) -> Image.Image:
    target = hex_target.lstrip("#")
    tr, tg, tb = (int(target[i : i + 2], 16) / 255.0 for i in (0, 2, 4))
    target_hue, _, _ = colorsys.rgb_to_hls(tr, tg, tb)

    out = img.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            _, light, sat = colorsys.rgb_to_hls(r / 255.0, g / 255.0, b / 255.0)
            if sat <= NEUTRAL_SATURATION:
                continue
            nr, ng, nb = colorsys.hls_to_rgb(target_hue, light, sat)
            px[x, y] = (round(nr * 255), round(ng * 255), round(nb * 255), a)
    return out


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folha", type=Path)
    ap.add_argument("--linha", type=int, required=True, help="1 a 4, de cima pra baixo")
    ap.add_argument("--coluna", type=int, required=True, help="1 a 4, da esquerda pra direita")
    ap.add_argument("--grade", type=int, default=4, help="quantas células por lado (padrão 4)")
    ap.add_argument("--matiz", default=None, help="hex da cor de acento nova, ex.: BF6EFF")
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args(argv)

    sheet = Image.open(args.folha).convert("RGBA")
    if sheet.width % args.grade or sheet.height % args.grade:
        print(f"aviso: {sheet.size} não divide certo por {args.grade}")
    cw, ch = sheet.width // args.grade, sheet.height // args.grade
    if not (1 <= args.linha <= args.grade and 1 <= args.coluna <= args.grade):
        raise SystemExit(f"linha/coluna fora da grade 1..{args.grade}")

    x, y = (args.coluna - 1) * cw, (args.linha - 1) * ch
    cell = sheet.crop((x, y, x + cw, y + ch))
    if args.matiz:
        cell = shift_hue(cell, args.matiz)

    args.out.parent.mkdir(parents=True, exist_ok=True)
    cell.save(args.out)
    print(f"{args.out}  ({cw}x{ch}, L{args.linha} C{args.coluna}" + (f", matiz -> #{args.matiz.lstrip('#')}" if args.matiz else "") + ")")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
