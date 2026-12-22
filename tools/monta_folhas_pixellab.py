#!/usr/bin/env python3
"""Monta folhas de tropa a partir dos quadros crus do PixelLab, sem cortar nada.

    python3 tools/monta_folhas_pixellab.py <pasta_crua> <pasta_saida> <Prefixo> [--sombra arq.png]

A ARMADILHA QUE ISTO RESOLVE (2026-09-22, ele: "tudo bugada as animações, um
monte de attack cortado, o monge nv3 com a cabeça cortada"):

`animate_character` v3 devolve o ataque numa TELA MAIOR que a do personagem
(32 -> 40, 40 -> 52, 48 -> 64). A montagem antiga colava todo quadro numa
célula do tamanho do personagem: o que passava invadia o quadro vizinho da
folha, e o que passava da borda direita/de baixo era cortado.

Aqui a célula é o MAIOR quadro do conjunto, todo quadro entra CENTRADO (o
PixelLab mantém o personagem no centro da tela, então centrar preserva o
alinhamento entre telas de tamanhos diferentes) e a folha inteira desce/sobe
de uma vez pra o PÉ ficar sempre `PE_ABAIXO_DO_CENTRO` px abaixo do centro da
célula — que é o que o nó AnimatedSprite2D (um só, centrado, compartilhado
pelos 3 níveis) espera.

Nomes crus esperados: `<anim>_<south|north|west>_<i>.png`.
Saída: `<Prefixo>_<Anim>_<front|back|left>-Sheet.png`.
"""
from __future__ import annotations

import argparse
import os

from PIL import Image

PE_ABAIXO_DO_CENTRO = 15
DIRS = {"south": "front", "north": "back", "west": "left"}
# anim cru -> anim da folha; o 1º quadro do v3 é a REFERÊNCIA (pose parada),
# então o ataque começa no 1.
ANIMS = {"idle": ("Idle", False), "walk": ("Walk", False),
         "soco": ("Soco", True), "gigante": ("SocoGigante", True),
         "attack": ("Attack", True)}


def _quadros(cru: str, anim: str, d: str) -> list[Image.Image]:
    out = []
    i = 0
    while True:
        caminho = os.path.join(cru, "%s_%s_%d.png" % (anim, d, i))
        if not os.path.exists(caminho):
            break
        out.append(Image.open(caminho).convert("RGBA"))
        i += 1
    return out


def monta(cru: str, saida: str, prefixo: str, sombra_png: str = "") -> None:
    tudo: dict[tuple[str, str], list[Image.Image]] = {}
    for anim in ANIMS:
        for d in DIRS:
            fr = _quadros(cru, anim, d)
            if fr:
                tudo[(anim, d)] = fr
    if not tudo:
        raise SystemExit("nenhum quadro cru em %s" % cru)
    cell = max(max(im.width, im.height) for fr in tudo.values() for im in fr)

    # o pé do IDLE de frente manda no deslocamento de todos
    base = tudo.get(("idle", "south")) or next(iter(tudo.values()))
    ref = base[0]

    def _dy(c: int) -> int:
        pe = (c - ref.height) // 2 + (ref.getbbox() or (0, 0, 0, ref.height))[3]
        return (c // 2 + PE_ABAIXO_DO_CENTRO) - pe

    # A célula cresce até NINGUÉM ser cortado depois do deslocamento — um quadro
    # cuja arte já encostava embaixo (o cajado do Padre N3) sairia pela borda
    # com dy negativo. Cresce em par pra o conteúdo seguir centrado.
    dy = _dy(cell)
    for _ in range(12):
        falta = 0
        for fr in tudo.values():
            for im in fr:
                bb = im.getbbox()
                if bb is None:
                    continue
                topo = (cell - im.height) // 2 + dy + bb[1]
                fundo = (cell - im.height) // 2 + dy + bb[3]
                falta = max(falta, -topo, fundo - cell)
        if falta <= 0:
            break
        cell += 2 * falta
        dy = _dy(cell)

    sombra = Image.open(sombra_png).convert("RGBA") if sombra_png and os.path.exists(sombra_png) else None
    os.makedirs(saida, exist_ok=True)
    for (anim, d), fr in sorted(tudo.items()):
        nome, pula_ref = ANIMS[anim]
        quadros = fr[1:] if pula_ref and len(fr) > 1 else fr
        folha = Image.new("RGBA", (cell * len(quadros), cell), (0, 0, 0, 0))
        for i, im in enumerate(quadros):
            célula = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
            if sombra is not None:
                célula.paste(sombra, ((cell - sombra.width) // 2, (cell - sombra.height) // 2 + dy), sombra)
            célula.paste(im, ((cell - im.width) // 2, (cell - im.height) // 2 + dy), im)
            folha.paste(célula, (i * cell, 0))
        arq = os.path.join(saida, "%s_%s_%s-Sheet.png" % (prefixo, nome, DIRS[d]))
        folha.save(arq)
        print("  %-34s %dx%d  %d quadros" % (os.path.basename(arq), cell, cell, len(quadros)))
    print("célula %d, deslocamento vertical %d" % (cell, dy))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("cru")
    ap.add_argument("saida")
    ap.add_argument("prefixo")
    ap.add_argument("--sombra", default="")
    a = ap.parse_args()
    monta(a.cru, a.saida, a.prefixo, a.sombra)


if __name__ == "__main__":
    main()
