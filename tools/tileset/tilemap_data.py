"""Le e escreve o `tile_map_data` de um TileMapLayer (Godot 4.4+).

Formato: uint16 de versao, depois 12 bytes por celula —
x, y (int16), source_id (uint16), atlas x, y (int16), alternativa (uint16).
"""
import base64
import re
import struct

FORMAT = 0
_LAYER_RE = re.compile(
    r'\[node name="([^"]+)" type="TileMapLayer"[^\]]*\](.*?)(?=\n\[node|\Z)', re.S)
_DATA_RE = re.compile(r'tile_map_data = PackedByteArray\("([^"]*)"\)')


def decode(text):
    """{nome_da_camada: {(x, y): (source_id, atlas_x, atlas_y, alt)}}"""
    layers = {}
    for match in _LAYER_RE.finditer(text):
        name, body = match.group(1), match.group(2)
        data = _DATA_RE.search(body)
        if not data:
            continue
        raw = base64.b64decode(data.group(1))
        cells = {}
        for i in range((len(raw) - 2) // 12):
            x, y, src, ax, ay, alt = struct.unpack_from("<hhHhhH", raw, 2 + i * 12)
            cells[(x, y)] = (src, ax, ay, alt)
        layers[name] = cells
    return layers


def encode(cells):
    raw = struct.pack("<H", FORMAT)
    for (x, y), (src, ax, ay, alt) in sorted(cells.items()):
        raw += struct.pack("<hhHhhH", x, y, src, ax, ay, alt)
    return base64.b64encode(raw).decode("ascii")
