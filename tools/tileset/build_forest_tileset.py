#!/usr/bin/env python3
"""Gera tilesets/Claude_Forest.tres do zero a partir do pack Forest.

    python3 tools/tileset/build_forest_tileset.py

Conferir SEM abrir o editor (faca sempre — contar mascara nao prova nada):

    python3 tools/tileset/preview_terrain.py tilesets/Claude_Forest.tres /tmp/p.png

A mecanica toda mora em tileset_builder.py; o que e do Forest, em forest_sheets.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import forest_sheets                                            # noqa: E402
import tileset_builder                                          # noqa: E402

if __name__ == "__main__":
    tileset_builder.build(forest_sheets)
