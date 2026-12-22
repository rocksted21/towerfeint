#!/usr/bin/env python3
"""Monta a Torre_Orc_MeleeBase "Porrada" (2026-09-17): torre-torreão com cara
de orc na janela, PixelLab v3 "Orc Porrada Escudo N1/N2/N3" (6456e23b…,
f7ebfd59…, 0b2913db…), escudo do nível DESENHADO na mão esquerda (do
observador). Substituiu o Totem na cena principal; o Totem virou
scenes/torres/skins/orc/base/totem/.

    python3 tools/monta_torre_orc_porrada.py <pasta_montagem> <nivel>

<pasta_montagem> = 0..8 idle + 9..N ataque sul (16 cores), e subpastas
up/ left/ right/ (0..8) — right = west espelhado (feito na hora de organizar).
Reusa tudo do montador do Totem (tools/monta_torre_orc_base.py): mesma cena,
mesmos marcadores Shield/Armor, mesmo pé. Só muda:
- `carrega` aceita ataque com menos de 9 quadros (N3 sul perdeu o quadro 6,
  um borrão branco do v3);
- `maos` é medido em pixel da TELA da animação (centro do escudo no idle 0),
  não a olho no Inspector.
ver docs/GAMEDESIGN_torres.md §6
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import monta_torre_orc_base as base
import monta_torre_orc_elite as elite

# centro do escudo no quadro 0 do idle, em pixel da tela da animação
# (68x68 nos N1/N2, 84x84 no N3 — medido na grade de 4 px, 2026-09-17)
ESCUDO_TELA = {1: (24, 46), 2: (17, 47), 3: (24, 60)}


def carrega_flex(pasta):
    ims = []
    i = 0
    while os.path.exists(os.path.join(pasta, "%d.png" % i)):
        ims.append(Image.open(os.path.join(pasta, "%d.png" % i)).convert("RGBA"))
        i += 1
    if len(ims) < elite.N_IDLE + 4:
        raise SystemExit("faltam quadros em %s (%d)" % (pasta, len(ims)))
    return ims


def monta(pasta, nivel):
    # mede a caixa comum ANTES pra converter o escudo da tela pro eixo do nó
    ims = carrega_flex(pasta)
    dir_ims = base.carrega_direcoes(pasta)
    todos = list(ims) + [f for v in dir_ims.values() for f in v]
    base.iguala_tela([todos])
    caixa = elite.caixa_comum(todos)
    cx = (caixa[0] + caixa[2]) / 2.0
    cy = (caixa[1] + caixa[3]) / 2.0
    ex, ey = ESCUDO_TELA[nivel]
    base.NIVEIS[nivel] = dict(maos=(int(round(ex - cx)), int(round(ey - cy))))
    print("escudo na tela %s -> maos %s" % ((ex, ey), base.NIVEIS[nivel]["maos"]))
    base.carrega = carrega_flex
    base.monta(pasta, nivel)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    monta(sys.argv[1], int(sys.argv[2]))
