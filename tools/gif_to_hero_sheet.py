#!/usr/bin/env python3
"""CLI: GIFs por direção (PixelLab) -> spritesheet de herói do jogo.

Uso típico (Gorlas / herói orc), rodando de dentro de new-game-project/:

    python3 tools/gif_to_hero_sheet.py Orc

Isso lê scenes/herois/Orc/Sprites/*.gif, escreve orc_walk.png / orc_attack.png
/ ... na mesma pasta e imprime a entrada pronta pra hero_avatar_art.gd.

Opções:
    --src DIR          pasta dos GIFs (default: scenes/herois/<Hero>/Sprites)
    --out DIR          onde gravar os PNG   (default: igual --src)
    --prefix NOME      prefixo dos PNG e chave no HERO_AVATAR_ART (default: hero minúsculo)
    --frame-size N     força o lado do frame em N px (default: maior lado visto nos GIFs).
                       É a correção pra "ficou grande/pequeno demais em jogo": sobe o N e os
                       frames são recolados CENTRALIZADOS num canvas maior, sem tocar na arte.
    --mirror-side      espelha a linha do lado (use se a arte vier olhando pra direita;
                       o PixelLab "West" já vem pra esquerda, que é a convenção do jogo)
    --pad-mode last|blank   como completar direções com menos frames (default: last)
    --bg-key RRGGBB    trata essa cor como transparente (além da transparência do GIF)
    --only a,b         gera SÓ estas animações (ex.: --only stun,death). Sem isto o
                       conversor reescreve TODOS os PNG da pasta, inclusive os que já
                       foram ajustados na mão -- use sempre que estiver acrescentando
                       uma animação nova a um herói que já está no jogo.
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hero_sheets.gif_sheet_builder import build_all, discover, render_gd_entry


def _hex_color(text: str) -> tuple[int, int, int]:
    text = text.lstrip("#")
    if len(text) != 6:
        raise argparse.ArgumentTypeError("cor tem que ser RRGGBB")
    return tuple(int(text[i : i + 2], 16) for i in (0, 2, 4))  # type: ignore[return-value]


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("hero", nargs="?", default="Orc", help="nome da pasta em scenes/herois/ (default: Orc)")
    ap.add_argument("--src", type=Path, default=None)
    ap.add_argument("--out", type=Path, default=None)
    ap.add_argument("--prefix", default=None)
    ap.add_argument("--frame-size", type=int, default=None)
    ap.add_argument("--mirror-side", action="store_true")
    ap.add_argument("--pad-mode", choices=["last", "blank"], default="last")
    ap.add_argument("--bg-key", type=_hex_color, default=None)
    ap.add_argument("--only", default=None, help="lista separada por vírgula: só estas animações")
    args = ap.parse_args(argv)

    project_root = Path(__file__).resolve().parent.parent
    src = args.src or project_root / "scenes" / "herois" / args.hero / "Sprites"
    out = args.out or src
    prefix = args.prefix or args.hero.lower()

    if not src.is_dir():
        print(f"pasta não encontrada: {src}", file=sys.stderr)
        return 1
    out.mkdir(parents=True, exist_ok=True)

    print(f"lendo GIFs de: {src}")
    sources = discover(src)
    if not sources:
        print("nenhum GIF reconhecido (esperado nome tipo *_walk_south.gif, *_attack_west.gif).", file=sys.stderr)
        return 1

    if args.only:
        wanted = {a.strip() for a in args.only.split(",") if a.strip()}
        missing = wanted - set(sources)
        if missing:
            print(f"não achei GIF pra: {', '.join(sorted(missing))}", file=sys.stderr)
        sources = {a: src for a, src in sources.items() if a in wanted}
        if not sources:
            return 1

    frame_size, built = build_all(
        sources,
        frame_size_override=args.frame_size,
        mirror_side=args.mirror_side,
        pad_mode=args.pad_mode,
        bg_key=args.bg_key,
    )

    print(f"frame_size = {frame_size}px\n")
    for anim, sheet in sorted(built.items()):
        dest = out / f"{prefix}_{anim}.png"
        sheet.image.save(dest)
        miss = f"  (SEM linha: {', '.join(sheet.missing_rows)})" if sheet.missing_rows else ""
        print(f"  {dest.name}: {sheet.frame_count} frames/dir, {sheet.image.size[0]}x{sheet.image.size[1]}{miss}")

    print(render_gd_entry(prefix, out, frame_size, built))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
