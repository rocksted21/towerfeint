"""Escolhe UM tile por mascara — o que impede o terreno de pintar em xadrez.

O Godot sorteia entre todos os tiles que declaram a mesma mascara. Isso e bom
quando eles sao variantes da mesma coisa, e desastre quando nao sao: o pack
Forest tem dois tons de tufo de grama, um tan liso e uma pedra escura, todos
reivindicando "miolo cheio". Pintar uma area vira remendo.

Contar mascara nao pega isso — 40 mascaras distintas e xadrez convivem numa boa.
Quem pega e o `preview_terrain.py`, que desenha a area pintada.

Criterio, nesta ordem:
  1. o que o ARTISTA usou no mapa de exemplo ganha de tile nunca usado;
  2. entre esses, o que tem o material mais parecido com o miolo do terreno;
  3. desempate no mais liso (menos variacao de cor), que e o que menos chama
     atencao quando se repete lado a lado.
"""
import collections

TILE = 16


def material(image, col, row, pal):
    """(cor media, variacao) dos pixels de CHAO do tile.

    So o chao entra: a agua azul da beirada mudaria a media e faria um tile de
    borda parecer de outro material.
    """
    px = image.load()
    pixels = []
    for y in range(row * TILE, row * TILE + TILE):
        for x in range(col * TILE, col * TILE + TILE):
            p = px[x, y]
            if pal.is_ground(p):
                pixels.append(p[:3])
    if not pixels:
        return None, 0.0
    n = len(pixels)
    mean = tuple(sum(p[i] for p in pixels) / n for i in range(3))
    spread = sum(abs(p[i] - mean[i]) for p in pixels for i in range(3)) / n
    return mean, spread


def usage(tiled, layer_names, source_of):
    """{(source_id, col, row): quantas vezes o artista usou} nas camadas de chao."""
    counts = collections.Counter()
    for name in layer_names:
        for gid in (tiled.layers.get(name) or {}).values():
            tileset, local = tiled.owner(gid)
            if tileset is None:
                continue
            source_id = source_of.get(tileset.image)
            if source_id is None:
                continue
            counts[(source_id,) + tileset.coords(local)] += 1
    return counts


def _distance(a, b):
    return sum(abs(a[i] - b[i]) for i in range(3)) if a and b else 1e9


def _reference(candidates, traits, counts):
    """O material do terreno: o miolo cheio que o artista de fato usou.

    Sem isso a referencia poderia sair de um tile de canto meia-boca, e ai o
    filtro puxaria o terreno inteiro pro tom errado.
    """
    full = tuple([True] * 8)
    pool = candidates.get(full) or [t for v in candidates.values() for t in v]
    best = max(pool, key=lambda t: (counts.get(t, 0), -traits[t][1]))
    return traits[best][0]


# Duas cores dentro dessa distancia passam por "mesmo material" e o desempate
# vai pro uso do artista. Acima disso, material manda — foi o erro da 1a versao:
# com uso na frente, a barranca de grama (que o artista usa muito, no lugar
# certo) ganhava da beira de areia e nascia tufo verde no meio da praia.
SAME_MATERIAL = 45


def choose(candidates, traits, counts):
    """{mascara: tile} — um so por mascara, coerente com o miolo do terreno."""
    reference = _reference(candidates, traits, counts)
    picked = {}
    for mask, options in candidates.items():
        picked[mask] = min(options, key=lambda t: (
            int(_distance(traits[t][0], reference) / SAME_MATERIAL),  # material
            0 if counts.get(t, 0) else 1,                             # uso real
            traits[t][1],                                             # mais liso
            t))                                                       # estavel
    return picked, reference
