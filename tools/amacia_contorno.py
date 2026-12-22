#!/usr/bin/env python3
"""CLI: troca o contorno PRETO do PixelLab por sombra do vizinho (traço CraftPix).

    python3 tools/amacia_contorno.py entrada.png saida.png [--limiar 40] [--escuro 0.55]

POR QUE (2026-09-22, queixa do usuário: "o PixelLab faz um contorno preto forte
e distoa das tropas, que são 100% CraftPix e o contorno é suave, não é preto").
O CraftPix contorna cada área com um tom mais escuro do PRÓPRIO preenchimento.
Aqui todo pixel quase-preto (soma RGB abaixo de `limiar`) vira a cor média dos
vizinhos que NÃO são contorno, escurecida por `escuro`. Pixel preto sem vizinho
colorido (canto isolado) fica como está. Funciona em folha inteira.
"""
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


def amacia(im: Image.Image, limiar: int = 40, escuro: float = 0.55) -> Image.Image:
    im = im.convert("RGBA")
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()

    def eh_contorno(p):
        return p[3] > 0 and (p[0] + p[1] + p[2]) < limiar

    for y in range(h):
        for x in range(w):
            p = src[x, y]
            if not eh_contorno(p):
                continue
            soma = [0, 0, 0]
            n = 0
            # raio 2: no primeiro anel muitas vezes só há outro pixel de contorno
            for dy in (-2, -1, 0, 1, 2):
                for dx in (-2, -1, 0, 1, 2):
                    if dx == 0 and dy == 0:
                        continue
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h:
                        q = src[nx, ny]
                        if q[3] > 0 and not eh_contorno(q):
                            peso = 2 if abs(dx) <= 1 and abs(dy) <= 1 else 1
                            soma[0] += q[0] * peso
                            soma[1] += q[1] * peso
                            soma[2] += q[2] * peso
                            n += peso
            if n == 0:
                continue
            dst[x, y] = (int(soma[0] / n * escuro), int(soma[1] / n * escuro), int(soma[2] / n * escuro), p[3])
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("entrada")
    ap.add_argument("saida")
    ap.add_argument("--limiar", type=int, default=40)
    ap.add_argument("--escuro", type=float, default=0.55)
    a = ap.parse_args()
    amacia(Image.open(a.entrada), a.limiar, a.escuro).save(a.saida)
    print("ok", Path(a.saida))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
