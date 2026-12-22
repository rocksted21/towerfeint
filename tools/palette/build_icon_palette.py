#!/usr/bin/env python3
"""build_icon_palette.py -- a paleta de cada ÍCONE DE AÇÃO do dock direito.

Contexto (2026-09-05): os quatro ícones de FEINT/CAPTURAR/PROFANAR/INTERROMPER
vão ser refeitos no PixelLab, e o pedido do usuário foi "pra ficar padrão,
usando a paleta". Só que "a paleta" não podia ser uma só: um conjunto de
ícones bom se lê em DUAS camadas ao mesmo tempo --

  * os NEUTROS (osso, aço, pedra, madeira, sombra) são os MESMOS nos quatro.
    É isso que faz os quatro lerem como um conjunto, e não como quatro
    desenhos avulsos de packs diferentes -- que é exatamente o defeito dos
    ícones de pack que estão lá hoje;
  * o ACENTO é um por verbo, e é o mesmo tom do anel do botão (ciano/dourado/
    roxo/vermelho, ver tuning/action_button_tuning.tres). É o que separa um
    do outro de relance.

Então este script gera UMA paleta por verbo: neutros comuns + a rampa do
acento daquele verbo. Fonte dos neutros: as 4 paletas de herói já geradas em
res://paletas/ (ver tools/palette/expand_palette.py e
[[project_palette_pipeline]]) -- os heróis JÁ são a cor da casa, então tirar
os neutros deles é o jeito mais barato de o ícone não parecer de outro jogo.

Saída, ao lado das outras: `paletas/icone_<verbo>.gpl` + um preview PNG.
Os dois servem: o .gpl pra "Color reduction palette" do PixelLab, e o PNG pra
quando for mais fácil dar uma imagem de referência do que importar arquivo.

Uso (de dentro de new-game-project/):
    python3 tools/palette/build_icon_palette.py
    python3 tools/palette/build_icon_palette.py --neutros 18 --degraus 9
"""
from __future__ import annotations

import argparse
import colorsys
from pathlib import Path

import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from expand_palette import _to_hls, _to_rgb, write_gpl, write_preview  # noqa: E402

RGB = tuple[int, int, int]

## Os quatro acentos, IDÊNTICOS aos de tuning/action_button_tuning.tres. Se um
## dia a cor do anel mudar lá, ela muda aqui junto -- o ponto do conjunto é o
## ícone e o anel serem o mesmo tom, não dois parecidos.
ACCENTS: dict[str, RGB] = {
    "feint": (89, 224, 255),
    "capturar": (255, 204, 89),
    "profanar": (191, 110, 255),
    "interromper": (255, 89, 89),
}

## Uma cor conta como NEUTRA abaixo desta saturação. Mesmo limiar que o
## recolor_with_ramp.py usa pra decidir "isso aqui não tem matiz que valha" --
## ver a armadilha do branco-fantasma em [[project_palette_pipeline]].
NEUTRAL_SATURATION = 0.22


def read_gpl(path: Path) -> list[RGB]:
    out: list[RGB] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#") or line[0].isalpha():
            continue
        parts = line.split()
        if len(parts) < 3:
            continue
        try:
            out.append((int(parts[0]), int(parts[1]), int(parts[2])))
        except ValueError:
            continue
    return out


def neutral_ramp(sources: list[Path], want_n: int) -> list[RGB]:
    """Os neutros das paletas de herói, de escuro pra claro, sem repetido.

    Junta tudo, joga fora o que tem cor de verdade, e amostra por LUMINOSIDADE
    em passos iguais. Amostrar por luminosidade (e não pegar os N primeiros) é
    o que garante que a rampa cubra de sombra a brilho -- pegar por ordem de
    arquivo devolvia oito tons de cinza-médio e nenhum preto.
    """
    pool: list[tuple[float, RGB]] = []
    seen: set[RGB] = set()
    for src in sources:
        for rgb in read_gpl(src):
            if rgb in seen:
                continue
            _, light, sat = _to_hls(rgb)
            if sat > NEUTRAL_SATURATION:
                continue
            seen.add(rgb)
            pool.append((light, rgb))
    if not pool:
        return []
    pool.sort(key=lambda pair: pair[0])
    if len(pool) <= want_n:
        return [rgb for _, rgb in pool]
    step = (len(pool) - 1) / (want_n - 1)
    return [pool[round(i * step)][1] for i in range(want_n)]


def accent_ramp(base: RGB, want_n: int) -> list[RGB]:
    """Uma rampa do acento, de sombra funda até quase-branco.

    Interpola em HLS mantendo o MATIZ fixo: o desenho pode sombrear e brilhar
    à vontade sem o tom escorregar pra outra cor -- que é o que faria o ícone
    deixar de bater com o anel do botão.
    """
    hue, _, _ = _to_hls(base)
    out: list[RGB] = []
    for i in range(want_n):
        t = i / (want_n - 1)
        # Luz de 0.16 a 0.92; saturação alta no meio e caindo nas pontas (uma
        # sombra e um brilho totalmente saturados leem como néon, não como
        # volume).
        light = 0.16 + t * 0.76
        sat = 0.95 - abs(t - 0.45) * 0.7
        out.append(_to_rgb(hue, light, max(0.15, min(1.0, sat))))
    return out


def main(argv: list[str] | None = None) -> int:
    here = Path(__file__).resolve().parent.parent.parent
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--paletas", type=Path, default=here / "paletas", help="pasta com as .gpl dos heróis (fonte dos neutros)")
    ap.add_argument("--neutros", type=int, default=16, help="quantos degraus de neutro (comuns aos 4 ícones)")
    ap.add_argument("--degraus", type=int, default=8, help="quantos degraus do acento de cada verbo")
    ap.add_argument("--out-dir", type=Path, default=None)
    args = ap.parse_args(argv)

    out_dir = args.out_dir or args.paletas
    sources = sorted(p for p in args.paletas.glob("*.gpl") if not p.name.startswith("icone_"))
    if not sources:
        print(f"nenhuma .gpl de herói em {args.paletas}", file=sys.stderr)
        return 1

    neutros = neutral_ramp(sources, args.neutros)
    print(f"neutros: {len(neutros)} de {len(sources)} paletas ({', '.join(p.stem for p in sources)})")

    for verbo, base in ACCENTS.items():
        ramp = accent_ramp(base, args.degraus)
        # write_gpl/write_preview esperam famílias de (cor, era_original) -- o
        # segundo campo só pinta um X na prévia pra marcar cor que já existia.
        clusters = [
            [(rgb, True) for rgb in neutros],
            [(rgb, rgb == base) for rgb in ramp],
        ]
        name = f"icone_{verbo}"
        write_gpl(out_dir / f"{name}.gpl", name, clusters)
        write_preview(out_dir / f"{name}_preview.png", clusters)
        print(f"  {name}.gpl -- {len(neutros)} neutros + {len(ramp)} do acento {base}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
