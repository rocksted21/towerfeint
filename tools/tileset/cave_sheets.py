"""Descricao do pack Glowing Cave (CraftPix) — a verdade sobre cada folha.

Mesma familia do Forest, entao vale tudo que esta em autotile_blocks.py: o pack
nao traz metadado de terreno (zero wangset no .tmx e no .tsx), e a mascara e
transcrita a mao olhando a folha ampliada com label_sheet.py.

Duas coisas so deste pack:
  * o Glowing_cave.tmx aponta o .tsx da agua pra ../../Flying_islands/, outro
    pack da CraftPix que nao veio junto — o tmx_reader cai pro arquivo de mesmo
    nome ao lado, que existe;
  * o mapa e FINITO, e ai a largura da camada mora no <layer> e nao no <data>
    (no Forest era infinito, partido em chunks que carregam a largura).
"""

PACK = "mapas/glowing-cave-top-down-tileset-2d-pixel-art/Tiled_files"
ROOT = "res://tilesets/" + PACK
TMX = "Glowing_cave.tmx"
OUT = "Claude_Cave.tres"

SHEETS = [
    dict(file="water_detilazation.png",    id="waterfx"),
    dict(file="water_detilazation_v2.png", id="waterfx2"),
    dict(file="Water_coasts.png",          id="coasts"),
    dict(file="Ground_walls.png",          id="ground"),
    dict(file="Details.png",               id="details"),
    dict(file="Walls_shinies.png",         id="wallshine"),
    dict(file="Shinies_animation.png",     id="shinies"),
    dict(file="Totem_animation.png",       id="totem"),
    dict(file="Wisps.png",                 id="wisps"),
    dict(file="Objects.png",               id="objects"),
]

# island: canto superior esquerdo da ilha 3x3 (canto/lado/miolo).
# inner:  losango 2x2 — da os 4 cantos internos.
# ring:   anel 3x3 com buraco de um tile no meio — da os 4 cantos internos E os
#         4 entalhes de lado (8 mascaras). Este pack usa quase so anel.
#
# Miolo de cada bloco conferido contra o mapa do artista (a celula que ele
# repete as centenas): chao claro (2,16) x1653 nas tres camadas de Ground_layer,
# chao escuro (16,21), pedregulho (2,21). Nao e leitura minha sozinha.
#
# As linhas 1..9 do Ground_walls sao PAREDE (rocha vista de cima), nao chao, e
# ficam de fora do terreno — vem prontas como padrao, pela camada Walls.
BLOCKS = [
    dict(file="Water_coasts.png", terrain=0, island=(1, 1),  ring=(5, 1)),
    dict(file="Ground_walls.png", terrain=1, island=(1, 15), ring=(5, 15)),
    dict(file="Ground_walls.png", terrain=2, island=(15, 20), inner=(19, 20)),
    dict(file="Ground_walls.png", terrain=3, island=(1, 20), ring=(5, 20)),
]

TERRAINS = [
    ("Costa da caverna", "Color(0.29, 0.31, 0.45, 1)"),
    ("Chao claro",       "Color(0.45, 0.45, 0.58, 1)"),
    ("Chao escuro",      "Color(0.24, 0.20, 0.26, 1)"),
    ("Pedregulho",       "Color(0.45, 0.33, 0.31, 1)"),
]

# Camadas com peca ja montada pelo artista: a parede tem topo e face, varios
# tiles de altura, e nao e autotile.
ELEVATION_LAYERS = ("Walls", "Walls_front")
