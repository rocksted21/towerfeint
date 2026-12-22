#!/usr/bin/env python3
"""CLI: export 'PNG sequence' do PixelLab (metadata.json + Idle/animations/
<Anim>/<direção>/frame_NNN.png) -> spritesheet de herói do jogo.

Irmão de gif_to_hero_sheet.py -- MESMA saída (um PNG por animação, linha
0=sul/1=norte/2=lado, ver hero_sheets/gif_sheet_builder.py), fonte diferente:
o Vampiro (Velara) veio exportado como pasta de frames + metadata.json em vez
de um GIF por direção.

Uso típico, rodando de dentro de new-game-project/:

    python3 tools/pixellab_seq_to_hero_sheet.py \\
        "scenes/herois/Vampire/sprites/chibi_pixel_character_two_heads/metadata.json" \\
        --out scenes/herois/Vampire/sprites --prefix vampire

Opções: ver gif_to_hero_sheet.py --help (mesmos --frame-size/--mirror-side/--pad-mode).
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hero_sheets.gif_sheet_builder import build_sheet, discover_metadata, load_png_frames, render_gd_entry
from hero_sheets.paleta_mestra import limpa


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("metadata", type=Path, help="caminho do metadata.json exportado pelo PixelLab")
    ap.add_argument("--out", type=Path, required=True, help="pasta onde gravar os PNG")
    ap.add_argument("--prefix", required=True, help="prefixo dos PNG e chave no HERO_AVATAR_ART")
    ap.add_argument("--frame-size", type=int, default=None)
    ap.add_argument("--mirror-side", action="store_true")
    ap.add_argument("--pad-mode", choices=["last", "blank"], default="last")
    ap.add_argument("--state", type=int, default=0, help="qual estado do export usar: 0 = herói base, 1+ = skins (create_character_state)")
    ap.add_argument("--limpa", action="store_true", help="tira o contorno preto e encaixa na paleta-mestra (hero_sheets/paleta_mestra.py)")
    args = ap.parse_args(argv)

    if not args.metadata.is_file():
        print(f"metadata.json não encontrado: {args.metadata}", file=sys.stderr)
        return 1

    sources = discover_metadata(args.metadata, args.state)
    if not sources:
        print("nenhuma animação reconhecida no metadata.json.", file=sys.stderr)
        return 1

    cache: dict[str, dict[str, list]] = {}
    native = 0
    for anim, by_dir in sources.items():
        cache[anim] = {}
        for direction, paths in by_dir.items():
            frames = load_png_frames(paths)
            if args.limpa:
                frames = [limpa(f) for f in frames]
            cache[anim][direction] = frames
            for f in frames:
                native = max(native, f.width, f.height)
    frame_size = args.frame_size or native
    if args.frame_size and args.frame_size < native:
        print(f"  ! --frame-size {args.frame_size} é menor que o frame nativo ({native}px); a arte vai ser recortada")

    args.out.mkdir(parents=True, exist_ok=True)
    built = {}
    for anim, frames_by_dir in cache.items():
        built[anim] = build_sheet(anim, frames_by_dir, frame_size, args.mirror_side, args.pad_mode)

    print(f"frame_size = {frame_size}px\n")
    for anim, sheet in sorted(built.items()):
        dest = args.out / f"{args.prefix}_{anim}.png"
        sheet.image.save(dest)
        miss = f"  (SEM linha: {', '.join(sheet.missing_rows)})" if sheet.missing_rows else ""
        print(f"  {dest.name}: {sheet.frame_count} frames/dir, {sheet.image.size[0]}x{sheet.image.size[1]}{miss}")

    print(render_gd_entry(args.prefix, args.out, frame_size, built))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
