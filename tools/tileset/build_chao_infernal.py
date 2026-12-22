#!/usr/bin/env python3
"""Gera o chao infernal ja pintado, copiando a geometria da arena do vampire.

    python3 tools/tileset/build_chao_infernal.py

Em vez de pintar tile a tile no editor, pega as MESMAS celulas que o
chao_vampire.tscn usa (campo de combate e zona de construcao) e resolve o
autotile do Cursed pra cada uma. Escreve num arquivo novo — nao encosta no
chao_infernal.tscn que ja existe.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import terrain_solver          # noqa: E402
import tilemap_data            # noqa: E402

PROJECT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MODEL = os.path.join(PROJECT, "scenes/terrenos/chao_vampire.tscn")
OUT = os.path.join(PROJECT, "scenes/terrenos/chao_infernal_novo.tscn")

# camada do vampire -> (nome novo, terreno, posicao, z_index, sobre_terra)
# A zona de construcao fica em cima do campo, entao nao pode usar tile com
# sombra de costa: a sombra viraria mancha preta sobre o chao de baixo.
PLAN = [
    ("chao_claro_COMBATE", "chao_claro_COMBATE", 0, "Vector2(0, 48)", -1, False),
    ("chao escuro_CONSTRUCAO", "chao_escuro_CONSTRUCAO", 1, "Vector2(0, 48)", None, True),
]


def main():
    layers = tilemap_data.decode(open(MODEL).read())
    libs, art = terrain_solver.build_library()

    out = ['[gd_scene load_steps=2 format=4]', "",
           '[ext_resource type="TileSet" path="res://tilesets/Cursed.tres" id="1_cursed"]',
           "", '[node name="chao_infernal" type="Node2D"]', ""]

    for i, (model_name, name, terrain, position, z_index, over_land) in enumerate(PLAN):
        if model_name not in layers:
            print(f"  aviso: {model_name} nao existe no modelo, pulando")
            continue
        shape = set(layers[model_name])
        cells = terrain_solver.solve(shape, terrain, libs, art, seed=i,
                                     over_land=over_land)
        out.append(f'[node name="{name}" type="TileMapLayer" parent="."]')
        if z_index is not None:
            out.append(f"z_index = {z_index}")
        out.append(f"position = {position}")
        out.append(f'tile_map_data = PackedByteArray("{tilemap_data.encode(cells)}")')
        out.append('tile_set = ExtResource("1_cursed")')
        out.append("")
        print(f"  {name}: {len(cells)} celulas (terreno {terrain})")

    with open(OUT, "w") as fh:
        fh.write("\n".join(out))
    print(f"escrito {OUT}")


if __name__ == "__main__":
    main()
