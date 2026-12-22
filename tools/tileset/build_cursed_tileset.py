#!/usr/bin/env python3
"""Gera tilesets/Cursed.tres do zero a partir do pack Cursed Land.

    python3 tools/tileset/build_cursed_tileset.py

O que ele resolve, e que nao da pra fazer na mao no editor:
  * aponta pra Tiled_files/ (grade de 16px) e nao pra PNG/ (vitrine desalinhada)
  * liga a animacao de 6 quadros da agua/costa, empilhada na vertical
  * deduz os bits de autotile da costa medindo a arte pixel a pixel
  * traz as elevacoes ja montadas pelo artista como TileMapPattern
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cursed_sheets import ROOT, SHEETS, TERRAINS, TILE  # noqa: E402
from terrain_bits import (MAX_RED_INSIDE, NEIGHBORS, band_map,  # noqa: E402
                          pure_fill_tiles, tile_bits, tile_stats)
import patterns_from_tmx                                # noqa: E402

PROJECT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PACK = os.path.join(PROJECT, "tilesets/mapas/cursed-land-top-down-pixel-art-tileset/Tiled_files")
OUT = os.path.join(PROJECT, "tilesets/Cursed.tres")
GROUND_COLUMNS = 40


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
            else:
                continue
    return live


def emit_source(sheet, source_id):
    image = Image.open(os.path.join(PACK, sheet["file"])).convert("RGBA")
    anim = sheet["anim"]
    band_rows, land, water = set(), set(), set()
    for start, height in sheet["bands"]:
        band_rows |= set(range(start, start + height))
        band_land, band_water = band_map(image, (start, height))
        land |= band_land
        water |= band_water
    maps = (land, water)
    fills = pure_fill_tiles(image, sheet["fills"]) if sheet["fills"] else {}
    fill_terrain = {coords: variant
                    for variant, coords_list in fills.items()
                    for coords in coords_list}

    lines = [f'[sub_resource type="TileSetAtlasSource" id="Atlas_{sheet["id"]}"]',
             f'texture = ExtResource("tex_{sheet["id"]}")',
             f"texture_region_size = Vector2i({TILE}, {TILE})"]

    for col, row in occupied(image):
        if anim:
            frames, stride = anim
            # so o primeiro quadro vira tile; os demais sao frames dele
            if sheet["bands"]:
                if row not in band_rows:
                    continue
            elif row >= stride:
                continue
            span = (frames - 1) * stride * TILE + TILE
            if row * TILE + span > image.height:
                continue
            lines.append(f"{col}:{row}/animation_columns = 1")
            lines.append(f"{col}:{row}/animation_separation = Vector2i(0, {stride - 1})")
            lines.append(f"{col}:{row}/animation_speed = 1.0")
            lines.append(f"{col}:{row}/animation_frames_count = {frames}")
        lines.append(f"{col}:{row}/0 = 0")

        if (col, row) in fill_terrain:
            # miolo: chao puro, encaixa com qualquer vizinho do mesmo terreno
            terrain = fill_terrain[(col, row)]
            lines.append(f"{col}:{row}/0/terrain_set = 0")
            lines.append(f"{col}:{row}/0/terrain = {terrain}")
            for name in NEIGHBORS:
                lines.append(f"{col}:{row}/0/terrains_peering_bit/{name} = {terrain}")
            continue

        if row not in band_rows:
            continue
        bits = tile_bits(maps, image, col, row)
        if not bits:
            continue
        terrain, red = tile_stats(image, col, row)
        if all(bits.values()) and red > MAX_RED_INSIDE:
            continue  # miolo poluido de raiz vira ruido, o Godot sorteia todos
        lines.append(f"{col}:{row}/0/terrain_set = 0")
        lines.append(f"{col}:{row}/0/terrain = {terrain}")
        for name in NEIGHBORS:
            if bits[name]:
                lines.append(f"{col}:{row}/0/terrains_peering_bit/{name} = {terrain}")
    return lines


def emit_patterns():
    tmx = os.path.join(PACK, "Cursed_land.tmx")
    if not os.path.exists(tmx):
        return [], []
    ground_firstgid = 5773  # lido do proprio Cursed_land.tmx
    blocks = patterns_from_tmx.extract(tmx, ground_firstgid, GROUND_COLUMNS)[:16]
    subs, refs = [], []
    for i, (_name, block) in enumerate(blocks):
        data = []
        for (dx, dy), (ax, ay) in sorted(block.items()):
            data += [dx | (dy << 16), 0 | (ax << 16), ay]
        subs.append(f'[sub_resource type="TileMapPattern" id="Pattern_{i}"]')
        subs.append("tile_data = PackedInt32Array(" + ", ".join(str(v) for v in data) + ")")
        subs.append("")
        refs.append(f'pattern_{i} = SubResource("Pattern_{i}")')
    return subs, refs


def main():
    ext, sources, refs = [], [], []
    for source_id, sheet in enumerate(SHEETS):
        ext.append(f'[ext_resource type="Texture2D" path="{ROOT}/{sheet["file"]}" id="tex_{sheet["id"]}"]')
        sources += emit_source(sheet, source_id) + [""]
        refs.append(f'sources/{source_id} = SubResource("Atlas_{sheet["id"]}")')

    pattern_subs, pattern_refs = emit_patterns()

    out = ['[gd_resource type="TileSet" format=3]', ""]
    out += ext + [""] + sources + pattern_subs
    out += ["[resource]", f"tile_size = Vector2i({TILE}, {TILE})",
            "terrain_set_0/mode = 0"]
    for i, (name, color) in enumerate(TERRAINS):
        out.append(f'terrain_set_0/terrain_{i}/name = "{name}"')
        out.append(f"terrain_set_0/terrain_{i}/color = {color}")
    out += refs + pattern_refs + [""]

    with open(OUT, "w") as fh:
        fh.write("\n".join(out))
    print(f"escrito {OUT}")
    print(f"  fontes: {len(SHEETS)}  padroes de elevacao: {len(pattern_refs)}")


if __name__ == "__main__":
    main()
