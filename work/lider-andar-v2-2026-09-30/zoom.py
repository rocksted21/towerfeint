"""Ferramenta de olhar: tira de quadros ampliada com grade de pixel e linhas de referência."""
from PIL import Image, ImageDraw
BG = (58, 62, 72, 255)

def tira(frames, S=10, grade=True, linhas=(), rotulo=None):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * S * len(frames) + (len(frames) - 1) * 6, h * S), BG)
    d = ImageDraw.Draw(out)
    for i, f in enumerate(frames):
        x0 = i * (w * S + 6)
        big = f.resize((w * S, h * S), Image.NEAREST)
        out.alpha_composite(big, (x0, 0))
        if grade:
            for gx in range(w + 1):
                d.line([(x0 + gx * S, 0), (x0 + gx * S, h * S)], fill=(255, 255, 255, 18))
            for gy in range(h + 1):
                d.line([(x0, gy * S), (x0 + w * S, gy * S)], fill=(255, 255, 255, 18))
        for y, cor in linhas:
            d.line([(x0, y * S), (x0 + w * S, y * S)], fill=cor, width=1)
    return out

def pilha(tiras, gap=10):
    W = max(t.width for t in tiras); H = sum(t.height for t in tiras) + gap * (len(tiras) - 1)
    out = Image.new("RGBA", (W, H), (30, 32, 38, 255)); y = 0
    for t in tiras:
        out.alpha_composite(t, (0, y)); y += t.height + gap
    return out

def cortar(path, w, h, n, row=0):
    im = Image.open(path).convert("RGBA")
    return [im.crop((i * w, row * h, (i + 1) * w, (row + 1) * h)) for i in range(n)]

from PIL import ImageFont
def regua(frame, S=20, x0=0, y0=0, x1=None, y1=None):
    """Um quadro bem grande com números de coluna/linha (coordenadas do quadro 40x40)."""
    w, h = frame.size; x1 = x1 or w; y1 = y1 or h
    f = frame.crop((x0, y0, x1, y1))
    M = 28
    out = Image.new("RGBA", (f.width * S + M, f.height * S + M), BG)
    big = f.resize((f.width * S, f.height * S), Image.NEAREST)
    out.alpha_composite(big, (M, M))
    d = ImageDraw.Draw(out)
    for gx in range(f.width + 1):
        d.line([(M + gx * S, M), (M + gx * S, M + f.height * S)], fill=(255, 255, 255, 40 if (x0 + gx) % 5 else 110))
    for gy in range(f.height + 1):
        d.line([(M, M + gy * S), (M + f.width * S, M + gy * S)], fill=(255, 255, 255, 40 if (y0 + gy) % 5 else 110))
    for gx in range(f.width):
        d.text((M + gx * S + 3, 8), str((x0 + gx) % 100), fill=(255, 255, 160, 255))
    for gy in range(f.height):
        d.text((2, M + gy * S + 4), str(y0 + gy), fill=(255, 255, 160, 255))
    return out
