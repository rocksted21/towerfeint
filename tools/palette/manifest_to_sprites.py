#!/usr/bin/env python3
"""manifest_to_sprites.py — otimização de memória das torres (2026-09-11).

Le o manifest.json produzido por tools/palette/tower_level_sprite_dump.gd
(TileMapLayer -> tiles usados, recortados em PNG) e imprime o bloco de texto
.tscn (ext_resource Texture2D + node Sprite2D por célula, centered=false,
position = local_pos - texture_origin — formula validada visualmente contra
o TileMapLayer original, ver docs/notas/tools__palette__tower_level_sprite_dump.md)
pronto pra colar num arquivo de cena de nivel de torre.

So GERA O BLOCO DE TILES. Colisao/marcadores/AnimatedSprite2D que existiam
fora do TileMapLayer original continuam sendo copiados a mao pro arquivo
final -- este script nao sabe nada sobre eles.

Uso:
    python3 manifest_to_sprites.py <manifest.json> <res_prefix_png> \
        [--id-start N] [--ext-id-start N] [--name-prefix P]

`res_prefix_png` e o prefixo res:// pra frente dos caminhos de PNG que estao
no manifest (o manifest guarda caminho relativo ao projeto, ja em res://
se comecar com "tilesets/..." -- o script so garante o "res://" na frente).
"""
import json
import sys
import argparse


def res_path(p: str) -> str:
    if p.startswith("res://"):
        return p
    return "res://" + p.lstrip("/")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("manifest")
    ap.add_argument("--id-start", type=int, default=1)
    ap.add_argument("--name-prefix", default="")
    args = ap.parse_args()

    with open(args.manifest, "r", encoding="utf-8") as f:
        manifest = json.load(f)

    png_to_id = {}
    ext_lines = []
    next_id = args.id_start
    node_lines = []

    for layer in manifest["layers"]:
        for cell in layer["cells"]:
            png = res_path(cell["png"])
            if png not in png_to_id:
                eid = "t%d" % next_id
                next_id += 1
                png_to_id[png] = eid
                ext_lines.append('[ext_resource type="Texture2D" path="%s" id="%s"]' % (png, eid))

    seen_names = {}
    for layer in manifest["layers"]:
        for cell in layer["cells"]:
            png = res_path(cell["png"])
            eid = png_to_id[png]
            base_name = "%s%s" % (args.name_prefix, eid)
            n = seen_names.get(base_name, 0)
            seen_names[base_name] = n + 1
            node_name = base_name if n == 0 else "%s_%d" % (base_name, n + 1)
            ox = cell["texture_origin"]["x"]
            oy = cell["texture_origin"]["y"]
            lx = cell["local_pos"]["x"]
            ly = cell["local_pos"]["y"]
            px = lx - ox
            py = ly - oy
            px = int(px) if float(px).is_integer() else px
            py = int(py) if float(py).is_integer() else py
            node_lines.append('[node name="%s" type="Sprite2D" parent="."]' % node_name)
            node_lines.append("position = Vector2(%s, %s)" % (px, py))
            node_lines.append("centered = false")
            node_lines.append('texture = ExtResource("%s")' % eid)
            node_lines.append("")

    print("\n".join(ext_lines))
    print()
    print("\n".join(node_lines).rstrip())


if __name__ == "__main__":
    main()
