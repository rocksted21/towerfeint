"""Pinta uma area com um terreno do .tres e salva PNG — o teste que faltava.

    python3 tools/tileset/preview_terrain.py tilesets/Claude_Forest.tres saida.png

Contar mascara nao prova nada: um TileSet pode ter 40 mascaras distintas e
ainda assim pintar em xadrez, porque o Godot SORTEIA entre todos os tiles que
declaram a mesma mascara. Se esses tiles nao forem intercambiaveis (dois verdes
diferentes, um tan liso e uma pedra), o sorteio aparece como remendo.

Este modulo le o .tres pronto — nao a arte, nao o gerador — e desenha o que o
pincel de Terrenos do Godot desenharia. E o unico jeito de conferir sem abrir o
editor e sem gastar o playtest do usuario.
"""
import collections
import os
import random
import re

from PIL import Image

TILE = 16
# Nomes do modo CORNERS_AND_SIDES, na ordem em que a mascara e lida aqui.
NEIGHBORS = collections.OrderedDict([
    ("top_left_corner", (-1, -1)),
    ("top_side", (0, -1)),
    ("top_right_corner", (1, -1)),
    ("left_side", (-1, 0)),
    ("right_side", (1, 0)),
    ("bottom_left_corner", (-1, 1)),
    ("bottom_side", (0, 1)),
    ("bottom_right_corner", (1, 1)),
])
# Lado errado salta mais na vista que canto errado, entao pesa mais no desempate.
SIDE_WEIGHT = 3


def load(tres_path):
    """(biblioteca, texturas, nomes) do TileSet salvo em disco."""
    project = os.path.dirname(os.path.dirname(os.path.abspath(tres_path)))
    text = open(tres_path).read()
    ext = dict(re.findall(
        r'\[ext_resource type="Texture2D" path="res://([^"]+)" id="(\w+)"\]', text))
    path_of = {ident: path for path, ident in ext.items()}

    order, texture_of, tiles = [], {}, collections.defaultdict(dict)
    current = None
    for line in text.splitlines():
        m = re.match(r'\[sub_resource type="TileSetAtlasSource" id="Atlas_(\w+)"\]', line)
        if m:
            current = m.group(1)
            order.append(current)
            continue
        if current is None:
            continue
        m = re.match(r'texture = ExtResource\("(\w+)"\)', line)
        if m:
            texture_of[current] = path_of[m.group(1)]
            continue
        m = re.match(r"(\d+):(\d+)/0/terrain = (\d+)", line)
        if m:
            tiles[(current, int(m.group(1)), int(m.group(2)))]["t"] = int(m.group(3))
            continue
        m = re.match(r"(\d+):(\d+)/0/terrains_peering_bit/(\w+) = (\d+)", line)
        if m:
            key = (current, int(m.group(1)), int(m.group(2)))
            tiles[key].setdefault("bits", set()).add(m.group(3))

    library = collections.defaultdict(lambda: collections.defaultdict(list))
    for (atlas, col, row), data in tiles.items():
        mask = tuple(n in data.get("bits", set()) for n in NEIGHBORS)
        library[data["t"]][mask].append((atlas, col, row))

    images = {a: Image.open(os.path.join(project, p)).convert("RGBA")
              for a, p in texture_of.items()}
    names = dict(re.findall(r'terrain_set_0/terrain_(\d+)/name = "([^"]+)"', text))
    return library, images, {int(k): v for k, v in names.items()}


def _score(mask, want):
    total = 0
    for name, a, b in zip(NEIGHBORS, mask, want):
        if a == b:
            total += SIDE_WEIGHT if name.endswith("_side") else 1
    return (total, sum(mask))


def paint(shape, library, terrain, seed=0):
    """{(x, y): (atlas, col, row)} — o que o pincel do Godot poria em cada celula."""
    rng = random.Random(seed)
    lib = library[terrain]
    out = {}
    for cell in sorted(shape):
        x, y = cell
        want = tuple((x + dx, y + dy) in shape for dx, dy in NEIGHBORS.values())
        options = lib.get(want)
        if not options:
            options = max(lib.items(), key=lambda kv: _score(kv[0], want))[1]
        out[cell] = rng.choice(options)
    return out


def render(cells, images, background=(30, 60, 90, 255), margin=1):
    xs = [x for x, _ in cells]
    ys = [y for _, y in cells]
    x0, y0 = min(xs) - margin, min(ys) - margin
    w = max(xs) - x0 + 1 + margin
    h = max(ys) - y0 + 1 + margin
    canvas = Image.new("RGBA", (w * TILE, h * TILE), background)
    for (x, y), (atlas, col, row) in sorted(cells.items()):
        piece = images[atlas].crop((col * TILE, row * TILE,
                                    col * TILE + TILE, row * TILE + TILE))
        canvas.alpha_composite(piece, ((x - x0) * TILE, (y - y0) * TILE))
    return canvas


def rectangle(w, h):
    return {(x, y) for x in range(w) for y in range(h)}


def blob(radius, seed=1):
    """Forma organica: e onde canto e diagonal aparecem, coisa que retangulo esconde."""
    rng = random.Random(seed)
    cells = {(x, y) for x in range(-radius, radius + 1)
             for y in range(-radius, radius + 1)
             if x * x + y * y <= radius * radius}
    for _ in range(radius * 3):
        edge = [c for c in cells
                if any((c[0] + dx, c[1] + dy) not in cells
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))]
        cells.discard(rng.choice(edge))
    return cells


def sheet(tres_path, out_path, size=9, zoom=3):
    """Um quadro por terreno: retangulo em cima, forma organica embaixo."""
    library, images, names = load(tres_path)
    panels = []
    for terrain in sorted(library):
        rect = render(paint(rectangle(size, size), library, terrain), images)
        org = render(paint(blob(size // 2 + 1), library, terrain), images)
        panels.append((names.get(terrain, str(terrain)), rect, org))

    pad = 10
    cell_w = max(max(r.width, o.width) for _, r, o in panels)
    cell_h = max(r.height for _, r, _ in panels) + max(o.height for _, _, o in panels) + pad
    board = Image.new("RGBA", (len(panels) * (cell_w + pad) + pad, cell_h + 2 * pad),
                      (18, 18, 24, 255))
    for i, (_name, rect, org) in enumerate(panels):
        x = pad + i * (cell_w + pad)
        board.alpha_composite(rect, (x, pad))
        board.alpha_composite(org, (x, pad + rect.height + pad))
    board = board.resize((board.width * zoom, board.height * zoom), Image.NEAREST)
    board.convert("RGB").save(out_path)
    return [name for name, _, _ in panels]


if __name__ == "__main__":
    import sys
    tres = sys.argv[1] if len(sys.argv) > 1 else "tilesets/Claude_Forest.tres"
    out = sys.argv[2] if len(sys.argv) > 2 else "/tmp/terrain_preview.png"
    print(" | ".join(sheet(tres, out)))
    print("escrito", out)
