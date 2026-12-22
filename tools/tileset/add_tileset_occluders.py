#!/usr/bin/env python3
"""Anexa uma oclusao de luz (occlusion_layer_0/polygon) a CADA tile que ja
existe nas fontes de OBJETO dos tilesets abaixo — o contorno da silhueta
(alpha) de cada objeto, pra ele projetar sombra das luzes 2D.

NAO cria tile novo, NAO mexe em terreno/animacao: so acrescenta linhas de
oclusao aos tiles ja ligados. Re-rodavel (regrava as linhas de oclusao).

    python3 tools/tileset/add_tileset_occluders.py

Depois: a luz que projeta precisa de `shadow_enabled = true`
(ver prop_glow.gd / vela2.tscn).
"""
import os
import re

from PIL import Image

PROJECT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# (arquivo .tres, [(id da sub_resource da fonte, PNG dela), ...])
JOBS = [
    ("tilesets/Cursed.tres", [
        ("TileSetAtlasSource_p06i4",
         "tilesets/mapas/cursed-land-top-down-pixel-art-tileset/PNG/Objects.png"),
    ]),
    ("tilesets/Crpita.tres", [
        ("TileSetAtlasSource_12gie",   # sources/4 — Objects_source.png
         "tilesets/mapas/undead-land-objects-pixel-art/PNG/Objects_source.png"),
        ("TileSetAtlasSource_aw54b",   # sources/5 — Objects.png
         "tilesets/undead-tileset-top-down-pixel-art/PNG/Objects.png"),
    ]),
]

ALPHA_MIN = 24   # pixel conta como "cheio" acima deste alpha
STEP = 2         # amostra a cada 2px -> poligono leve


def hull(region):
    """Convex hull (monotone chain) dos cantos de pixel opaco de uma RGBA."""
    px = region.load()
    w, h = region.size
    pts = set()
    for y in range(0, h, STEP):
        for x in range(0, w, STEP):
            if px[x, y][3] >= ALPHA_MIN:
                pts.update({(x, y), (min(x + STEP, w), y),
                            (x, min(y + STEP, h)),
                            (min(x + STEP, w), min(y + STEP, h))})
    if len(pts) < 3:
        return None
    pts = sorted(pts)

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower = []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    upper = []
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def tile_size_of(lines):
    for ln in lines:
        m = re.match(r"^tile_size = Vector2i\((\d+), (\d+)\)$", ln)
        if m:
            return int(m.group(1))
    return 16  # padrao do Godot


def process_source(lines, subres_id, png_path, tile):
    """Devolve novas `lines` com occlusion_layer_0/polygon em cada tile da
    fonte `subres_id`, medindo a silhueta em `png_path`."""
    img = Image.open(os.path.join(PROJECT, png_path)).convert("RGBA")
    start = next(i for i, ln in enumerate(lines)
                 if ln.startswith("[sub_resource") and subres_id in ln)
    end = next((i for i in range(start + 1, len(lines))
                if lines[i].startswith("[")), len(lines))

    # region size da fonte (senao, tile_size)
    region = tile
    for i in range(start, end):
        m = re.match(r"^texture_region_size = Vector2i\((\d+), (\d+)\)$", lines[i])
        if m:
            region = int(m.group(1))

    tile_re = re.compile(r"^(\d+):(\d+)/0 = 0$")
    out, done = [], 0
    for i, ln in enumerate(lines):
        out.append(ln)
        if not (start < i < end):
            continue
        m = tile_re.match(ln)
        if not m:
            continue
        col, row = int(m.group(1)), int(m.group(2))
        w = h = 1
        ox = oy = 0
        for j in range(max(start, i - 14), i):
            s = lines[j]
            sm = re.match(rf"^{col}:{row}/size_in_atlas = Vector2i\((\d+), (\d+)\)$", s)
            if sm:
                w, h = int(sm.group(1)), int(sm.group(2))
            om = re.match(rf"^{col}:{row}/0/texture_origin = Vector2i\((-?\d+), (-?\d+)\)$", s)
            if om:
                ox, oy = int(om.group(1)), int(om.group(2))
        box = (col * region, row * region, (col + w) * region, (row + h) * region)
        if box[2] > img.width or box[3] > img.height:
            continue
        poly = hull(img.crop(box))
        if not poly:
            continue
        cx, cy = w * region / 2.0, h * region / 2.0
        flat = []
        for pxi, pyi in poly:
            flat.append(round(pxi - cx - ox, 1))
            flat.append(round(pyi - cy - oy, 1))
        out.append(f"{col}:{row}/0/occlusion_layer_0/polygon = "
                   f"PackedVector2Array({', '.join(str(v) for v in flat)})")
        done += 1
    return out, done


def main():
    for tres_rel, sources in JOBS:
        tres = os.path.join(PROJECT, tres_rel)
        lines = open(tres).read().split("\n")
        # limpa oclusao antiga do arquivo inteiro ANTES (re-rodavel)
        lines = [ln for ln in lines if "/occlusion_layer_0/" not in ln]
        tile = tile_size_of(lines)
        total = 0
        for subres_id, png in sources:
            lines, done = process_source(lines, subres_id, png, tile)
            total += done
            print(f"  {tres_rel}  {subres_id}: {done} tiles")
        res_i = lines.index("[resource]")
        if not any(ln.startswith("occlusion_layer_0/") for ln in lines):
            lines.insert(res_i + 1, "occlusion_layer_0/light_mask = 1")
        open(tres, "w").write("\n".join(lines))
        print(f"{tres_rel}: {total} oclusoes escritas")


if __name__ == "__main__":
    main()
