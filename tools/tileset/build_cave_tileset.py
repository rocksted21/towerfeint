#!/usr/bin/env python3
"""Gera tilesets/Claude_Cave.tres do zero a partir do pack Glowing Cave.

    python3 tools/tileset/build_cave_tileset.py

Conferir SEM abrir o editor (faca sempre — contar mascara nao prova nada):

    python3 tools/tileset/preview_terrain.py tilesets/Claude_Cave.tres /tmp/p.png

A mecanica toda mora em tileset_builder.py; o que e do pack, em cave_sheets.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cave_sheets                                              # noqa: E402
import tileset_builder                                          # noqa: E402

if __name__ == "__main__":
    tileset_builder.build(cave_sheets)
