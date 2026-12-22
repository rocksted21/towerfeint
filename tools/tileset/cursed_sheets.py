"""Descricao do pack Cursed Land (CraftPix) — a verdade sobre cada folha.

Usa SEMPRE a pasta Tiled_files/, que e a versao alinhada na grade de 16px.
A pasta PNG/ e vitrine (layout solto) e nao serve pra TileSet.

Descobertas medidas nos proprios arquivos:
  * water_coasts.png       = 2 variantes de cor x 6 quadros x 6 linhas (sobra 1 linha)
  * water_detilazation*.png= 6 quadros com passo de 13 linhas
  * Ground.png             = elevacoes em pecas prontas (topo ondulado), nao e autotile
"""

import os

TILE = 16
ROOT = "res://tilesets/mapas/cursed-land-top-down-pixel-art-tileset/Tiled_files"
PACK_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
    "tilesets/mapas/cursed-land-top-down-pixel-art-tileset/Tiled_files")

# --- classificacao de pixel -------------------------------------------------
# chao  = tons de areia (205,150,115) e malva (157,98,89) e suas sombras
# raiz  = vermelhos saturados (r - g grande)  -> nao conta como chao
# borda = escuro quase preto                  -> nao conta como chao
RED_BIAS = 62
DARK_MAX = 70


# Cor de referencia das duas variantes de chao do pack. Elas convivem na MESMA
# faixa de linhas (ficam lado a lado em colunas), entao separar terreno por
# linha nao funciona — tem que separar por cor, senao o miolo sai remendado.
TAN = (205, 150, 115)
MAUVE = (157, 98, 89)


def ground_variant(px):
    """0 = costa clara, 1 = costa escura. Assume que px ja passou no is_ground."""
    r, g, b, _ = px
    d_tan = abs(r - TAN[0]) + abs(g - TAN[1]) + abs(b - TAN[2])
    d_mauve = abs(r - MAUVE[0]) + abs(g - MAUVE[1]) + abs(b - MAUVE[2])
    return 0 if d_tan <= d_mauve else 1


def is_red(px):
    r, g, _b, a = px
    return a > 0 and r - g > RED_BIAS


def is_hole(px):
    """Buraco na peca: no Cursed a agua nao e desenhada, e recorte ou preto."""
    r, g, b, a = px
    return a == 0 or max(r, g, b) < DARK_MAX


def is_ground(px):
    r, g, b, a = px
    if a == 0:
        return False
    if r - g > RED_BIAS:
        return False
    if max(r, g, b) < DARK_MAX:
        return False
    return True


# --- folhas -----------------------------------------------------------------
# anim:  (n_quadros, passo_em_linhas). None = folha estatica.
# bands: faixas (linha_inicial, n_linhas) do 1o quadro que viram autotile.
#        O terreno de cada tile sai da COR dele, nao da faixa.
# fills: quantos tiles de chao puro tirar dessa folha por variante, pro miolo.
SHEETS = [
    dict(file="Ground.png",                id="ground",  anim=None, bands=[], fills=2),
    dict(file="water_coasts.png",          id="coasts",  anim=(6, 6),
         bands=[(0, 6), (36, 6)], fills=0),
    dict(file="water_detilazation_v2.png", id="waterfx", anim=(6, 13), bands=[], fills=0),
    dict(file="Bridges.png",               id="bridges", anim=None, bands=[], fills=0),
    dict(file="Objects.png",               id="objects", anim=None, bands=[], fills=0),
    dict(file="details.png",               id="details", anim=None, bands=[], fills=0),
    dict(file="spots.png",                 id="spots",   anim=None, bands=[], fills=0),
]

TERRAINS = [
    ("Costa clara",  "Color(0.8, 0.59, 0.45, 1)"),
    ("Costa escura", "Color(0.61, 0.38, 0.35, 1)"),
]
