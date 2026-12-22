"""Tira o contorno preto do PixelLab, encaixa na paleta-mestra e monta a folha.

Uso (de new-game-project/): python3 arte_ideias/natureza_heroi/snap_paleta.py
Linhas da folha: 1 cru | 2 contorno suave (tools/amacia_contorno.py) | 3 sem contorno.
Saídas: suave/<nome>.png, sem_contorno/<nome>.png, folha_comparacao.png.
"""
import pathlib
import sys

from PIL import Image

AQUI = pathlib.Path(__file__).parent
RAIZ = AQUI.parents[1]
sys.path.insert(0, str(RAIZ / "tools"))
from amacia_contorno import amacia  # noqa: E402

GPL = RAIZ / "paletas" / "arcane_feint_master.gpl"
LIMIAR_PRETO = 60


def ler_paleta():
    cores = []
    for linha in GPL.read_text().splitlines():
        p = linha.split()
        if len(p) >= 3 and all(x.isdigit() for x in p[:3]):
            cores.append(tuple(int(x) for x in p[:3]))
    return cores


def _lab(c):
    def lin(v):
        v /= 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(v) for v in c)
    x = (r * 0.4124 + g * 0.3576 + b * 0.1805) / 0.95047
    y = r * 0.2126 + g * 0.7152 + b * 0.0722
    z = (r * 0.0193 + g * 0.1192 + b * 0.9505) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116
    fx, fy, fz = f(x), f(y), f(z)
    return (116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz))


def encaixar(img, pal):
    pal_lab = [(_lab(c), c) for c in pal]
    img = img.convert("RGBA")
    px = img.load()
    cache = {}
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            k = (r, g, b)
            if k not in cache:
                l = _lab(k)
                cache[k] = min(pal_lab, key=lambda e: sum((e[0][i] - l[i]) ** 2 for i in range(3)))[1]
            px[x, y] = (*cache[k], 255)
    return img


def tira_contorno_externo(img):
    """Pixel quase-preto encostado no transparente some; o preto de dentro fica pro amacia."""
    img = img.convert("RGBA")
    src = img.copy().load()
    px = img.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            p = src[x, y]
            if p[3] == 0 or sum(p[:3]) >= LIMIAR_PRETO:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if not (0 <= nx < w and 0 <= ny < h) or src[nx, ny][3] == 0:
                    px[x, y] = (0, 0, 0, 0)
                    break
    return img


def main():
    pal = ler_paleta()
    for pasta in ("suave", "sem_contorno"):
        (AQUI / pasta).mkdir(exist_ok=True)
    linhas = [[], [], []]
    for f in sorted((AQUI / "cru").glob("*.png")):
        cru = Image.open(f).convert("RGBA")
        suave = encaixar(amacia(cru, limiar=LIMIAR_PRETO), pal)
        sem = encaixar(amacia(tira_contorno_externo(cru), limiar=LIMIAR_PRETO), pal)
        suave.save(AQUI / "suave" / f.name)
        sem.save(AQUI / "sem_contorno" / f.name)
        for i, im in enumerate((cru, suave, sem)):
            linhas[i].append(im)
    if not linhas[0]:
        return
    z, m = 4, 12
    w, h = linhas[0][0].size
    folha = Image.new("RGBA", (len(linhas[0]) * (w * z + m) + m, 3 * (h * z + m) + m), (58, 74, 60, 255))
    for j, linha in enumerate(linhas):
        for i, im in enumerate(linha):
            folha.alpha_composite(im.resize((w * z, h * z), Image.NEAREST), (m + i * (w * z + m), m + j * (h * z + m)))
    folha.save(AQUI / "folha_comparacao.png")
    print("ok", len(linhas[0]), "->", AQUI / "folha_comparacao.png")


if __name__ == "__main__":
    main()
