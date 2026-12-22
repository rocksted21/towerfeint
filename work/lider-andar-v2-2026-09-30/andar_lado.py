"""LADO do Líder (olhando pra ESQUERDA, frente = -x). Mesma regra da frente/costas, tirada do CraftPix:
cabeça+tronco sobem 0,2,1,0,2,1 e a túnica estica (barra e mão ficam na altura); a mão balança
pra frente/trás e sobe 1 px nas pontas; na passada um pé sai na frente e o outro atrás, na
passagem os pés se juntam debaixo do corpo."""
import sys
from PIL import Image
sys.path.insert(0, ".")
from rig import T
from zoom import cortar

B = "../../../backups/lider-antes-2026-09-30/"
BASE = lambda: cortar(B + "Lider1_Walk_left-Sheet.png", 40, 40, 6)[0]

SOBE = [0, -2, -1, 0, -2, -1]
MAO_DX = [2, 1, -1, -2, -1, 1]      # + = pra trás (direita), - = pra frente (esquerda)
MAO_DY = [-1, 0, 0, -1, 0, 0]
BARRA = ["abre", None, None, "abre", None, None]

O = (0, 0, 0, 255)
R = (182, 24, 50, 255)      # perna perto
C = (122, 18, 48, 255)      # perna longe (mais escura)
M = (162, 30, 57, 255)

CORTE = 31                   # linhas 0..31 sobem (a 31 é pano liso: esticar não risca); 32..33 = barra; 34..35 = pés
MAO = (19, 30)               # canto sup. esq. da mão (2x2 de pele)
MAO_PIX = {(-1, 0): "A", (0, 0): "P", (1, 0): "P", (-1, 1): "A", (0, 1): "P", (1, 1): "P", (2, 1): "A", (0, 2): "A", (1, 2): "A"}
DEBAIXO_DA_MAO = {(18, 30): C, (19, 30): C, (20, 30): C, (18, 31): M, (19, 31): M, (20, 31): M, (21, 31): C,
                  (18, 32): C, (19, 32): C, (20, 32): C, (21, 32): C}

# Pés por quadro, desenhados à mão: linhas 34 e 35 (chão = 35). x absoluto.
def _pe(x0, cor, largura=2):
    d = {(x0, 34): O, (x0 + largura + 1, 34): O}
    for k in range(largura):
        d[(x0 + 1 + k, 34)] = cor
    for k in range(largura + 2):
        d[(x0 + k, 35)] = O
    return d

JUNTOS = {**_pe(17, R, 3)}                                # passagem: os dois debaixo do corpo
PES = [
    {**_pe(20, C), **_pe(14, R)},     # f0 passada: pé perto na frente, longe atrás
    JUNTOS,
    {**_pe(19, R), **_pe(15, C)},     # f2: pé longe indo pra frente
    {**_pe(20, R), **_pe(14, C)},     # f3 passada: longe na frente, perto atrás
    JUNTOS,
    {**_pe(19, C), **_pe(15, R)},     # f5: pé perto indo pra frente
]


def abrir(img, linhas):
    """Barra abre 1 px pra frente e pra trás na passada; a borda (contorno + friso) anda junto
    e o pano preenche por dentro — o friso dourado continua com 1 px."""
    p = img.load()
    for y in linhas:
        xs = [x for x in range(img.width) if p[x, y][3] == 255]
        if not xs:
            continue
        xl, xr = min(xs), max(xs)
        p[xl - 1, y], p[xl, y], p[xl + 1, y] = p[xl, y], p[xl + 1, y], C
        p[xr + 1, y], p[xr, y] = p[xr, y], C


def quadro(i: int) -> Image.Image:
    src = BASE().convert("RGBA").copy(); sp = src.load()
    W, H = src.size
    cores = {"A": sp[18, 30], "P": sp[19, 30]}
    # tira a mão do lugar (o pano de baixo aparece)
    for k, c in DEBAIXO_DA_MAO.items():
        sp[k] = c
    out = Image.new("RGBA", src.size, T); op = out.load()
    sobe = SOBE[i]

    def put(x, y, c):
        if 0 <= x < W and 0 <= y < H and c[3] > 0:
            op[x, y] = c

    for y in range(H):                          # sombra parada
        for x in range(W):
            c = sp[x, y]
            if 0 < c[3] < 255:
                op[x, y] = c
    barra = Image.new("RGBA", src.size, T); bp = barra.load()
    for y in range(CORTE + 1, 34):              # barra (fica no chão)
        for x in range(W):
            if sp[x, y][3] == 255:
                bp[x, y] = sp[x, y]
    if BARRA[i] == "abre":
        abrir(barra, (32, 33))
    for y in range(CORTE + 1, 34):
        for x in range(W):
            put(x, y, bp[x, y])
    for x in range(W):                          # corpo sobe + esticão
        for y in range(0, CORTE + 1):
            if sp[x, y][3] == 255:
                put(x, y + sobe, sp[x, y])
        c = sp[x, CORTE]
        if c[3] == 255:
            for y in range(CORTE + sobe + 1, CORTE + 1):
                put(x, y, c)
    for (dx, dy), k in MAO_PIX.items():         # mão balançando
        put(MAO[0] + dx + MAO_DX[i], MAO[1] + dy + MAO_DY[i], cores[k])
    for k, c in PES[i].items():                 # pés
        put(k[0], k[1], c)
    return out


def quadros():
    return [quadro(i) for i in range(6)]


if __name__ == "__main__":
    from zoom import tira, pilha
    fr = [f.crop((9, 4, 31, 37)) for f in quadros()]
    L = ((35, (255, 80, 80, 150)), (9, (80, 200, 255, 120)))
    pilha([tira(fr[:3], S=16, linhas=L), tira(fr[3:], S=16, linhas=L)]).save("lado_v1_grande.png")
    print("topo", [f.getbbox()[1] for f in quadros()])
