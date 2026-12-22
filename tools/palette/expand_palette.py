#!/usr/bin/env python3
"""CLI: extrai a paleta de UM PNG (as cores de verdade dos pixels, não "no
olho" de print) e devolve uma versão EXPANDIDA -- mais degraus de luz por
família de matiz, mantendo o mesmo tom -- pronta pra `Load Palette` no
Aseprite (.gpl) + um PNG de conferência (uma fileira por família, escuro ->
claro, com um marcador nas cores que já existiam no original).

Nasceu do pedido do usuário: a paleta que ele tirou de um sprite do craftpix
(pra colorir Zarak/Velara) tinha só ~30 cores, "xoxa" perto da paleta rica
que o PixelLab gera sozinho. Fica cansativo demais fazer isso na mão dentro
do editor de paleta do Aseprite -- este script faz o trabalho pesado (achar
as famílias de cor, interpolar os degraus que faltam) e devolve um arquivo
pra só carregar.

Uso:
    python3 tools/palette/expand_palette.py <imagem.png> --out nome_da_paleta [--steps 1] [--hue-gap 18]

    --steps N     quantas cores NOVAS inserir entre cada par de cores
                  vizinhas (por luminosidade) dentro da mesma família.
                  1 = quase dobra a família, 2 = quase triplica.
    --hue-gap N   graus de diferença de matiz que separam uma família da
                  outra (default 18). Baixar isso quebra famílias mais finas;
                  subir junta famílias vizinhas.
    --out NOME    escreve tools/palette/out/<NOME>.gpl e <NOME>_preview.png

O agrupamento por família é automático: ordena todas as cores por matiz e
corta em família nova sempre que o salto de matiz entre uma cor e a próxima
for maior que --hue-gap. Dentro de uma família, ordena por luminosidade e
interpola (H mais curto caminho, S e L linear) entre vizinhas -- o tom
(matiz/saturação) muda pouco entre uma cor e a próxima da mesma família, só
a luz varia, que é exatamente "mesmo tom, mais variação" que foi pedido.
"""
from __future__ import annotations

import argparse
import colorsys
import sys
from collections import Counter
from pathlib import Path

from PIL import Image, ImageDraw


def _extract_colors(paths: list[Path]) -> list[tuple[int, int, int]]:
    """Junta as cores de VÁRIAS imagens (ex.: idle+walk+attack do mesmo
    herói) num só conjunto -- pega cor de efeito (fogo, brilho) que só
    aparece numa das folhas e não nas outras."""
    counts: Counter[tuple[int, int, int]] = Counter()
    for path in paths:
        im = Image.open(path).convert("RGBA")
        counts.update(p[:3] for p in im.getdata() if p[3] > 10)
    return list(counts.keys())


def _hue_deg(rgb: tuple[int, int, int]) -> float:
    r, g, b = (c / 255.0 for c in rgb)
    h, _l, _s = colorsys.rgb_to_hls(r, g, b)
    return h * 360.0


def _to_hls(rgb: tuple[int, int, int]) -> tuple[float, float, float]:
    r, g, b = (c / 255.0 for c in rgb)
    h, l, s = colorsys.rgb_to_hls(r, g, b)
    return h * 360.0, l, s


def _to_rgb(h: float, l: float, s: float) -> tuple[int, int, int]:
    r, g, b = colorsys.hls_to_rgb((h % 360.0) / 360.0, max(0.0, min(1.0, l)), max(0.0, min(1.0, s)))
    return (round(r * 255), round(g * 255), round(b * 255))


def _lerp_hue(a: float, b: float, t: float) -> float:
    """Interpola matiz pelo caminho mais curto no círculo (evita, ex., ir de
    350° a 10° passando por 180°)."""
    diff = (b - a + 180.0) % 360.0 - 180.0
    return a + diff * t


def cluster_by_hue(
    colors: list[tuple[int, int, int]], hue_gap: float, max_span: float = 50.0
) -> list[list[tuple[int, int, int]]]:
    """Agrupa por matiz vizinho, MAS também corta uma família nova se ela já
    tiver crescido além de `max_span` graus do começo ao fim -- sem isto,
    matizes bem diferentes (verde, laranja, vermelho...) podem se encadear
    numa família só só porque cada salto individual era pequeno (a soma dos
    saltos pequenos ainda dá uma família que não faz sentido junta: viraria
    uma "família" que é metade orc-verde, metade sangue-vermelho)."""
    ordered = sorted(colors, key=_hue_deg)
    clusters: list[list[tuple[int, int, int]]] = []
    current: list[tuple[int, int, int]] = []
    prev_hue: float | None = None
    start_hue: float | None = None
    for c in ordered:
        h = _hue_deg(c)
        span_if_added = (h - start_hue) if start_hue is not None else 0.0
        if prev_hue is not None and ((h - prev_hue) > hue_gap or span_if_added > max_span):
            clusters.append(current)
            current = []
            start_hue = None
        if start_hue is None:
            start_hue = h
        current.append(c)
        prev_hue = h
    if current:
        clusters.append(current)
    # o corte é num círculo -- a última família pode na verdade continuar na
    # primeira (ex.: vermelhos perto de 359° e perto de 1°). Funde as pontas
    # se o salto ENTRE elas (dando a volta) também for pequeno.
    if len(clusters) > 1:
        first_hue = _hue_deg(clusters[0][0])
        last_hue = _hue_deg(clusters[-1][-1])
        wrap_gap = (360.0 - last_hue) + first_hue
        first_span = _hue_deg(clusters[0][-1]) - first_hue
        last_span = last_hue - _hue_deg(clusters[-1][0])
        merged_span = wrap_gap + first_span + last_span
        if wrap_gap <= hue_gap and merged_span <= max_span:
            clusters[0] = clusters[-1] + clusters[0]
            clusters.pop()
    return clusters


def expand_cluster(cluster: list[tuple[int, int, int]], steps: int) -> list[tuple[tuple[int, int, int], bool]]:
    """Devolve [(cor, era_original)], ordenado por luminosidade, com `steps`
    cores novas interpoladas entre cada par de vizinhas originais."""
    hls_sorted = sorted((_to_hls(c) for c in cluster), key=lambda hls: hls[1])
    out: list[tuple[tuple[int, int, int], bool]] = []
    for i, hls in enumerate(hls_sorted):
        out.append((_to_rgb(*hls), True))
        if i + 1 < len(hls_sorted):
            nxt = hls_sorted[i + 1]
            for step in range(1, steps + 1):
                t = step / (steps + 1)
                h = _lerp_hue(hls[0], nxt[0], t)
                l = hls[1] + (nxt[1] - hls[1]) * t
                s = hls[2] + (nxt[2] - hls[2]) * t
                out.append((_to_rgb(h, l, s), False))
    return out


def resize_cluster(cluster: list[tuple[int, int, int]], want_n: int) -> list[tuple[tuple[int, int, int], bool]]:
    """Ajusta uma família pro TOTAL exato `want_n` de cores, pra 1 ou várias
    imagens não jogarem o total muito acima do pedido:
    - família com cor de MENOS (ex.: só 12 tons de fogo) -> INTERPOLA os
      degraus que faltam entre as vizinhas, igual expand_cluster();
    - família com cor de MAIS (ex.: 127 tons de vinho, um craftpix nível 3
      sozinho já tem cor pra dar e vender) -> ESCOLHE `want_n` delas
      espalhadas por igual do escuro ao claro, sem inventar cor nova (as que
      sobram continuam existindo no sprite original, só não entram nesta
      paleta -- eram parecidas demais com as vizinhas escolhidas mesmo)."""
    want_n = max(1, want_n)
    hls_sorted = sorted((_to_hls(c) for c in cluster), key=lambda hls: hls[1])
    if len(hls_sorted) <= want_n:
        needed_gaps = len(hls_sorted) - 1
        extra = want_n - len(hls_sorted)
        out: list[tuple[tuple[int, int, int], bool]] = []
        for i, hls in enumerate(hls_sorted):
            out.append((_to_rgb(*hls), True))
            if i + 1 < len(hls_sorted):
                nxt = hls_sorted[i + 1]
                # espalha o "extra" pelos vãos (os primeiros vãos ganham 1 a
                # mais quando não divide exato).
                this_gap_steps = extra // needed_gaps + (1 if i < extra % needed_gaps else 0)
                for step in range(1, this_gap_steps + 1):
                    t = step / (this_gap_steps + 1)
                    h = _lerp_hue(hls[0], nxt[0], t)
                    l = hls[1] + (nxt[1] - hls[1]) * t
                    s = hls[2] + (nxt[2] - hls[2]) * t
                    out.append((_to_rgb(h, l, s), False))
        return out
    # cor de mais: amostra want_n índices espalhados por igual (sempre
    # incluindo o mais escuro e o mais claro).
    if want_n == 1:
        picks = [0]
    else:
        picks = [round(i * (len(hls_sorted) - 1) / (want_n - 1)) for i in range(want_n)]
    return [(_to_rgb(*hls_sorted[i]), True) for i in sorted(set(picks))]


def write_gpl(path: Path, name: str, clusters: list[list[tuple[tuple[int, int, int], bool]]]) -> None:
    lines = ["GIMP Palette", f"Name: {name}", "Columns: 0", "#"]
    for fi, cluster in enumerate(clusters):
        lines.append(f"# familia {fi + 1}")
        for rgb, _orig in cluster:
            r, g, b = rgb
            lines.append(f"{r:3d} {g:3d} {b:3d}\tfamilia{fi + 1}")
    path.write_text("\n".join(lines) + "\n")


def write_preview(path: Path, clusters: list[list[tuple[tuple[int, int, int], bool]]]) -> None:
    swatch = 28
    cols = max(len(c) for c in clusters)
    rows = len(clusters)
    im = Image.new("RGB", (cols * swatch, rows * swatch), (30, 30, 30))
    draw = ImageDraw.Draw(im)
    for row, cluster in enumerate(clusters):
        for col, (rgb, is_original) in enumerate(cluster):
            x0, y0 = col * swatch, row * swatch
            draw.rectangle([x0, y0, x0 + swatch - 1, y0 + swatch - 1], fill=rgb)
            if is_original:
                # marca as que já existiam no arquivo original com um X fino.
                draw.line([x0 + 3, y0 + 3, x0 + swatch - 4, y0 + swatch - 4], fill=(255, 0, 255), width=1)
                draw.line([x0 + swatch - 4, y0 + 3, x0 + 3, y0 + swatch - 4], fill=(255, 0, 255), width=1)
    im.save(path)


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("images", type=Path, nargs="+", help="uma ou mais imagens (ex.: idle+walk+attack do mesmo herói) -- as cores de todas são somadas antes de agrupar")
    ap.add_argument("--out", required=True, help="nome da paleta (vira <nome>.gpl e <nome>_preview.png)")
    ap.add_argument("--steps", type=int, default=None, help="cores novas entre cada par de vizinhas (ignora --target se passado)")
    ap.add_argument("--target", type=int, default=None, help="mira esse total de cores no final -- escolhe --steps sozinho, testando 1,2,3... até passar do alvo")
    ap.add_argument("--hue-gap", type=float, default=18.0)
    ap.add_argument("--max-span", type=float, default=50.0, help="uma família nunca cobre mais que isso em graus de matiz, do começo ao fim (evita virar um arco-íris)")
    # res://paletas/ (2026-09-04, pedido do usuário) -- fica DENTRO do
    # projeto Godot, não em tools/, pra o Aseprite (ou qualquer editor) achar
    # fácil junto do resto da arte.
    ap.add_argument("--out-dir", type=Path, default=Path(__file__).resolve().parent.parent.parent / "paletas")
    args = ap.parse_args(argv)

    for img in args.images:
        if not img.is_file():
            print(f"imagem não encontrada: {img}", file=sys.stderr)
            return 1

    colors = _extract_colors(args.images)
    clusters_raw = cluster_by_hue(colors, args.hue_gap, args.max_span)

    if args.target is not None and args.steps is None:
        # reparte o total pedido entre as famílias, proporcional ao tamanho
        # de cada uma (família grande ganha fatia maior do total) -- ver
        # resize_cluster: cada família ENCOLHE (amostra) ou CRESCE
        # (interpola) sozinha pra bater a cota dela.
        total_raw = sum(len(c) for c in clusters_raw)
        quotas = [max(1, round(len(c) / total_raw * args.target)) for c in clusters_raw]
        clusters = [resize_cluster(c, q) for c, q in zip(clusters_raw, quotas)]
    else:
        steps = args.steps if args.steps is not None else 1
        clusters = [expand_cluster(c, steps) for c in clusters_raw]

    args.out_dir.mkdir(parents=True, exist_ok=True)
    gpl_path = args.out_dir / f"{args.out}.gpl"
    preview_path = args.out_dir / f"{args.out}_preview.png"
    write_gpl(gpl_path, args.out, clusters)
    write_preview(preview_path, clusters)

    total_before = len(colors)
    total_after = sum(len(c) for c in clusters)
    print(f"{total_before} cores originais -> {len(clusters)} famílias -> {total_after} cores no total")
    for i, cluster in enumerate(clusters):
        originals = sum(1 for _rgb, is_original in cluster if is_original)
        print(f"  família {i + 1}: {originals} original(is) -> {len(cluster)} no total")
    print(f"\nsalvo: {gpl_path}")
    print(f"prévia: {preview_path}  (fileira = família, ordenada escuro->claro; X rosa = cor original)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
