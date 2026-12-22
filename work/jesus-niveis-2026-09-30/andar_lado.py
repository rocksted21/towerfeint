"""LADO do Jesus (olhando pra ESQUERDA, frente = -x), com o mesmo tranco da frente:
tronco sobe 0,3,1,0,3,1 e a saia estica; a barra fica no chão e abre na passada;
os pés viram dois (perto = cor do sprite, longe = escurecido) e trocam de frente/trás:
passada, juntos, o de trás vem, passada trocada, juntos, o outro vem.
O objeto (cruz do N2) acompanha a mão: vai pra frente/trás 1 px, sem o tranco."""
import sys
from PIL import Image
sys.path.append("../lider-andar-v2-2026-09-30")
from rig import alargar_barra, T

SOBE = [0, -3, -1, 0, -3, -1]
PERTO_DX = [-2, 0, 1, 2, 0, -1]
LONGE_DX = [2, 0, -1, -2, 0, 1]
PE_SOBE = [(0, 0), (0, 0), (0, -1), (0, 0), (0, 0), (-1, 0)]   # (perto, longe): o pé que vem levanta 1 px
BARRA = ["abre", None, None, "abre", None, None]
OBJ_DX = [-1, 0, 0, 1, 0, 0]


def _escuro(c):
    return (c[0] * 6 // 10, c[1] * 6 // 10, c[2] * 6 // 10, c[3]) if sum(c[:3]) > 60 else c


def quadro(base: Image.Image, cfg: dict, i: int) -> Image.Image:
    sp = base.convert("RGBA").load()
    W, H = base.size
    out = Image.new("RGBA", base.size, T); op = out.load()
    corte, pes_y = cfg["corte"], cfg["pes_y"]
    no_obj = cfg.get("obj") or (lambda x, y: False)
    sobe = SOBE[i]

    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H and c[3] > 0:
            op[x, y] = c

    # 1) pés: longe primeiro (escuro, atrás), perto por cima
    for dx, dy, f in ((LONGE_DX[i], PE_SOBE[i][1], _escuro), (PERTO_DX[i], PE_SOBE[i][0], lambda c: c)):
        for y in range(pes_y, H):
            for x in range(W):
                c = sp[x, y]
                if c[3] and not no_obj(x, y):
                    put(x + dx, y + dy, f(c))
    # 2) barra no chão
    barra = Image.new("RGBA", base.size, T); bp = barra.load()
    for y in range(corte + 1, pes_y):
        for x in range(W):
            if sp[x, y][3] and not no_obj(x, y):
                bp[x, y] = sp[x, y]
    if BARRA[i] == "abre":
        alargar_barra(barra, cfg.get("barra_mexe", (pes_y - 2, pes_y - 1)))
    out.alpha_composite(barra)
    # 3) tronco sobe e a saia estica
    for x in range(W):
        for y in range(0, corte + 1):
            c = sp[x, y]
            if c[3] and not no_obj(x, y):
                put(x, y + sobe, c)
        c = sp[x, corte]
        if c[3] and not no_obj(x, corte):
            for y in range(corte + sobe + 1, corte + 1):
                put(x, y, c)
    # 4) objeto por cima, balançando com a mão
    chao = base.getbbox()[3] - 1
    for y in range(H):
        for x in range(W):
            c = sp[x, y]
            if c[3] and no_obj(x, y) and y <= chao:
                put(x + OBJ_DX[i], y, c)
    return out


def quadros(base, cfg):
    return [quadro(base, cfg, i) for i in range(6)]
