"""Andar do Monge N2 com o ritmo CraftPix (receita do Super Heroes:
Super Heroes/teste_pecas/esqueleto_andar.py). Juntas marcadas à mão no quadro
parado (o monge não tem as cores-chave do herói de lá). Ritmo medido no monge
do CraftPix (Mon1k_Walk, corpo 25 px): cabeça 0,-2,-1,0,-2,-1; corpo 1 px."""
import json, os, sys
sys.path.insert(0, "/Users/lucian/Projetos Rocksted/Super Heroes/teste_pecas")
import esqueleto_andar as E
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
E.CABECA = [0, -2, -1, 0, -2, -1]
E.CORPO = [0, -1, 0, 0, -1, 0]
esc = lambda l: [(round(x * 0.6), round(y * 0.6)) for x, y in l]
for d in E.MOVIMENTO:
    for parte in ("pe", "mao"):
        for lado in ("RIGHT", "LEFT"):
            E.MOVIMENTO[d][parte][lado] = esc(E.MOVIMENTO[d][parte][lado])

# juntas do quadro parado (px no canvas 52x52); de frente a DIREITA do monge fica à esquerda da imagem
JUNTAS = {
    "south": {
        "NOSE": (26, 22), "RIGHT EYE": (21.5, 20), "LEFT EYE": (30.5, 20),
        "RIGHT EAR": (19, 20), "LEFT EAR": (33, 20), "NECK": (26, 25),
        "RIGHT SHOULDER": (20, 27), "LEFT SHOULDER": (32, 27),
        "RIGHT ELBOW": (18.5, 30.5), "LEFT ELBOW": (33.5, 30.5),
        "RIGHT ARM": (18, 34), "LEFT ARM": (34, 34),
        "RIGHT HIP": (23, 34), "LEFT HIP": (29, 34),
        "RIGHT KNEE": (22.5, 37), "LEFT KNEE": (29.5, 37),
        "RIGHT LEG": (22, 39.5), "LEFT LEG": (30, 39.5),
    },
}

def main(direcao):
    base = Image.open(os.path.join(AQUI, "parado_%s.png" % {"south": "down", "north": "up", "east": "side"}[direcao])).convert("RGBA")
    j0 = JUNTAS[direcao]
    quadros = [E.quadro(j0, i, direcao) for i in range(6)]
    w, h = base.size
    json.dump({"first_frame_keypoints": E.para_json(j0, w, h, direcao),
               "keypoints": [E.para_json(q, w, h, direcao) for q in quadros]},
              open(os.path.join(AQUI, "esqueleto_%s.json" % direcao), "w"))
    fundo = Image.new("RGBA", base.size, (100, 107, 120, 255)); fundo.alpha_composite(base)
    E.desenhar(fundo, j0, 8).save(os.path.join(AQUI, "esqueleto_%s_parado.png" % direcao))
    tiras = [E.desenhar(fundo, q, 8).convert("RGB") for q in quadros]
    t = Image.new("RGB", (tiras[0].width * 6, tiras[0].height))
    for i, x in enumerate(tiras): t.paste(x, (i * x.width, 0))
    t.save(os.path.join(AQUI, "esqueleto_%s_tira.png" % direcao))
    print("ok", direcao)

main(sys.argv[1] if len(sys.argv) > 1 else "south")
