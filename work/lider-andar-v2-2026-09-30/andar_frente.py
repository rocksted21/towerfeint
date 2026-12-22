"""FRENTE do Líder: 6 quadros a partir do 1º quadro do parado (o mesmo que o jogo mostra parado).
Movimento copiado do CraftPix (Leader_Walk sul / Mon1k_Walk frente, medidos pixel a pixel):
- cabeça+tronco sobem 0,2,1,0,2,1; a barra e as MÃOS ficam na altura (manga e saia esticam);
- o corpo todo anda 1 px pro lado no 2º passo; um pé por vez; barra empurrada/aberta;
- a mão do lado contrário ao pé da frente desce 1 px (braço balançando)."""
import sys
from PIL import Image
sys.path.insert(0, ".")
from rig import alargar_barra, deslocar_linhas, T
from zoom import cortar

D = "../../tilesets/enemys/Religiosos_4_chars/Lider/pixellab_lider/"
BASE = cortar(D + "Lider1_Idle_front-Sheet.png", 40, 40, 4)[0]

SOBE = [0, -2, -1, 0, -2, -1]
LADO = [0, 0, 0, 1, 1, 1]
PES = ["E", "J", "D", "D", "J", "E"]          # E/D = só aquele pé à mostra; J = os dois juntinhos
BARRA = [+1, "abre", -1, -1, "abre", +1]
MAO_E = [0, 0, 1, 1, 1, 0]                     # mão esquerda (da imagem) desce quando o pé DIREITO vai
MAO_D = [1, 1, 0, 0, 0, 1]

SUJEIRA = [(12, 20), (27, 29)]                 # pixels cinza soltos do PixelLab
MAO_E_BOX = (11, 14, 26, 30)                   # x0, x1, y0, y1 (inclusive)
MAO_D_BOX = (24, 27, 27, 29)
BARRA_Y = (31, 33)
PE_E = [(14, 34), (15, 34), (16, 34), (17, 34)]
PE_D = [(22, 34), (23, 34), (24, 34), (25, 34)]


def _dentro(x, y, box):
    return box[0] <= x <= box[1] and box[2] <= y <= box[3]


def quadro(i: int, base=BASE) -> Image.Image:
    src = base.convert("RGBA").copy(); sp = src.load()
    for k in SUJEIRA:
        sp[k] = T
    W, H = src.size
    out = Image.new("RGBA", src.size, T); op = out.load()
    sobe, lado = SOBE[i], LADO[i]

    def put(x, y, c):
        X = x + lado
        if 0 <= X < W and 0 <= y < H and c[3] > 0:
            op[X, y] = c

    # 1) sombra parada no chão
    for y in range(H):
        for x in range(W):
            c = sp[x, y]
            if 0 < c[3] < 255:
                op[x, y] = c
    # 2) barra (fica no chão), com o balanço/abertura do quadro
    barra = Image.new("RGBA", src.size, T); bp = barra.load()
    for y in range(BARRA_Y[0], BARRA_Y[1] + 1):
        for x in range(W):
            if sp[x, y][3] == 255:
                bp[x, y] = sp[x, y]
    if BARRA[i] == "abre":
        alargar_barra(barra, (32, 33))
    else:
        deslocar_linhas(barra, (32, 33), BARRA[i])
    for y in range(BARRA_Y[0], BARRA_Y[1] + 1):
        for x in range(W):
            put(x, y, bp[x, y])
    # 3) corpo: tudo acima da barra, menos as mãos, sobe; o buraco é a saia/manga esticando
    for x in range(W):
        braco = MAO_E_BOX if _dentro(x, MAO_E_BOX[2], MAO_E_BOX) else (MAO_D_BOX if _dentro(x, MAO_D_BOX[2], MAO_D_BOX) else None)
        corte = (braco[2] - 1) if braco else BARRA_Y[0] - 1        # última linha que sobe
        for y in range(8, corte + 1):
            put(x, y + sobe, sp[x, y])
        # esticão: repete a última linha do corpo até encostar no que ficou parado
        fim = (braco[2] + (MAO_E[i] if braco is MAO_E_BOX else MAO_D[i])) if braco else BARRA_Y[0]
        c = sp[x, corte]
        for y in range(corte + sobe + 1, fim):
            put(x, y, c)
    # 4) mãos: na altura de sempre, + o balanço do braço
    for box, dy in ((MAO_E_BOX, MAO_E[i]), (MAO_D_BOX, MAO_D[i])):
        for y in range(box[2], box[3] + 1):
            for x in range(box[0], box[1] + 1):
                if sp[x, y][3] == 255:
                    put(x, y + dy, sp[x, y])
    # 5) pés
    p = PES[i]
    if p in ("E", "J"):
        for (x, y) in PE_E:
            put(x + (1 if p == "J" else 0), y, sp[x, y])
    if p in ("D", "J"):
        for (x, y) in PE_D:
            put(x - (1 if p == "J" else 0), y, sp[x, y])
    return out


def quadros():
    return [quadro(i) for i in range(6)]


if __name__ == "__main__":
    from zoom import tira, pilha
    fr = [f.crop((8, 4, 32, 37)) for f in quadros()]
    L = ((30, (255, 80, 80, 150)), (4, (80, 200, 255, 120)))
    pilha([tira(fr[:3], S=16, linhas=L), tira(fr[3:], S=16, linhas=L)]).save("frente_v2_grande.png")
    print("topo", [f.getbbox()[1] for f in quadros()])
