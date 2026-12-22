"""Extrai as elevacoes ja montadas pelo artista no mapa de exemplo do pack.

As elevacoes do Cursed Land nao sao autotile: sao pecas de varios tiles com o
topo ondulado. Em vez de tentar montar na mao, copiamos os agrupamentos que o
proprio CraftPix montou no Cursed_land.tmx e viram TileMapPattern no TileSet.
"""
import base64
import struct
import xml.etree.ElementTree as ET
import zlib

LAYERS = ("elevated_space", "elevated_space2", "elevated_space3",
          "elevated_space_corners")
MIN_CELLS = 3
MAX_SIDE = 40


def _decode(layer):
    cells = {}
    for chunk in layer.find("data").findall("chunk"):
        x0, y0, w, _h = (int(chunk.get(k)) for k in ("x", "y", "width", "height"))
        raw = zlib.decompress(base64.b64decode(chunk.text.strip()))
        gids = struct.unpack("<%dI" % (len(raw) // 4), raw)
        for i, gid in enumerate(gids):
            if gid:
                cells[(x0 + i % w, y0 + i // w)] = gid
    return cells


def components(cells):
    seen, out = set(), []
    for start in cells:
        if start in seen:
            continue
        stack, group = [start], []
        seen.add(start)
        while stack:
            x, y = stack.pop()
            group.append((x, y))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + dx, y + dy)
                if n in cells and n not in seen:
                    seen.add(n)
                    stack.append(n)
        out.append(group)
    return out


def extract(tmx_path, ground_firstgid, ground_columns):
    """Devolve [(nome, {(dx,dy): (atlas_col, atlas_row)})] das pecas de elevacao."""
    root = ET.parse(tmx_path).getroot()
    found = []
    for layer in root.findall("layer"):
        name = layer.get("name")
        if name not in LAYERS:
            continue
        cells = _decode(layer)
        for group in components(cells):
            xs = [p[0] for p in group]
            ys = [p[1] for p in group]
            w, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
            if len(group) < MIN_CELLS or w > MAX_SIDE or h > MAX_SIDE:
                continue
            block = {}
            ok = True
            for (x, y) in group:
                local = cells[(x, y)] - ground_firstgid
                if local < 0:
                    ok = False
                    break
                block[(x - min(xs), y - min(ys))] = (local % ground_columns,
                                                     local // ground_columns)
            if ok and block:
                found.append((f"{name}_{len(found)}", block))
    found.sort(key=lambda p: -len(p[1]))
    return found
