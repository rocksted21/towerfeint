"""Deduz os bits de autotile (peering bits) lendo o sheet como um mini-mapa.

Cada peca do water_coasts e literalmente um mapinha: chao onde tem terra, buraco
onde tem agua. O pulo do gato e que o vazio TEM DOIS SIGNIFICADOS:

  * vazio DENTRO da peca  -> agua de verdade (o buraco)  -> bit desligado
  * vazio FORA da peca    -> so o recorte da folha       -> bit ligado

Tratar os dois como agua e o que faz o autotile nunca fechar: sem esse desempate
nao existe nenhum tile "chao cercado de chao" e o miolo da ilha fica sem match.
Medir dentro do proprio tile tambem nao funciona: as raizes vermelhas avancam
por cima da agua e enganam a conta.
"""
import cursed_sheets
from cursed_sheets import TILE

# Nomes exatos do modo CORNERS_AND_SIDES do Godot, com o deslocamento do vizinho.
NEIGHBORS = {
    "top_left_corner":     (-1, -1),
    "top_side":            (0, -1),
    "top_right_corner":    (1, -1),
    "left_side":           (-1, 0),
    "right_side":          (1, 0),
    "bottom_left_corner":  (-1, 1),
    "bottom_side":         (0, 1),
    "bottom_right_corner": (1, 1),
}
GROUND_THRESHOLD = 0.5


def _tuned(pal, name, default):
    """Limiar do pack, se ele tiver opiniao; senao o do Cursed.

    O Forest precisa disso: a ilha de terra dele e desenhada REDONDA, e o tile
    de canto fica com ~40% de terra. Com o 0.5 do Cursed esses cantos sumiam do
    terreno e o pincel deixava buraco na quina de toda area pintada.
    """
    return getattr(pal, name, default)

# Regiao de cada bit DENTRO do proprio tile 16x16, pra pegar o entalhe de agua
# que mora na arte e nao aparece na vizinhanca (canto chanfrado, arco, etc).
REGIONS = {
    "top_left_corner":     (0, 0, 6, 6),
    "top_side":            (5, 0, 11, 4),
    "top_right_corner":    (10, 0, 16, 6),
    "left_side":           (0, 5, 4, 11),
    "right_side":          (12, 5, 16, 11),
    "bottom_left_corner":  (0, 10, 6, 16),
    "bottom_side":         (5, 12, 11, 16),
    "bottom_right_corner": (10, 10, 16, 16),
}
WATER_IN_ART = 0.22
# Miolo cheio so aceita tile quase limpo: com raiz demais o campo inteiro fica
# poluido, porque o Godot sorteia entre todos os tiles da mesma mascara.
# A decoracao vem depois, nas folhas details/spots, como o artista fez.
MAX_RED_INSIDE = 0.04


def _land_tiles(image, r0, r1, pal=cursed_sheets):
    px = image.load()
    cols = image.width // TILE
    area = TILE * TILE
    land = set()
    for row in range(r0, r1):
        for col in range(cols):
            hit = 0
            for y in range(row * TILE, row * TILE + TILE):
                for x in range(col * TILE, col * TILE + TILE):
                    if pal.is_ground(px[x, y]):
                        hit += 1
            if hit / area >= _tuned(pal, "GROUND_THRESHOLD", GROUND_THRESHOLD):
                land.add((col, row))
    return land


def _water_tiles(land):
    """Vazios cercados por uma mesma peca de chao — a agua de verdade."""
    seen, water = set(), set()
    for start in land:
        if start in seen:
            continue
        stack, group = [start], []
        seen.add(start)
        while stack:
            c, r = stack.pop()
            group.append((c, r))
            for dc, dr in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
                n = (c + dc, r + dr)
                if n in land and n not in seen:
                    seen.add(n)
                    stack.append(n)
        cs = [p[0] for p in group]
        rs = [p[1] for p in group]
        for r in range(min(rs), max(rs) + 1):
            for c in range(min(cs), max(cs) + 1):
                if (c, r) not in land:
                    water.add((c, r))
    return water


def band_map(image, band, pal=cursed_sheets):
    """(land, water) da faixa (linha0, n_linhas)."""
    rows = image.height // TILE
    r0, r1 = band[0], min(band[0] + band[1], rows)
    land = _land_tiles(image, r0, r1, pal)
    return land, _water_tiles(land)


def _art_has_water(px, col, row, box, pal=cursed_sheets):
    """Fracao de pixel escuro/vazado na regiao — o entalhe de agua desenhado."""
    x0, y0, x1, y1 = box
    ox, oy = col * TILE, row * TILE
    hit = total = 0
    for y in range(y0, y1):
        for x in range(x0, x1):
            total += 1
            if pal.is_hole(px[ox + x, oy + y]):
                hit += 1
    return hit / total if total else 0.0


def pure_fill_tiles(image, per_variant, pal=cursed_sheets, rows=None, cols=None):
    """Tiles 100% chao, sem raiz nem sombra — o preenchimento do miolo.

    A folha da costa nao tem miolo limpo na variante clara; esse vem do Ground.
    """
    px = image.load()
    found = {0: [], 1: []}
    for row in (rows if rows is not None else range(image.height // TILE)):
        for col in (cols if cols is not None else range(image.width // TILE)):
            votes, bad = [0, 0], 0
            for y in range(row * TILE, row * TILE + TILE):
                for x in range(col * TILE, col * TILE + TILE):
                    p = px[x, y]
                    if pal.is_ground(p):
                        votes[pal.ground_variant(p)] += 1
                    else:
                        bad += 1
                        break
                if bad:
                    break
            if not bad:
                found[0 if votes[0] >= votes[1] else 1].append((col, row))
    return {v: found[v][:per_variant] for v in found}


def tile_stats(image, col, row, pal=cursed_sheets):
    """(variante_dominante, fracao_de_raiz) do tile."""
    px = image.load()
    votes = [0, 0]
    red = 0
    for y in range(row * TILE, row * TILE + TILE):
        for x in range(col * TILE, col * TILE + TILE):
            p = px[x, y]
            if pal.is_ground(p):
                votes[pal.ground_variant(p)] += 1
            elif pal.is_red(p):
                red += 1
    variant = 0 if votes[0] >= votes[1] else 1
    return variant, red / (TILE * TILE)


def tile_bits(maps, image, col, row, pal=cursed_sheets):
    """None se o tile nao for chao; senao o dict de bits ligados.

    Um bit so fica ligado se as DUAS coisas valerem: o vizinho nao e agua da
    peca, E a propria arte do tile nao tem entalhe de agua naquele lado. Sem a
    segunda parte, tile de canto chanfrado se passa por miolo cheio e o meio da
    ilha sai furado de triangulo escuro.
    """
    land, water = maps
    if (col, row) not in land:
        return None
    px = image.load()
    bits = {}
    for name, (dx, dy) in NEIGHBORS.items():
        neighbor_ok = (col + dx, row + dy) not in water
        art_ok = (_art_has_water(px, col, row, REGIONS[name], pal)
                  < _tuned(pal, "WATER_IN_ART", WATER_IN_ART))
        bits[name] = neighbor_ok and art_ok
    return bits
