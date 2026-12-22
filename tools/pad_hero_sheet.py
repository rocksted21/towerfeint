#!/usr/bin/env python3
"""CLI: iguala a CONTAGEM DE QUADROS de uma folha de skin à do herói base.

Por que existe: a partida lê quantos quadros uma animação tem do herói base
(`troop_visuals.gd` -> `HERO_AVATAR_ART[tipo]["frames"]`), não da skin. Se a
folha da skin tem menos quadros que o base, a partida pede um quadro que não
existe e desenha vazio. Aqui a folha cresce repetindo o ÚLTIMO quadro de cada
linha até bater a contagem -- o que vale pra pose que TERMINA parada (vitória,
morte, atordoado). Pra animação em laço (andar), gere os quadros de verdade no
PixelLab em vez de usar isto.

Uso:

    python3 tools/pad_hero_sheet.py scenes/herois/Orc/skins/pantano/orc_victory.png 9

Ver docs/notas/arte__skins_heroi.md.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image


def pad(sheet_path: Path, target_frames: int) -> tuple[int, int]:
    """Cresce a folha até `target_frames` colunas repetindo a última. Devolve (antes, depois)."""
    im = Image.open(sheet_path).convert("RGBA")
    frame = im.height // 3  # 3 linhas: sul / norte / lado
    have = im.width // frame
    if have >= target_frames:
        return have, have
    out = Image.new("RGBA", (frame * target_frames, im.height), (0, 0, 0, 0))
    out.paste(im, (0, 0))
    last = im.crop((frame * (have - 1), 0, frame * have, im.height))
    for i in range(have, target_frames):
        out.paste(last, (frame * i, 0))
    out.save(sheet_path)
    return have, target_frames


def main(argv: list[str]) -> int:
    if len(argv) != 2:
        print(__doc__, file=sys.stderr)
        return 1
    path = Path(argv[0])
    if not path.is_file():
        print(f"folha não encontrada: {path}", file=sys.stderr)
        return 1
    before, after = pad(path, int(argv[1]))
    print(f"{path.name}: {before} -> {after} quadros")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
