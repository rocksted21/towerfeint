"""Elite N3 dos Religiosos = os 14 quadros da N2 + acabamento de nível 3.

Nada de IA: cada pixel das peças novas está escrito abaixo, em coordenadas da
N2 (quadro 46x56). O quadro N3 é 52x68 com a N2 colada em (OX, OY), então a
cabine e o cultista ficam idênticos e no mesmo lugar do mundo que na N2.

Peças: torrinha com a cruz no alto do frontão (cobre a cruz antiga),
contrafortes de pedra nos dois cantos e vitral na parede lateral.
Rodar: python3 desenhar_n3.py  -> n3_idle.png, n3_attack.png, previews.
"""
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
N2 = os.path.join(HERE, "../../tilesets/torres_recorte/Torre_Religiosos_MeleeEspecial_Nivel2")
FW2, FH2 = 46, 56          # quadro da N2
FW3, FH3 = 52, 68          # quadro da N3 (par nos dois eixos: sprite centrado não cai em meio pixel)
OX, OY = 3, 12             # onde a N2 entra no quadro da N3

# Cores tiradas da própria N2 (mesmo contorno, mesmo ouro, mesma ardósia).
PAL = {
    "k": "000000",
    # ouro, do mais escuro ao brilho
    "1": "764f20", "2": "9d6a2d", "3": "be803d", "4": "e8ad6d", "5": "f9c857", "6": "ffe9a0",
    # ardósia do telhado
    "a": "15132d", "b": "28233b", "c": "34364f", "d": "474459", "e": "57576c", "f": "787572", "g": "8d8b8a",
    # pedra da base
    "o": "261d32", "p": "49474c", "q": "6b6a69", "t": "ad9d9e", "u": "c2b4b1",
    # madeira
    "h": "291727", "j": "4a291c", "l": "5a361a", "m": "63401a", "n": "835925",
    # vidro do vitral (azul do capuz, vermelho do cabelo)
    "B": "3c5169", "C": "4c6680", "D": "6d8bb1", "E": "c3e5f8", "R": "6d173e", "S": "c0372b", "T": "f45e46",
}
RGBA = {k: tuple(int(v[i:i + 2], 16) for i in (0, 2, 4)) + (255,) for k, v in PAL.items()}

# --- torrinha + cruz, em cima do frontão (x 11..20). Cobre a cruz antiga inteira.
TORRE = (11, -10, [
    "....kk....",   # -10
    "...k65k...",   # -9
    ".kkk53kkk.",   # -8
    ".k665533k.",   # -7  braços: frente clara, lado escuro
    ".k333222k.",   # -6
    ".kkk53kkk.",   # -5
    "...k53k...",   # -4
    "...k53k...",   # -3
    "...kgck...",   # -2  ponta do telhadinho
    "..kgfcbk..",   # -1
    "..kfecbk..",   #  0
    ".kgffcbak.",   #  1
    ".kfeedcbk.",   #  2
    "kgfffccbak",   #  3
    "k66544322k",   #  4  friso dourado
    "kuttqkpppk",   #  5  bloco de pedra: frente clara, lado escuro
    "kutkkkqpok",   #  6  janelinha em arco
    "ktkDEkkpok",   #  7
    "ktkCDkqpok",   #  8
    "kttkkqqpok",   #  9
])

# --- contraforte esquerdo, canto da frente (desenhado ATRÁS da N2: a mão do
# cultista no ataque passa na frente dele). Pináculo em cima, degrau embaixo.
CONTRA_E = (0, 8, [
    "...k...",   #  8
    "..k6k..",   #  9
    "..k4k..",   # 10
    ".kgfck.",   # 11
    ".kgfck.",   # 12
    "..k3k..",   # 13
    ".ktqpk.",   # 14
    ".ktqpk.",   # 15
    ".ktqpk.",   # 16
    ".kpppk.",   # 17
    ".ktqpk.",   # 18
    ".ktqpk.",   # 19
    ".ktqpk.",   # 20
    ".ktqpk.",   # 21
    ".kpppk.",   # 22
    ".ktqpk.",   # 23
    ".ktqpk.",   # 24
    ".ktqpk.",   # 25
    ".ktqpk.",   # 26
    ".kpppk.",   # 27
    ".ktqpk.",   # 28
    ".ktqpk.",   # 29
    "kktqpk.",   # 30
    "ktqqpk.",   # 31
    "ktqqpk.",   # 32
    "ktqqpk.",   # 33
    "kpppok.",   # 34
    "ktqqpk.",   # 35
    "ktqqpk.",   # 36
    "ktqqpk.",   # 37
    "ktqqpk.",   # 38
    "kpppok.",   # 39
    "ktqqpk.",   # 40
    "ktqqpk.",   # 41
    "ktqqpk.",   # 42
    "ktqqpk.",   # 43
    "kpppok.",   # 44
    "ktqqpkk",   # 45
    "kqqqqqk",   # 46
    ".kkkkk.",   # 47
])

# --- contraforte direito, canto do fundo (lado na sombra: pedra mais escura)
CONTRA_D = (39, 7, [
    "...k...",   #  7
    "..k6k..",   #  8
    "..k4k..",   #  9
    ".kgfck.",   # 10
    ".kgfck.",   # 11
    "..k3k..",   # 12
    ".kqpok.",   # 13
    ".kqpok.",   # 14
    ".kqpok.",   # 15
    ".kqpok.",   # 16
    ".kppok.",   # 17
    ".kqpok.",   # 18
    ".kqpok.",   # 19
    ".kqpok.",   # 20
    ".kqpok.",   # 21
    ".kppok.",   # 22
    ".kqpok.",   # 23
    ".kqpok.",   # 24
    ".kqpok.",   # 25
    ".kqpok.",   # 26
    ".kppok.",   # 27
    ".kqpok.",   # 28
    ".kqpokk",   # 29  degrau
    ".kqppok",   # 30
    ".kqppok",   # 31
    ".kqppok",   # 32
    ".kppppk",   # 33
    ".kqppok",   # 34
    ".kqppok",   # 35
    ".kqppok",   # 36
    ".kqppok",   # 37
    ".kppppk",   # 38
    ".kqppok",   # 39
    ".kqppok",   # 40
    ".kqppok",   # 41
    ".kqppok",   # 42
    ".kppppk",   # 43
    ".kqqqqk",   # 44
    "..kkkk.",   # 45
])

# --- vitral em arco na parede lateral (x 28..36), por cima da treliça
VITRAL = (28, 19, [
    "....k....",   # 19
    "...k4k...",   # 20
    "..k4D4k..",   # 21
    ".k4DED4k.",   # 22
    ".k3DkD3k.",   # 23
    "k3CDkDC3k",   # 24
    "k3CDkDC3k",   # 25
    "k3kkkkk3k",   # 26
    "k3TSkST3k",   # 27
    "k3SRkRS3k",   # 28
    "k3SRkRS3k",   # 29
    "k3kkkkk3k",   # 30
    "k35kkk53k",   # 31
    "k3545453k",   # 32
    "k3kkkkk3k",   # 33
    "k2222222k",   # 34
    "kkkkkkkkk",   # 35
])

# ordem: atrás da N2 primeiro, depois a N2, depois o que vai na frente
BEHIND = [CONTRA_E, CONTRA_D]
FRONT = [VITRAL, TORRE]


def stamp(img, piece, behind):
    x0, y0, rows = piece
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            X, Y = x0 + i + OX, y0 + j + OY
            if behind and img.getpixel((X, Y))[3] > 0:
                continue
            img.putpixel((X, Y), RGBA[ch])


def n3_frame(f2):
    img = Image.new("RGBA", (FW3, FH3), (0, 0, 0, 0))
    img.alpha_composite(f2, (OX, OY))
    for p in BEHIND:
        stamp(img, p, True)
    for p in FRONT:
        stamp(img, p, False)
    return img


def strip(name):
    src = Image.open(os.path.join(N2, name)).convert("RGBA")
    n = src.width // FW2
    out = Image.new("RGBA", (FW3 * n, FH3), (0, 0, 0, 0))
    frames = []
    for i in range(n):
        f3 = n3_frame(src.crop((i * FW2, 0, (i + 1) * FW2, FH2)))
        out.alpha_composite(f3, (i * FW3, 0))
        frames.append(f3)
    return out, frames


if __name__ == "__main__":
    idle, idle_f = strip("v3_idle.png")
    atk, atk_f = strip("v3_attack.png")
    idle.save(os.path.join(HERE, "n3_idle.png"))
    atk.save(os.path.join(HERE, "n3_attack.png"))
    f0 = idle_f[0]
    bb = f0.getbbox()
    area = sum(1 for p in f0.getdata() if p[3] > 128)
    print("N3 quadro 0: bbox", bb, "tamanho %dx%d" % (bb[2] - bb[0], bb[3] - bb[1]), "area", area)
    # comparação ampliada N2 x N3 (pé alinhado)
    n2 = Image.open(os.path.join(N2, "v3_idle.png")).convert("RGBA").crop((0, 0, FW2, FH2))
    Z = 8
    cmp_ = Image.new("RGBA", (FW2 + FW3 + 12, FH3 + 4), (58, 84, 58, 255))
    cmp_.alpha_composite(n2, (4, 2 + OY))
    cmp_.alpha_composite(f0, (FW2 + 8, 2))
    cmp_.resize((cmp_.width * Z, cmp_.height * Z), Image.NEAREST).save(os.path.join(HERE, "preview_n2_n3.png"))
    # quadros de ataque lado a lado (confere a mão do cultista na frente do contraforte)
    Z2 = 4
    row = Image.new("RGBA", (FW3 * len(atk_f), FH3), (58, 84, 58, 255))
    for i, f in enumerate(atk_f):
        row.alpha_composite(f, (i * FW3, 0))
    row.resize((row.width * Z2, row.height * Z2), Image.NEAREST).save(os.path.join(HERE, "preview_ataque.png"))
