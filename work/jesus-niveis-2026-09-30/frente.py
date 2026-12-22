"""Configs da FRENTE dos 3 níveis (coordenadas medidas nas réguas regua_J*_south.png)."""
from PIL import Image
FRENTE = {
    1: {"img": "rot/J1_south.png", "corte": 34, "pes_y": 39, "xm": 25, "lado_obj": "e",
        "obj": lambda x, y: x <= 13, "mao_livre": (32, 36, 30, 35)},
    2: {"img": "rot/J2_south.png", "corte": 36, "pes_y": 41, "xm": 25, "lado_obj": "e",
        "obj": lambda x, y: x <= 13 or (y <= 11 and x <= 16), "mao_livre": (34, 39, 29, 36)},
    3: {"img": "rot/J3_south.png", "corte": 45, "pes_y": 50, "xm": 29, "lado_obj": "d",
        "obj": lambda x, y: x >= 41 or (x == 40 and y <= 35), "mao_livre": (9, 16, 35, 43)},
}

# COSTAS (regua_J*_north.png): o objeto troca de lado da imagem.
COSTAS = {
    1: {"img": "rot/J1_north.png", "corte": 35, "pes_y": 40, "xm": 23, "lado_obj": "d",
        "obj": lambda x, y: x >= 33, "mao_livre": (10, 16, 27, 34)},
    2: {"img": "rot/J2_north.png", "corte": 36, "pes_y": 41, "xm": 23, "lado_obj": "d",
        "obj": lambda x, y: x >= 37 or (y <= 11 and x >= 32), "mao_livre": (8, 13, 30, 36)},
    3: {"img": "rot/J3_north.png", "corte": 45, "pes_y": 50, "xm": 29, "lado_obj": "e",
        "obj": lambda x, y: x <= 13, "mao_livre": (38, 44, 36, 42)},
}

# LADO (regua_lados.png), olhando pra esquerda. N1 e N3 sem objeto separado (cajado sumiu
# no N1; no N3 o estandarte cobre o corpo e sobe junto).
LADO = {
    1: {"img": "rot/J1_west.png", "corte": 36, "pes_y": 39},
    2: {"img": "rot/J2_west.png", "corte": 39, "pes_y": 42, "obj": lambda x, y: x <= 18},
    3: {"img": "rot/J3_west.png", "corte": 46, "pes_y": 50},
}
