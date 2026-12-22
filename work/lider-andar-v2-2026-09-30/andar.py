"""Andar do LÍDER (tropa da torre especial dos Religiosos) desenhado quadro a quadro, com o
movimento medido pixel a pixel no CraftPix (Leader_Walk e Mon1k_Walk):
- cabeça+tronco sobem 0,2,1,0,2,1 px; barra da túnica e MÃOS ficam na altura (saia/manga esticam);
- o corpo todo anda 1 px pro lado no 2º passo; um pé por vez à mostra; barra empurrada/aberta;
- a mão do lado contrário ao pé da frente desce 1 px (o braço balança).
Frente = 1º quadro do parado do jogo; costas = quadro antigo com os dois pés no chão."""
import sys
from PIL import Image
sys.path.insert(0, ".")
from rig import alargar_barra, deslocar_linhas, T
from zoom import cortar

D = "../../tilesets/enemys/Religiosos_4_chars/Lider/pixellab_lider/"
B = "../../../backups/lider-antes-2026-09-30/"

RITMO = {
    "sobe": [0, -2, -1, 0, -2, -1],
    "lado": [0, 0, 0, 1, 1, 1],
    "pes": ["E", "J", "D", "D", "J", "E"],        # E/D = só aquele pé; J = os dois juntinhos (passagem)
    "barra": [+1, "abre", -1, -1, "abre", +1],
    "mao_e": [0, 0, 1, 1, 1, 0],
    "mao_d": [1, 1, 0, 0, 0, 1],
}

FRENTE = {
    "base": lambda: cortar(D + "Lider1_Idle_front-Sheet.png", 40, 40, 4)[0],
    "consertos": {(12, 20): T, (27, 29): T},       # pixels cinza soltos do PixelLab
    "mao_e": (11, 14, 26, 30), "mao_d": (24, 27, 27, 29),   # x0,x1,y0,y1 inclusive
    "barra": (31, 33), "barra_mexe": (32, 33),
    "pe_e": [(14, 34), (15, 34), (16, 34), (17, 34)],
    "pe_d": [(22, 34), (23, 34), (24, 34), (25, 34)],
}
COSTAS = {
    "base": lambda: cortar(B + "Lider1_Walk_back-Sheet.png", 40, 40, 6)[3],
    "consertos": {(12, 26): (0, 0, 0, 255)},
    "mao_e": (11, 14, 27, 30), "mao_d": (24, 28, 27, 31),
    "barra": (32, 33), "barra_mexe": (32, 33),
    "pe_e": [(15, 34), (16, 34), (17, 34), (18, 34)],
    "pe_d": [(22, 34), (23, 34), (24, 34)],
}


def _dentro_x(x, box):
    return box[0] <= x <= box[1]


def quadro(cfg: dict, i: int, ritmo=RITMO) -> Image.Image:
    src = cfg["base"]().convert("RGBA").copy(); sp = src.load()
    for k, c in cfg["consertos"].items():
        sp[k] = c
    W, H = src.size
    out = Image.new("RGBA", src.size, T); op = out.load()
    sobe, lado = ritmo["sobe"][i], ritmo["lado"][i]
    mao_e, mao_d = cfg["mao_e"], cfg["mao_d"]
    dy_e, dy_d = ritmo["mao_e"][i], ritmo["mao_d"][i]
    b0, b1 = cfg["barra"]
    pes = set(cfg["pe_e"]) | set(cfg["pe_d"])

    def put(x, y, c):
        X = x + lado
        if 0 <= X < W and 0 <= y < H and c[3] > 0:
            op[X, y] = c

    # 1) sombra: parada no chão (não balança)
    for y in range(H):
        for x in range(W):
            c = sp[x, y]
            if 0 < c[3] < 255:
                op[x, y] = c
    # 2) barra: fica no chão; empurrada pro lado ou aberta
    barra = Image.new("RGBA", src.size, T); bp = barra.load()
    for y in range(b0, b1 + 1):
        for x in range(W):
            if sp[x, y][3] == 255 and not (_dentro_x(x, mao_e) and y <= mao_e[3]) and not (_dentro_x(x, mao_d) and y <= mao_d[3]):
                bp[x, y] = sp[x, y]
    modo = ritmo["barra"][i]
    if modo == "abre":
        alargar_barra(barra, cfg["barra_mexe"])
    elif modo:
        deslocar_linhas(barra, cfg["barra_mexe"], modo)
    for y in range(b0, b1 + 1):
        for x in range(W):
            put(x, y, bp[x, y])
    # 3) corpo sobe; o buraco que fica é a saia (ou a manga, na coluna do braço) esticando
    for x in range(W):
        braco = mao_e if _dentro_x(x, mao_e) else (mao_d if _dentro_x(x, mao_d) else None)
        corte = braco[2] - 1 if braco else b0 - 1
        for y in range(0, corte + 1):
            if sp[x, y][3] == 255 and (x, y) not in pes:
                put(x, y + sobe, sp[x, y])
        fim = braco[2] + (dy_e if braco is mao_e else dy_d) if braco else b0
        c = sp[x, corte]
        if c[3] == 255:
            for y in range(corte + sobe + 1, fim):
                put(x, y, c)
    # 4) mãos: na altura de sempre + balanço do braço
    for box, dy in ((mao_e, dy_e), (mao_d, dy_d)):
        for y in range(box[2], box[3] + 1):
            for x in range(box[0], box[1] + 1):
                if sp[x, y][3] == 255 and (x, y) not in pes:
                    put(x, y + dy, sp[x, y])
    # 5) pés
    p = ritmo["pes"][i]
    if p in ("E", "J"):
        for (x, y) in cfg["pe_e"]:
            put(x + (1 if p == "J" else 0), y, sp[x, y])
    if p in ("D", "J"):
        for (x, y) in cfg["pe_d"]:
            put(x - (1 if p == "J" else 0), y, sp[x, y])
    return out


def quadros(cfg):
    return [quadro(cfg, i) for i in range(6)]


if __name__ == "__main__":
    from zoom import tira, pilha
    for nome, cfg in (("frente", FRENTE), ("costas", COSTAS)):
        fr = [f.crop((8, 4, 32, 37)) for f in quadros(cfg)]
        L = ((30, (255, 80, 80, 150)), (4, (80, 200, 255, 120)))
        pilha([tira(fr[:3], S=16, linhas=L), tira(fr[3:], S=16, linhas=L)]).save("%s_v3_grande.png" % nome)
        print(nome, "topo", [f.getbbox()[1] for f in quadros(cfg)], "pé", [f.getbbox()[3] for f in quadros(cfg)])
