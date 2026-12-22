"""Andar do LÍDER desenhado por nós, com o movimento do CraftPix (Leader_Walk / Mon1k_Walk).
Medido no CraftPix: tronco+cabeça sobem 0,2,1,0,2,1 px e a barra fica no chão (a túnica ESTICA);
corpo balança 1 px de lado no 2º passo; um pé aparece por vez; a barra abre no meio do passo."""
from PIL import Image

T = (0, 0, 0, 0)


class Quadro:
    """Camadas de um quadro-base 40x40: sombra (alpha<255) e corpo (opaco)."""

    def __init__(self, base: Image.Image):
        self.base = base.convert("RGBA")
        self.w, self.h = self.base.size
        self.px = self.base.load()

    def sombra(self) -> Image.Image:
        s = Image.new("RGBA", self.base.size, T); p = s.load()
        for y in range(self.h):
            for x in range(self.w):
                c = self.px[x, y]
                if 0 < c[3] < 255: p[x, y] = c
        return s

    def faixa(self, y0: int, y1: int, fora=()) -> Image.Image:
        """Linhas y0..y1 (inclusive) do corpo opaco, sem os pixels em `fora`."""
        s = Image.new("RGBA", self.base.size, T); p = s.load(); fora = set(fora)
        for y in range(y0, y1 + 1):
            for x in range(self.w):
                c = self.px[x, y]
                if c[3] == 255 and (x, y) not in fora: p[x, y] = c
        return s

    def linha(self, y: int, fora=()) -> dict:
        fora = set(fora)
        return {x: self.px[x, y] for x in range(self.w) if self.px[x, y][3] == 255 and (x, y) not in fora}


def colar(dst: Image.Image, src: Image.Image, dx: int, dy: int):
    dst.alpha_composite(src, (dx, dy)) if dx >= 0 and dy >= 0 else _colar_neg(dst, src, dx, dy)


def _colar_neg(dst, src, dx, dy):
    w, h = src.size
    box = (max(0, -dx), max(0, -dy), w, h)
    dst.alpha_composite(src.crop(box), (max(0, dx), max(0, dy)))


def pintar(img: Image.Image, pixels: dict, dx=0, dy=0):
    p = img.load()
    for (x, y), c in pixels.items():
        X, Y = x + dx, y + dy
        if 0 <= X < img.width and 0 <= Y < img.height:
            p[X, Y] = c


def alargar_barra(img: Image.Image, linhas, lados=(-1, 1)):
    """Abre a barra 1 px pros lados nas linhas dadas: o contorno anda pra fora e o pano ocupa o lugar."""
    p = img.load()
    for y in linhas:
        xs = [x for x in range(img.width) if p[x, y][3] == 255]
        if not xs: continue
        xl, xr = min(xs), max(xs)
        if -1 in lados:
            p[xl - 1, y] = p[xl, y]; p[xl, y] = p[xl + 1, y]
        if 1 in lados:
            p[xr + 1, y] = p[xr, y]; p[xr, y] = p[xr - 1, y]


def deslocar_linhas(img: Image.Image, linhas, dx: int):
    """Empurra linhas inteiras dx px pro lado (a barra que balança)."""
    src = img.copy().load(); p = img.load()
    for y in linhas:
        for x in range(img.width): p[x, y] = T
        for x in range(img.width):
            c = src[x, y]
            if c[3] == 255 and 0 <= x + dx < img.width: p[x + dx, y] = c
