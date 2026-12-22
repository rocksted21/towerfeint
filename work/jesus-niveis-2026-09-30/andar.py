"""Andar do Jesus (Líder dos Religiosos, N1/N2/N3) desenhado por código em cima do quadro parado,
com o ritmo do CraftPix (Leader_Walk / Mon1k_Walk), o "tranco":
- cabeça+tronco sobem 0,3,1,0,3,1 px; a barra da túnica fica no chão e a saia ESTICA (linha `corte`);
- corpo todo 1 px pro lado no 2º passo; um pé no chão por vez, o outro sobe por baixo da barra;
- barra empurrada pro lado contrário do pé e aberta na passagem;
- o objeto da mão (cajado/cruz/estandarte) anda junto com a mão que segura, sem o tranco do tronco.
Frente e costas usam esta função; o lado está em andar_lado.py."""
import sys
from PIL import Image
sys.path.append("../lider-andar-v2-2026-09-30")
from rig import alargar_barra, deslocar_linhas, T

RITMO = {
    "sobe": [0, -3, -1, 0, -3, -1],
    "lado": [0, 0, 0, 1, 1, 1],
    "pes": ["E", "J", "D", "D", "J", "E"],      # E/D = só aquele pé no chão; J = passagem
    "barra": [+1, "abre", -1, -1, "abre", +1],
    "mao_e": [0, 0, 1, 1, 1, 0],                # mão do lado esquerdo da IMAGEM
    "mao_d": [1, 1, 0, 0, 0, 1],
}


def quadro(base: Image.Image, cfg: dict, i: int, r=RITMO) -> Image.Image:
    sp = base.convert("RGBA").load()
    W, H = base.size
    out = Image.new("RGBA", base.size, T); op = out.load()
    sobe, lado = r["sobe"][i], r["lado"][i]
    corte, pes_y, xm = cfg["corte"], cfg["pes_y"], cfg["xm"]
    no_obj = cfg["obj"]                              # f(x, y) -> True se é objeto + mão que segura
    lado_obj = cfg["lado_obj"]                       # "e"/"d": de que lado da imagem fica o objeto
    dy_obj = r["mao_" + lado_obj][i]
    livre = cfg["mao_livre"]                         # x0, x1, y0, y1 (inclusive)
    dy_livre = r["mao_" + ("d" if lado_obj == "e" else "e")][i]

    def na_livre(x, y):
        return livre[0] <= x <= livre[1] and livre[2] <= y <= livre[3]

    def put(x, y, c):
        X = x + lado
        if 0 <= X < W and 0 <= y < H and c[3] > 0:
            op[X, y] = c

    # 1) pés (por baixo de tudo): o do chão fica; o outro sobe 2 px e some sob a barra
    p = r["pes"][i]
    for y in range(pes_y, H):
        for x in range(W):
            c = sp[x, y]
            if c[3] == 0 or no_obj(x, y):
                continue
            esq = x < xm
            if p == "N":
                put(x, y, c)
            elif p == "J":
                put(x + (1 if esq else -1), y, c)
            elif (p == "E") == esq:
                put(x, y, c)
            else:
                put(x, y - 2, c)
    # 2) barra: linhas entre o corte e os pés ficam no chão, empurradas ou abertas
    barra = Image.new("RGBA", base.size, T); bp = barra.load()
    for y in range(corte + 1, pes_y):
        for x in range(W):
            if sp[x, y][3] and not no_obj(x, y) and not na_livre(x, y):
                bp[x, y] = sp[x, y]
    modo = r["barra"][i]
    mexe = cfg.get("barra_mexe", (pes_y - 2, pes_y - 1))
    if modo == "abre":
        alargar_barra(barra, mexe)
    elif modo:
        deslocar_linhas(barra, mexe, modo)
    for y in range(corte + 1, pes_y):
        for x in range(W):
            if bp[x, y][3]:
                put(x, y, bp[x, y])
    # 3) tronco sobe; o buraco vira saia esticada (repete a linha do corte)
    for x in range(W):
        for y in range(0, corte + 1):
            c = sp[x, y]
            if c[3] and not no_obj(x, y) and not na_livre(x, y):
                put(x, y + sobe, c)
        c = sp[x, corte]
        if c[3] and not no_obj(x, corte) and not na_livre(x, corte):
            for y in range(corte + sobe + 1, corte + 1):
                put(x, y, c)
    # 4) mão livre: na altura de sempre + balanço; a manga estica até ela
    for x in range(livre[0], livre[1] + 1):
        manga = None
        for y in range(livre[2], livre[3] + 1):
            c = sp[x, y]
            if c[3]:
                put(x, y + dy_livre, c)
                manga = manga or c
        acima = sp[x, livre[2] - 1]
        if acima[3] and not no_obj(x, livre[2] - 1):
            for y in range(livre[2] + sobe, livre[2] + dy_livre):
                if op[min(W - 1, x + lado), y][3] == 0:
                    put(x, y, acima)
    # 5) objeto + mão que segura, por cima, sem passar do chão
    chao = cfg.get("chao", base.getbbox()[3] - 1)
    for y in range(H):
        for x in range(W):
            c = sp[x, y]
            if c[3] and no_obj(x, y) and y + dy_obj <= chao:
                put(x, y + dy_obj, c)
    return out


# PARADO: respiração, só o tronco sobe 1 px e volta (4 quadros); pés, barra e mãos quietos.
PARADO = {"sobe": [0, 0, -1, -1], "lado": [0] * 4, "pes": ["N"] * 4, "barra": [None] * 4,
          "mao_e": [0] * 4, "mao_d": [0] * 4}


def parado(base, cfg):
    return [quadro(base, cfg, i, PARADO) for i in range(4)]


def quadros(base, cfg):
    return [quadro(base, cfg, i) for i in range(6)]
