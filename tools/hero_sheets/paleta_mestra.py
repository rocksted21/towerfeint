"""Limpeza de quadro do PixelLab: tira o contorno preto e encaixa na paleta-mestra.

Pedido dele (2026-09-30, herói Natureza): "faça tudo sem bordas" e "use a paleta
mestra". O v3 ignora `outline="lineless"` e devolve contorno preto puro, então a
borda sai aqui: preto encostado no transparente some, preto de dentro vira sombra
do vizinho (tools/amacia_contorno.py). Depois cada cor vai pra mais perto das 55
de paletas/arcane_feint_master.gpl (distância em Lab, a RGB trocava verde por marrom).
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

_TOOLS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(_TOOLS))
from amacia_contorno import amacia  # noqa: E402

GPL = _TOOLS.parent / "paletas" / "arcane_feint_master.gpl"
LIMIAR_PRETO = 60

_pal_lab: list | None = None
_cache: dict = {}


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


def paleta() -> list:
    global _pal_lab
    if _pal_lab is None:
        cores = []
        for linha in GPL.read_text().splitlines():
            p = linha.split()
            if len(p) >= 3 and all(x.isdigit() for x in p[:3]):
                cores.append(tuple(int(x) for x in p[:3]))
        _pal_lab = [(_lab(c), c) for c in cores]
    return _pal_lab


def encaixar(img: Image.Image) -> Image.Image:
    pal = paleta()
    img = img.convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
                continue
            k = (r, g, b)
            if k not in _cache:
                l = _lab(k)
                _cache[k] = min(pal, key=lambda e: sum((e[0][i] - l[i]) ** 2 for i in range(3)))[1]
            px[x, y] = (*_cache[k], 255)
    return img


def tira_contorno_externo(img: Image.Image) -> Image.Image:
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


def limpa(img: Image.Image) -> Image.Image:
    """Sem contorno + paleta-mestra (linha 3 da folha arte_ideias/natureza_heroi)."""
    return encaixar(amacia(tira_contorno_externo(img), limiar=LIMIAR_PRETO))
