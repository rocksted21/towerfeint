"""A tabela de mascara de um bloco de autotile, escrita a mao — de proposito.

Este pack nao traz metadado de terreno: nao existe wangset no .tmx nem no .tsx.
Tentamos deduzir os bits de dois jeitos e os dois falharam:

  * medindo pixel (agua vs chao): o limiar que acerta a ilha redonda erra a
    mancha, e ficar mexendo no numero e chute com cara de engenharia;
  * lendo a adjacencia do mapa do artista: a camada de grama e pintada POR CIMA
    da de terra, entao a borda visual nao coincide com onde a camada acaba —
    deu 8 mascaras firmes de 46.

O que o pack tem, olhando a folha ampliada (tools/tileset/label_sheet.py), e
sempre a MESMA figura: uma ilha 3x3 (canto/lado/miolo) e, ao lado, o negativo
dela — o furo. O furo vem em duas formas, e as duas aparecem nos dois packs:

  * losango 2x2: o buraco e um losango sobre a quina comum aos 4 tiles, entao
    da os 4 cantos internos;
  * anel 3x3: o buraco e um tile inteiro no meio, entao da os 4 cantos internos
    E os 4 entalhes de lado — cobertura melhor, 8 mascaras em vez de 4.

O resto da folha sao pecas inteiras (arco, barra, tira) que nao sao tile de
terreno: sao pra colar na mao.

Transcrever essa figura uma vez e exato e nunca mais erra. Deduzir era o erro.
"""

# Nomes do modo CORNERS_AND_SIDES do Godot, na ordem canonica.
BITS = ("top_left_corner", "top_side", "top_right_corner",
        "left_side", "right_side",
        "bottom_left_corner", "bottom_side", "bottom_right_corner")

# Deslocamento de cada bit, pra decidir se o vizinho cai dentro da area pintada.
OFFSET = {"top_left_corner": (-1, -1), "top_side": (0, -1), "top_right_corner": (1, -1),
          "left_side": (-1, 0), "right_side": (1, 0),
          "bottom_left_corner": (-1, 1), "bottom_side": (0, 1), "bottom_right_corner": (1, 1)}

# Onde fica o entalhe de cada tile do losango 2x2 dos cantos internos.
INNER_NOTCH = {(0, 0): "bottom_right_corner", (1, 0): "bottom_left_corner",
               (1, 1): "top_left_corner",     (0, 1): "top_right_corner"}


def _edge_mask(bx, by):
    """Mascara do tile na posicao (bx, by) da ilha 3x3.

    A ilha e lida como um pedaco de area infinita: a coluna 0 e a beirada
    esquerda (nao existe terreno em x<0), a 1 e miolo, a 2 e a beirada direita.
    O vizinho so conta como terreno se continuar dentro dessa area.
    """
    def inside(v, edge):
        return not (edge == 0 and v < 0) and not (edge == 2 and v > 0)
    return tuple(inside(dx, bx) and inside(dy, by) for dx, dy in
                 (OFFSET[name] for name in BITS))


def _hole_mask(*notches):
    """Tudo ligado menos os bits que apontam pro buraco."""
    return tuple(name not in notches for name in BITS)


def expand(island, inner=None, ring=None):
    """{(col, row): mascara} de um bloco.

    island: (col, row) do canto superior esquerdo da ilha 3x3.
    inner:  (col, row) do canto superior esquerdo do losango 2x2, se houver.
    ring:   (col, row) do canto superior esquerdo do anel 3x3, se houver.
            O tile do meio e o buraco e nao entra — os 8 de volta entram.
    """
    col0, row0 = island
    out = {(col0 + bx, row0 + by): _edge_mask(bx, by)
           for by in range(3) for bx in range(3)}
    if inner:
        icol, irow = inner
        for (bx, by), notch in INNER_NOTCH.items():
            out[(icol + bx, irow + by)] = _hole_mask(notch)
    if ring:
        rcol, rrow = ring
        for by in range(3):
            for bx in range(3):
                if (bx, by) == (1, 1):
                    continue                  # o buraco em si
                # o bit que aponta pro centro e o que desliga
                toward = {v: k for k, v in OFFSET.items()}[(1 - bx, 1 - by)]
                out[(rcol + bx, rrow + by)] = _hole_mask(toward)
    return out
