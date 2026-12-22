"""Peças que toda arte de divulgação da BAIT GAMES usa.

Mora aqui pra capa do YouTube, foto de perfil e o que vier depois não terem
três cópias do mesmo halo. Regras da marca: docs/GAMEDESIGN_marca.md
"""
import os
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.join(os.path.dirname(__file__), "..", "..")

ISCA  = (0x2E, 0xE6, 0xC4)
POLPA = (0xFF, 0x3D, 0x7F)
OSSO  = (0xDF, 0xF2, 0xFF)
NOITE = (0x0B, 0x07, 0x16)

## Cada PNG de marca/ já nasce ampliado; estes são os fatores pra voltar ao
## bitmap antes de subir de novo na escala pedida (sempre INTEIRA).
_BASE = {"lockup_h.png": 16, "icone_alpha_512.png": 32}

def peca(nome, escala, cor=None):
    """Uma peça da marca em escala inteira, opcionalmente repintada."""
    im = Image.open(os.path.join(RAIZ, "marca", nome)).convert("RGBA")
    f = _BASE[nome]
    base = im.resize((im.width // f, im.height // f), Image.NEAREST)
    if cor:
        px = base.load()
        for y in range(base.height):
            for x in range(base.width):
                if px[x, y][3]:
                    px[x, y] = cor + (255,)
    return base.resize((base.width * escala, base.height * escala), Image.NEAREST)

def lockup(escala, cor=None):
    return peca("lockup_h.png", escala, cor)

def icone(escala, cor=None):
    return peca("icone_alpha_512.png", escala, cor)

def halo(tam, cor, centro, raios, forca=110, desfoque=90):
    """Luz macia: elipses concêntricas somando alpha, depois borradas."""
    W, H = tam
    cam = Image.new("RGBA", tam, (0, 0, 0, 0))
    d = ImageDraw.Draw(cam)
    cx, cy = centro
    rx, ry = raios
    passos = 34
    for i in range(passos, 0, -1):
        t = i / passos
        a = int(forca * (1 - t) ** 1.6)
        d.ellipse((cx - rx*t, cy - ry*t, cx + rx*t, cy + ry*t), fill=cor + (a,))
    return cam.filter(ImageFilter.GaussianBlur(desfoque))

def vinheta(tam, forca=150, folga=(0.12, 0.30)):
    W, H = tam
    fx, fy = folga
    mask = Image.new("L", tam, 0)
    ImageDraw.Draw(mask).ellipse((-W*fx, -H*fy, W*(1+fx), H*(1+fy)), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(int(min(W, H) * 0.16)))
    escuro = Image.new("RGBA", tam, (0, 0, 0, forca))
    escuro.putalpha(Image.eval(mask, lambda v: forca - int(v * forca / 255)))
    return escuro

def sombra(largura, altura=34, forca=120, desfoque=16):
    s = Image.new("RGBA", (largura + 80, altura + 60), (0, 0, 0, 0))
    ImageDraw.Draw(s).ellipse((40, 30, largura + 40, altura + 30), fill=(0, 0, 0, forca))
    return s.filter(ImageFilter.GaussianBlur(desfoque))

def recorte(rel, colunas):
    """Sprite do jogo sem o ar em volta, ainda no tamanho original."""
    im = Image.open(os.path.join(RAIZ, rel))
    if getattr(im, "is_animated", False):
        im.seek(0)
    im = im.convert("RGBA")
    if colunas > 1:
        im = im.crop((0, 0, im.width // colunas, im.height // 3))
    return im.crop(im.getbbox())

def escala_cabivel(recortes, vao, larg_max, alt_max):
    """Maior escala INTEIRA em que a fileira ainda cabe."""
    soma = sum(r.width for r in recortes) + vao * (len(recortes) - 1)
    alto = max(r.height for r in recortes)
    return max(1, min(int(larg_max // soma), int(alt_max // alto)))
