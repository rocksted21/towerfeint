"""Descricao do pack Forest (CraftPix) — a verdade sobre cada folha.

Usa SEMPRE a pasta Tiled_files/, que e a versao alinhada na grade de 16px.
A pasta PNG/ e vitrine (layout solto) e nao serve pra TileSet.

O que este pack NAO tem: metadado de terreno. Zero wangset no Forest.tmx e no
unico .tsx. Entao a mascara de autotile nao e lida de lugar nenhum — ela e
transcrita a mao aqui, olhando a folha ampliada. Ver autotile_blocks.py pro
porque de nao dar pra deduzir.

O que este pack TEM, e que so aparece ampliando a folha: as linhas de costa nao
sao um bloco de autotile, sao PECAS INTEIRAS desenhadas lado a lado — ilha
redonda, arco, anel, barra, diagonal. So a ilha 3x3 e o losango 2x2 de cantos
internos viram terreno; o resto e peca pra colar na mao.
"""

PACK = "forest-top-down-tileset-pixel-art/Tiled_files"   # relativo a tilesets/
ROOT = "res://tilesets/" + PACK
TMX = "Forest.tmx"
OUT = "Claude_Forest.tres"

# --- folhas -----------------------------------------------------------------
# Todas entram no atlas inteiras (o artista usa quase tudo como decoracao).
# Terreno nao sai daqui: sai de BLOCKS.
SHEETS = [
    dict(file="water_detilazation.png",    id="waterfx"),
    dict(file="water_detilazation_v2.png", id="waterfx2"),
    dict(file="Water_coasts.png",          id="coasts"),
    dict(file="Ground_grass.png",          id="ground"),
    dict(file="stairs_grass.png",          id="stairs"),
    dict(file="spots.png",                 id="spots"),
    dict(file="spots_rock.png",            id="rock"),
    dict(file="lianas.png",                id="lianas"),
    dict(file="Objects.png",               id="objects"),
    dict(file="water_lilis.png",           id="lilis"),
]

# --- terrenos ---------------------------------------------------------------
# island: canto superior esquerdo da ilha 3x3 (canto/lado/miolo).
# inner:  canto superior esquerdo do losango 2x2 com os 4 cantos internos.
# Medido tile a tile na folha ampliada, nao deduzido.
#
# Water_coasts: a figura se repete a cada 4 linhas — terra na 1, grama na 5.
#   As linhas 9+ sao quadro de animacao das mesmas pecas, nao entram no terreno.
# Ground_grass: mancha de terra na 19 e mancha de grama na 24. A linha 22 e
#   PEDRA ESCURA, nao e terreno — era ela que sujava a borda da mancha de terra.
#   As linhas 27..29 sao uma segunda mancha de grama, mais escura; fica de fora
#   de proposito, senao duas pecas disputam a mesma mascara e a area sai xadrez.
BLOCKS = [
    dict(file="Water_coasts.png", terrain=0, island=(0, 1),  inner=(3, 1)),
    dict(file="Water_coasts.png", terrain=1, island=(0, 5),  inner=(3, 5)),
    dict(file="Ground_grass.png", terrain=2, island=(1, 19), inner=(4, 19)),
    dict(file="Ground_grass.png", terrain=3, island=(1, 24), inner=(4, 24)),
]

TERRAINS = [
    ("Costa de terra", "Color(0.59, 0.49, 0.36, 1)"),
    ("Costa de grama", "Color(0.48, 0.68, 0.33, 1)"),
    ("Mancha de terra", "Color(0.44, 0.35, 0.27, 1)"),
    ("Mancha de grama", "Color(0.35, 0.57, 0.32, 1)"),
]

# Camadas do Forest.tmx com peca ja montada pelo artista: o penhasco nao e
# autotile (topo ondulado, varios tiles), e a escada idem.
ELEVATION_LAYERS = ("elevated_space", "stairs")
