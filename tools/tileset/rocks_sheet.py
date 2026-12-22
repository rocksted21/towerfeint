"""O que e do pack Rocks-and-Stones — a folha de PEDRA SEM SOMBRA E SEM VERDE.

Por que existe (2026-09-09). O adorno de um heroi VIAJA pro bioma do outro (ver
terrain_arena.gd). Aí a pedra do orc, que no pack Forest vem com um matinho
verde colado na base e uma sombra assada por baixo, cai numa caverna roxa e
denuncia de onde veio.

O pack `objetos/rocks-and-stones-top-down-pixel-art` resolve os dois de uma vez:
`PNG/Objects_separately/*_no_shadow.png` sao 40 pecas soltas ja sem a sombra, e
35 delas nao tem UM pixel verde (a familia Rock4 e a unica com tufo de grama —
por isso ela e a unica de fora).

A pegadinha e a mesma que travou o Forest: dentro da folha do artista
(`Rocks_source_no_shadow.png`) NENHUMA peca cai na grade de 16px — todas estao
deslocadas de 1 a 14 pixels. Tile de atlas do Godot e obrigatoriamente alinhado
na grade, entao a folha do artista NAO serve de atlas. Por isso aqui a gente
REMONTA a folha a partir dos arquivos soltos.

Nada de tamanho e escrito aqui de proposito: o build mede o bounding box de
cada arquivo e deriva a caixa em celulas. Chutar o tamanho foi o que fez o
Forest sair com buraco.
"""

PACK = "tilesets/objetos/rocks-and-stones-top-down-pixel-art/PNG/Objects_separately"
SAIDA_PNG = "tilesets/pedras_sem_sombra.png"
TILESET = "tilesets/forest.tres"

CELL = 16
LARGURA_EM_CELULAS = 40  # largura da folha nova
FOLGA = 1                # celulas vazias entre uma peca e a vizinha

## Familias do pack (Rock<N>_<tamanho>). A 4 fica de fora: e a unica com grama.
FAMILIAS = [1, 2, 3, 5, 6, 7, 8]
TAMANHOS = [1, 2, 3, 4, 5]  # 1 = maior, 5 = cascalho


def pecas():
    return ["Rock%d_%d_no_shadow" % (f, t) for f in FAMILIAS for t in TAMANHOS]
