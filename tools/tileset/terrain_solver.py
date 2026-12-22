"""Escolhe o tile do Cursed pra cada celula de uma forma — o autotile fora do editor.

Mesma leitura que o build_cursed_tileset usa pra montar o TileSet, entao o que
sai daqui e exatamente o que o pincel de Terrenos do Godot pintaria.
"""
import os
import random

from PIL import Image

from cursed_sheets import PACK_DIR, SHEETS
from terrain_bits import (MAX_RED_INSIDE, NEIGHBORS, REGIONS, _art_has_water,
                          band_map, pure_fill_tiles, tile_bits, tile_stats)

SOURCE_ID = {sheet["id"]: i for i, sheet in enumerate(SHEETS)}

# O pack so tem anel e arco, entao borda reta de cima/baixo nao existe com o
# canto certo — sempre cai no "parecido". Lado erra muito mais na vista que
# canto, entao pesa mais; e no empate escolhe a mascara com mais terra, senao
# aparece entalhe escuro no meio do campo.
BIT_WEIGHT = {"top_side": 3, "right_side": 3, "bottom_side": 3, "left_side": 3}


def _score(mask, want):
    total = 0
    for name, a, b in zip(NEIGHBORS, mask, want):
        if a == b:
            total += BIT_WEIGHT.get(name, 1)
    return (total, sum(mask))


def _art_penalty(art, want):
    """Quanto de agua desenhada aparece onde a forma pede terra."""
    return sum(frac for name, frac in art.items()
               if want[list(NEIGHBORS).index(name)])


def build_library():
    """{terreno: {mascara_de_8_bits: [(source_id, col, row), ...]}}"""
    libs = {0: {}, 1: {}}
    art = {}
    for sheet in SHEETS:
        if not sheet["bands"] and not sheet["fills"]:
            continue
        image = Image.open(os.path.join(PACK_DIR, sheet["file"])).convert("RGBA")
        source_id = SOURCE_ID[sheet["id"]]

        land, water = set(), set()
        for band in sheet["bands"]:
            band_land, band_water = band_map(image, band)
            land |= band_land
            water |= band_water
        for (col, row) in sorted(land):
            bits = tile_bits((land, water), image, col, row)
            terrain, red = tile_stats(image, col, row)
            mask = tuple(bits[n] for n in NEIGHBORS)
            if all(mask) and red > MAX_RED_INSIDE:
                continue
            entry = (source_id, col, row)
            art[entry] = {n: _art_has_water(image.load(), col, row, REGIONS[n])
                          for n in NEIGHBORS}
            libs[terrain].setdefault(mask, []).append(entry)

        if sheet["fills"]:
            for terrain, coords in pure_fill_tiles(image, sheet["fills"]).items():
                for (col, row) in coords:
                    entry = (source_id, col, row)
                    art[entry] = {n: 0.0 for n in NEIGHBORS}
                    libs[terrain].setdefault(tuple([True] * 8), []).append(entry)
    return libs, art


def solve(shape, terrain, libs, art, seed=0, over_land=False):
    """{(x, y): (source_id, atlas_x, atlas_y, 0)} pra cada celula da forma.

    over_land: a forma fica EM CIMA de outro chao, nao da agua. Nesse caso a
    sombra de costa do tile vira uma mancha preta sobre a terra de baixo, entao
    so entram tiles sem sombra nenhuma.
    """
    rng = random.Random(seed)
    lib = libs[terrain]
    out = {}
    for (x, y) in sorted(shape):
        want = tuple(((x + dx, y + dy) in shape) for dx, dy in NEIGHBORS.values())
        options = lib.get(want)
        if not options:
            # sem peca exata, pega a mascara mais parecida (o Godot faz igual)
            options = max(lib.items(), key=lambda kv: _score(kv[0], want))[1]
            # e entre elas, a que menos mostra agua onde a forma pede terra
            best = min(_art_penalty(art[o], want) for o in options)
            options = [o for o in options
                       if _art_penalty(art[o], want) <= best + 0.01]
        if over_land:
            clean = [o for o in options if sum(art[o].values()) < 0.02]
            # nenhum tile limpo pra essa mascara: o chao cheio fica melhor que
            # uma sombra de costa boiando em cima da terra
            options = clean or lib.get(tuple([True] * 8)) or options
        source_id, col, row = rng.choice(options)
        out[(x, y)] = (source_id, col, row, 0)
    return out
