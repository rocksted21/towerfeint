#!/usr/bin/env python3
"""Tira o "cheiro de PixelLab" de um sprite: contorno preto puro e degrade.

Duas passadas deterministicas, sem IA e sem gastar geracao:
  1. recolor_contorno - todo pixel de borda quase-preto vira um tom escuro da
     cor vizinha do miolo (contorno seletivo colorido, como o CraftPix faz).
  2. achatar_paleta   - quantiza pra N cores, matando o degrade.

Medido contra o CraftPix (tilesets/torres_recorte/Torre_Infernal_Alcance_Nivel1):
23 cores, 31% da borda quase-preta. O PixelLab cru vinha com 53 cores e 91%.

Nota: docs/notas/arte__despixellab.md
"""
import sys
from pathlib import Path
from PIL import Image

LIMIAR_ESCURO = 40      # abaixo disso o pixel de borda conta como "preto do PixelLab"
LIMIAR_MIOLO = 60       # acima disso o vizinho serve de amostra de cor
RAIO_AMOSTRA = 2        # raio inicial da busca pela cor do miolo
RAIO_MAXIMO = 6         # até onde a busca cresce em arte escura, ver _amostra_miolo
FATOR_SOMBRA = (0.32, 0.30, 0.34)  # quanto escurecer a cor amostrada
CORES_ALVO = 23         # mesma contagem do CraftPix


def _lum(r, g, b):
    return 0.299 * r + 0.587 * g + 0.114 * b


def _e_borda(px, x, y, w, h):
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        nx, ny = x + dx, y + dy
        if not (0 <= nx < w and 0 <= ny < h) or px[nx, ny][3] <= 128:
            return True
    return False


def _amostra_miolo(src, x, y, w, h):
    """Cor media do miolo perto de (x, y), ou None se so houver preto em volta.

    A busca CRESCE: arte escura (a base infernal nivel 2 tem so 42% dos pixels
    acima do limiar, contra 55% da mao) nao tem vizinho claro no raio 2 e ficava
    com a borda preta intacta. Se nem no raio maximo aparecer miolo claro, cai
    pro pixel opaco mais claro que houver, contanto que nao seja preto tambem.
    """
    for raio in range(RAIO_AMOSTRA, RAIO_MAXIMO + 1):
        viz = []
        melhor = None
        for dx in range(-raio, raio + 1):
            for dy in range(-raio, raio + 1):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h):
                    continue
                rr, gg, bb, aa = src[nx, ny]
                if aa <= 128:
                    continue
                l = _lum(rr, gg, bb)
                if l > LIMIAR_MIOLO:
                    viz.append((rr, gg, bb))
                elif l > LIMIAR_ESCURO and (melhor is None or l > _lum(*melhor)):
                    melhor = (rr, gg, bb)
        if viz:
            n = len(viz)
            return (sum(v[0] for v in viz) // n,
                    sum(v[1] for v in viz) // n,
                    sum(v[2] for v in viz) // n)
        if raio == RAIO_MAXIMO and melhor is not None:
            return melhor
    return None


def recolor_contorno(im):
    """Troca a borda preta por um tom escuro da propria peca."""
    w, h = im.size
    src = im.load()
    out = im.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = src[x, y]
            if a <= 128 or _lum(r, g, b) > LIMIAR_ESCURO:
                continue
            if not _e_borda(src, x, y, w, h):
                continue
            amostra = _amostra_miolo(src, x, y, w, h)
            if amostra is None:
                continue
            fr, fg, fb = FATOR_SOMBRA
            dst[x, y] = (int(amostra[0] * fr), int(amostra[1] * fg), int(amostra[2] * fb), a)
    return out


def achatar_paleta(im, cores=CORES_ALVO):
    """Quantiza pra `cores` sem dither, preservando o alpha binario."""
    w, h = im.size
    chapado = Image.new("RGB", (w, h), (0, 0, 0))
    chapado.paste(im.convert("RGB"), (0, 0), im)
    q = chapado.quantize(colors=cores, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
    final = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    src, qp, fp = im.load(), q.load(), final.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 128:
                fp[x, y] = (*qp[x, y], 255)
    return final


def tratar(caminho_entrada, caminho_saida, cores=CORES_ALVO):
    im = Image.open(caminho_entrada).convert("RGBA")
    out = achatar_paleta(recolor_contorno(im), cores)
    Path(caminho_saida).parent.mkdir(parents=True, exist_ok=True)
    out.save(caminho_saida)
    return out


def medir(caminho):
    """Devolve (n_cores, % da borda quase-preta) - pra comparar com o CraftPix."""
    im = Image.open(caminho).convert("RGBA")
    w, h = im.size
    px = im.load()
    cores, borda = set(), []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a <= 128:
                continue
            cores.add((r, g, b))
            if _e_borda(px, x, y, w, h):
                borda.append((r, g, b))
    if not borda:
        return len(cores), 0.0
    pretos = sum(1 for c in borda if _lum(*c) < 30)
    return len(cores), pretos / len(borda) * 100


def tratar_pasta(entrada, saida, cores=CORES_ALVO):
    """Trata todo PNG de `entrada` (recursivo) espelhando a arvore em `saida`."""
    entrada, saida = Path(entrada), Path(saida)
    feitos = []
    for png in sorted(entrada.rglob("*.png")):
        destino = saida / png.relative_to(entrada)
        tratar(png, destino, cores)
        feitos.append((png, destino))
    return feitos


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("uso: despixellab.py <entrada.png|pasta> <saida.png|pasta> [cores]")
        raise SystemExit(2)
    origem, destino = Path(sys.argv[1]), Path(sys.argv[2])
    n_cores = int(sys.argv[3]) if len(sys.argv) > 3 else CORES_ALVO
    if origem.is_dir():
        for antes, depois in tratar_pasta(origem, destino, n_cores):
            print(f"{antes.name}: {medir(antes)} -> {medir(depois)}")
    else:
        tratar(origem, destino, n_cores)
        print(f"{origem.name}: {medir(origem)} -> {medir(destino)}")
