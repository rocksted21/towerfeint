"""Monta um TileSet do Godot a partir de um pack da CraftPix descrito num modulo.

O que ele faz, e que nao da pra fazer na mao no editor:
  * aponta pra Tiled_files/ (grade de 16px) e nao pra PNG/ (vitrine desalinhada)
  * liga a animacao LENDO o .tmx: quais tiles animam, com quantos quadros, em
    que passo e com que duracao — nada disso e chute
  * joga fora as linhas que so existem como quadro de outro tile (sem isso o
    mesmo tile aparece varias vezes no atlas)
  * escreve o terreno a partir da tabela transcrita a mao (autotile_blocks.py),
    um tile por mascara por construcao
  * traz as pecas ja montadas pelo artista (penhasco, parede) como TileMapPattern

O pack e um modulo com: ROOT, PACK, TMX, OUT, SHEETS, BLOCKS, TERRAINS e
ELEVATION_LAYERS. Ver forest_sheets.py e cave_sheets.py.
"""
import os

from PIL import Image

import autotile_blocks
import patterns_from_tmx
import tmx_reader
from autotile_blocks import BITS

TILE = 16
PROJECT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TILESETS = os.path.join(PROJECT, "tilesets")
MAX_PATTERNS = 16


def occupied(image):
    """Coordenadas (col, row) dos tiles que tem algum pixel."""
    cols, rows = image.width // TILE, image.height // TILE
    px = image.load()
    live = []
    for row in range(rows):
        for col in range(cols):
            for y in range(row * TILE, row * TILE + TILE):
                if any(px[x, y][3] for x in range(col * TILE, col * TILE + TILE)):
                    live.append((col, row))
                    break
    return live


def terrain_table(pack, source_of):
    """{(source_id, col, row): (terreno, mascara)} vindo da tabela transcrita."""
    keep = {}
    for block in pack.BLOCKS:
        source_id = source_of[block["file"]]
        for (col, row), mask in autotile_blocks.expand(
                block["island"], block.get("inner"), block.get("ring")).items():
            keep[(source_id, col, row)] = (block["terrain"], mask)
    return keep


def emit_animation(lines, key, plan):
    """Animacao de um tile no formato do Godot: coluna reta com separacao."""
    frames, stride, durations = plan
    base = durations[0]
    lines.append(f"{key}/animation_columns = 1")
    lines.append(f"{key}/animation_separation = Vector2i(0, {stride - 1})")
    lines.append(f"{key}/animation_speed = {1000.0 / base:.4f}")
    lines.append(f"{key}/animation_frames_count = {frames}")
    for i, duration in enumerate(durations):
        if duration != base:
            lines.append(f"{key}/animation_frame_{i}/duration = {duration / base:.4f}")


def emit_source(sheet, source_id, tiles, keep):
    plans, _frame_rows = sheet["_anim"]
    lines = [f'[sub_resource type="TileSetAtlasSource" id="Atlas_{sheet["id"]}"]',
             f'texture = ExtResource("tex_{sheet["id"]}")',
             f"texture_region_size = Vector2i({TILE}, {TILE})"]
    for col, row in tiles:
        key = f"{col}:{row}"
        if (col, row) in plans:
            emit_animation(lines, key, plans[(col, row)])
        lines.append(f"{key}/0 = 0")
        chosen = keep.get((source_id, col, row))
        if not chosen:
            continue
        terrain, mask = chosen
        lines.append(f"{key}/0/terrain_set = 0")
        lines.append(f"{key}/0/terrain = {terrain}")
        for name, on in zip(BITS, mask):
            if on:
                lines.append(f"{key}/0/terrains_peering_bit/{name} = {terrain}")
    return lines


def emit_patterns(pack, tiled, source_of, emitted):
    """Pecas ja montadas pelo artista, prontas pra colar.

    Uma peca pode misturar folhas (no Forest o penhasco usa Ground_grass e
    spots_rock juntos), entao cada celula carrega o seu source.
    """
    subs, refs, blocks = [], [], []
    for layer_name in pack.ELEVATION_LAYERS:
        cells = tiled.layers.get(layer_name)
        if not cells:
            continue
        for group in patterns_from_tmx.components(cells):
            xs = [p[0] for p in group]
            ys = [p[1] for p in group]
            w, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
            if len(group) < patterns_from_tmx.MIN_CELLS:
                continue
            if w > patterns_from_tmx.MAX_SIDE or h > patterns_from_tmx.MAX_SIDE:
                continue
            block, ok = {}, True
            for (x, y) in group:
                tileset, local = tiled.owner(cells[(x, y)])
                source_id = source_of.get(tileset.image) if tileset else None
                coords = tileset.coords(local) if tileset else None
                if source_id is None or coords not in emitted[source_id]:
                    ok = False
                    break
                block[(x - min(xs), y - min(ys))] = (source_id, coords)
            if ok and block:
                blocks.append(block)

    blocks.sort(key=lambda b: -len(b))
    for i, block in enumerate(blocks[:MAX_PATTERNS]):
        data = []
        for (dx, dy), (source_id, (ax, ay)) in sorted(block.items()):
            data += [dx | (dy << 16), source_id | (ax << 16), ay]
        subs.append(f'[sub_resource type="TileMapPattern" id="Pattern_{i}"]')
        subs.append("tile_data = PackedInt32Array(" + ", ".join(str(v) for v in data) + ")")
        subs.append("")
        refs.append(f'pattern_{i} = SubResource("Pattern_{i}")')
    return subs, refs


def build(pack):
    directory = os.path.join(TILESETS, pack.PACK)
    out_path = os.path.join(TILESETS, pack.OUT)
    tiled = tmx_reader.load(os.path.join(directory, pack.TMX))
    by_image = {t.image: t for t in tiled.tilesets}
    source_of = {sheet["file"]: i for i, sheet in enumerate(pack.SHEETS)}
    keep = terrain_table(pack, source_of)

    images = {}
    for sheet in pack.SHEETS:
        images[sheet["file"]] = Image.open(
            os.path.join(directory, sheet["file"])).convert("RGBA")
        tileset = by_image.get(sheet["file"])
        sheet["_anim"] = (tmx_reader.animation_plan(
            tileset, images[sheet["file"]].height // TILE)
            if tileset is not None else ({}, set()))

    ext, sources, refs, emitted = [], [], [], {}
    for source_id, sheet in enumerate(pack.SHEETS):
        plans, frame_rows = sheet["_anim"]
        tiles = [(c, r) for c, r in occupied(images[sheet["file"]])
                 if r not in frame_rows or (c, r) in plans]
        emitted[source_id] = set(tiles)
        ext.append(f'[ext_resource type="Texture2D" path="{pack.ROOT}/{sheet["file"]}" '
                   f'id="tex_{sheet["id"]}"]')
        sources += emit_source(sheet, source_id, tiles, keep) + [""]
        refs.append(f'sources/{source_id} = SubResource("Atlas_{sheet["id"]}")')
        mine = sum(1 for k in keep if k[0] == source_id)
        print(f"  {sheet['file']:26s} {len(tiles):4d} tiles  {len(plans):3d} animados"
              f"{f'  {mine:3d} de terreno' if mine else ''}")

    missing = [k for k in keep if k[1:] not in emitted[k[0]]]
    if missing:
        raise SystemExit(f"tile de terreno fora do atlas: {sorted(missing)[:5]}")

    pattern_subs, pattern_refs = emit_patterns(pack, tiled, source_of, emitted)

    out = ['[gd_resource type="TileSet" format=3]', ""]
    out += ext + [""] + sources + pattern_subs
    out += ["[resource]", f"tile_size = Vector2i({TILE}, {TILE})",
            "terrain_set_0/mode = 0"]
    for i, (name, color) in enumerate(pack.TERRAINS):
        out.append(f'terrain_set_0/terrain_{i}/name = "{name}"')
        out.append(f"terrain_set_0/terrain_{i}/color = {color}")
    out += refs + pattern_refs + [""]

    with open(out_path, "w") as fh:
        fh.write("\n".join(out))

    print()
    for i, (name, _c) in enumerate(pack.TERRAINS):
        tiles = [m for t, m in keep.values() if t == i]
        print(f"  terreno {i} {name:18s} {len(set(tiles)):2d} mascaras, {len(tiles):2d} tiles")
    print(f"\nescrito {out_path}")
    print(f"  fontes: {len(pack.SHEETS)}  padroes: {len(pattern_refs)}")
