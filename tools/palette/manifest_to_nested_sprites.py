#!/usr/bin/env python3
"""manifest_to_nested_sprites.py -- otimizacao de memoria das torres (2026-09-11).

Como manifest_to_sprites.py, mas preserva a ARVORE original: cada
TileMapLayer do manifest (pode haver varios, aninhados -- ver
tower_level_sprite_dump.gd, que anda recursivo) vira um Node2D do MESMO
nome/posicao/escala no MESMO caminho relativo, com um Sprite2D por celula
dele (so as celulas DAQUELE layer, nao dos filhos). Colisao/instancias que
penduravam no TileMapLayer original (Area2D, PackedScene) continuam por
conta de quem monta o arquivo final -- este script so cobre os nos que
eram TileMapLayer.

Uso:
    python3 manifest_to_nested_sprites.py <manifest.json> <strip_prefix>

`strip_prefix` e removido do "path" de cada layer antes de virar o novo
caminho relativo (ex.: "torre1/torre1/" pra sobrar so "Nivel2/CAIXA2/Arma1").
"""
import json
import sys


def res_path(p: str) -> str:
    if p.startswith("res://"):
        return p
    return "res://" + p.lstrip("/")


def fnum(v):
    return int(v) if float(v).is_integer() else v


def main() -> None:
    manifest_path = sys.argv[1]
    strip_prefix = sys.argv[2] if len(sys.argv) > 2 else ""

    with open(manifest_path, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    ext_lines = []
    node_lines = []
    png_to_id = {}
    next_id = 1

    for layer in manifest["layers"]:
        rel_path = layer["path"]
        if strip_prefix and rel_path.startswith(strip_prefix):
            rel_path = rel_path[len(strip_prefix):]
        if "/" in rel_path:
            parent_path, node_name = rel_path.rsplit("/", 1)
        else:
            parent_path, node_name = ".", rel_path

        pos = layer["position"]
        scale = layer["scale"]
        node_lines.append('[node name="%s" type="Node2D" parent="%s"]' % (node_name, parent_path))
        if pos["x"] != 0.0 or pos["y"] != 0.0:
            node_lines.append("position = Vector2(%s, %s)" % (fnum(pos["x"]), fnum(pos["y"])))
        if scale["x"] != 1.0 or scale["y"] != 1.0:
            node_lines.append("scale = Vector2(%s, %s)" % (fnum(scale["x"]), fnum(scale["y"])))
        if layer.get("z_index", 0) != 0:
            node_lines.append("z_index = %d" % layer["z_index"])
        node_lines.append("")

        seen_names = {}
        for cell in layer["cells"]:
            png = res_path(cell["png"])
            if png not in png_to_id:
                eid = "t%d" % next_id
                next_id += 1
                png_to_id[png] = eid
                ext_lines.append('[ext_resource type="Texture2D" path="%s" id="%s"]' % (png, eid))
            eid = png_to_id[png]
            base_name = eid
            n = seen_names.get(base_name, 0)
            seen_names[base_name] = n + 1
            sprite_name = base_name if n == 0 else "%s_%d" % (base_name, n + 1)
            ox, oy = cell["texture_origin"]["x"], cell["texture_origin"]["y"]
            lx, ly = cell["local_pos"]["x"], cell["local_pos"]["y"]
            px, py = fnum(lx - ox), fnum(ly - oy)
            node_lines.append('[node name="%s" type="Sprite2D" parent="%s"]' % (sprite_name, rel_path))
            node_lines.append("position = Vector2(%s, %s)" % (px, py))
            node_lines.append("centered = false")
            node_lines.append('texture = ExtResource("%s")' % eid)
            node_lines.append("")

    print("\n".join(ext_lines))
    print()
    print("\n".join(node_lines).rstrip())


if __name__ == "__main__":
    main()
