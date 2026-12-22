#!/usr/bin/env python3
"""CLI: recolore um sprite pra uma paleta rica SEM achatar o sombreamento.

Nasceu do problema que apareceu tentando fazer isso na mão no Aseprite: o
"Replace Color" troca cor exata por cor exata, e com tolerância alta ele não
sabe distinguir "sombra/luz da MESMA cor" de "cor diferente" -- levanta a
tolerância pra pegar tudo de uma vez e a imagem fica chapada, sem
profundidade.

Este script entende a ORDEM: agrupa as cores do sprite ATUAL por família de
matiz (mesma lógica de expand_palette.py), ordena cada família por
luminosidade (escuro -> claro), faz o mesmo com as cores de uma imagem de
REFERÊNCIA mais rica, casa família com família (pelo matiz mais parecido) e
troca CADA DEGRAU pelo degrau de MESMA POSIÇÃO relativa na família rica --
o pixel mais escuro da asa vira o mais escuro do roxo rico, o mais claro vira
o mais claro, mantendo a mesma ORDEM (logo, a mesma sensação de sombra/luz),
só que usando as cores novas.

Uso típico (dentro de new-game-project/):

    python3 tools/palette/recolor_with_ramp.py \\
        --old scenes/herois/Vampire/sprites/vampire_idle.png \\
              scenes/herois/Vampire/sprites/vampire_walk.png \\
              scenes/herois/Vampire/sprites/vampire_attack.png \\
        --new tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires3/Idle/Vampires3_Idle_full.png \\
              tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires3/Walk/Vampires3_Walk_full.png \\
              tilesets/enemys/vampire-4-direction-pixel-character-sprite-pack/PNG/Vampires3/Attack/Vampires3_Attack_full.png \\
        --recolor scenes/herois/Vampire/sprites/vampire_idle.png \\
                  scenes/herois/Vampire/sprites/vampire_walk.png \\
                  scenes/herois/Vampire/sprites/vampire_attack.png \\
        --suffix _rico

`--old`  = de onde vêm as cores ATUAIS (o que já existe no herói).
`--new`  = de onde vem a paleta RICA de referência (ex.: o craftpix nível 3).
`--recolor` = quais arquivos recolorir de verdade (pode ser os mesmos de
              --old, ou outros -- ex.: recolorir o attack usando a ordem
              aprendida do idle+walk).
`--suffix` = sufixo do nome do arquivo de saída (NUNCA sobrescreve o
             original -- gera "vampire_idle_rico.png" do lado).
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from expand_palette import _extract_colors, _hue_deg, _to_hls, cluster_by_hue

from PIL import Image


def _cluster_sorted_by_l(colors: list[tuple[int, int, int]], hue_gap: float, max_span: float):
    clusters = cluster_by_hue(colors, hue_gap, max_span)
    return [sorted(c, key=lambda rgb: _to_hls(rgb)[1]) for c in clusters]


def _avg_hue(cluster: list[tuple[int, int, int]]) -> float:
    # média circular simples (funciona bem o bastante pra famílias já
    # estreitas, que é o caso aqui -- max_span pequeno).
    return sum(_hue_deg(c) for c in cluster) / len(cluster)


## Cor quase sem saturação (contorno preto/cinza) OU muito clara (brilho
## quase branco -- mesmo com um pouquinho de matiz, tipo o lavanda pálido da
## pele da Velara, o matiz DELE é ruído: qualquer luz raspando de leste pra
## oeste muda esse matiz um monte sem a cor "parecer" diferente pro olho) não
## tem matiz confiável -- é ambíguo demais pra "casar família", e casar
## errado troca pele clara por azul do nada (foi o que aconteceu na 1ª
## tentativa com a Velara: o rosto virou uma armadura azul). Essas ficam de
## fora do remapeamento -- melhor manter a cor original do que arriscar uma
## família aleatória.
NEUTRAL_SATURATION = 0.15
NEUTRAL_LIGHTNESS = 0.85


def build_mapping(
    old_colors: list[tuple[int, int, int]],
    new_colors: list[tuple[int, int, int]],
    hue_gap: float,
    max_span: float,
) -> dict[tuple[int, int, int], tuple[int, int, int]]:
    old_clusters = _cluster_sorted_by_l(old_colors, hue_gap, max_span)
    new_clusters = _cluster_sorted_by_l(new_colors, hue_gap, max_span)
    if not new_clusters:
        return {}

    chromatic_new = [nc for nc in new_clusters if sum(_to_hls(c)[2] for c in nc) / len(nc) >= NEUTRAL_SATURATION] or new_clusters

    mapping: dict[tuple[int, int, int], tuple[int, int, int]] = {}
    for old_cluster in old_clusters:
        # o "neutro" é decidido POR COR, não pela família inteira -- uma
        # família pode ter, junto com o roxo de verdade, um brilho quase
        # branco que só está ali porque o matiz dele (calculado sobre quase
        # nenhuma saturação) por acaso caiu perto. Se decidisse pela MÉDIA
        # da família, esse branco arrastava a média pra cima e acabava
        # remapeado igual o resto -- foi o bug real da 1ª tentativa (o
        # rosto continuava virando azul mesmo com o filtro).
        def _is_neutral(c: tuple[int, int, int]) -> bool:
            _h, l, s = _to_hls(c)
            return s < NEUTRAL_SATURATION or l > NEUTRAL_LIGHTNESS

        chromatic = [c for c in old_cluster if not _is_neutral(c)]
        neutral = [c for c in old_cluster if _is_neutral(c)]
        for rgb in neutral:
            mapping[rgb] = rgb
        if not chromatic:
            continue
        old_hue = _avg_hue(chromatic)
        # família nova mais parecida em matiz (distância circular) -- só
        # entre famílias novas que TAMBÉM tenham cor de verdade (senão uma
        # família neutra da referência podia virar o "match" de tudo).
        best = min(chromatic_new, key=lambda nc: abs(((_avg_hue(nc) - old_hue + 180.0) % 360.0) - 180.0))
        n = len(chromatic)
        m = len(best)
        for i, rgb in enumerate(chromatic):
            # mapeia a POSIÇÃO relativa (0=mais escuro da família,
            # 1=mais claro) pro degrau de mesma posição relativa na família
            # rica -- é isso que preserva a ordem escuro->claro.
            j = 0 if m == 1 else round(i / max(1, n - 1) * (m - 1))
            mapping[rgb] = best[j]
    return mapping


def apply_mapping(image_path: Path, mapping: dict[tuple[int, int, int], tuple[int, int, int]], out_path: Path) -> None:
    im = Image.open(image_path).convert("RGBA")
    px = im.load()
    w, h = im.size
    cache: dict[tuple[int, int, int], tuple[int, int, int]] = {}
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            key = (r, g, b)
            new_rgb = mapping.get(key)
            if new_rgb is None:
                new_rgb = cache.get(key)
                if new_rgb is None:
                    # cor que não bateu exata com nenhuma da lista original
                    # (raro -- pixel de anti-aliasing na borda) -- pega a
                    # mais PARECIDA já mapeada.
                    new_rgb = min(mapping.items(), key=lambda kv: sum((a1 - b1) ** 2 for a1, b1 in zip(kv[0], key)))[1]
                    cache[key] = new_rgb
            px[x, y] = (new_rgb[0], new_rgb[1], new_rgb[2], a)
    im.save(out_path)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--old", type=Path, nargs="+", required=True)
    ap.add_argument("--new", type=Path, nargs="+", required=True)
    ap.add_argument("--recolor", type=Path, nargs="+", required=True)
    ap.add_argument("--suffix", default="_rico")
    ap.add_argument("--hue-gap", type=float, default=8.0)
    ap.add_argument("--max-span", type=float, default=16.0)
    args = ap.parse_args(argv)

    old_colors = _extract_colors(args.old)
    new_colors = _extract_colors(args.new)
    mapping = build_mapping(old_colors, new_colors, args.hue_gap, args.max_span)

    print(f"{len(old_colors)} cores atuais -> mapeadas em cima de {len(new_colors)} cores de referência\n")

    for path in args.recolor:
        out_path = path.with_name(f"{path.stem}{args.suffix}{path.suffix}")
        apply_mapping(path, mapping, out_path)
        print(f"  {path.name} -> {out_path.name}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
