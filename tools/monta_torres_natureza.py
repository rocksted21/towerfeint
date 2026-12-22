#!/usr/bin/env python3
"""monta_torres_natureza.py — as 4 torres da Natureza (2026-10-02) sem PixelLab.

Configuração em cima de tools/torre_craftpix.py. Cada torre = uma TROPA CraftPix da
Natureza (os níveis 1/2/3 do pack viram os níveis da torre) + uma PEÇA dos packs
Glade e Swamp, atrás/embaixo dela:

  BASE      Planta Predadora em cima de um toco          (Swamp Objects.png)
  ELITE     Lagartomem na frente de um ídolo de madeira  (Glade)
  ALCANCE   Cogumelo ao lado de um cogumelão do pântano  (Swamp Objects.png)
  ESPECIAL  Ent ao lado de uma árvore (N3: árvore-rosto) (Swamp Objects.png)

Folhas da tropa: linha 0 = sul, 1 = norte, 2 = olha pra esquerda, 3 = olha pra direita.
Rodar de new-game-project/ (`--previa <png>`, `--so-previa`).
ver docs/notas/towers__troop_tower.md
"""
import io
import os
import sys
import zipfile

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import torre_craftpix as lib  # noqa: E402

BAIXADOS = os.path.expanduser("~/Projetos Rocksted/Baixados/Craftpix")
GLADE = os.path.join(BAIXADOS, "Objetos/glade-objects-top-down-pixel-art/PNG/Objects_separated/Assets_no_shadow")
SWAMP_ZIP = os.path.join(BAIXADOS, "Mapas/swamp-top-down-tileset-pixel-art.zip")
ENEMYS = "tilesets/enemys"

_swamp = []


def swamp(rect, width_cap=None):
    def load():
        if not _swamp:
            with zipfile.ZipFile(SWAMP_ZIP) as z:
                _swamp.append(Image.open(io.BytesIO(z.read("PNG/Objects.png"))).convert("RGBA"))
        return lib.cut(_swamp[0], rect, width_cap)
    return load


def glade(name):
    return lambda: lib.loose(os.path.join(GLADE, name))


def pack(folder, prefix, size):
    return {
        "size": size,
        "idle": lambda n: f"{ENEMYS}/{folder.format(n=n)}/Idle/{prefix.format(n=n)}_Idle_full.png",
        "attack": lambda n: f"{ENEMYS}/{folder.format(n=n)}/Attack/{prefix.format(n=n)}_Attack_full.png",
        "rows": {"default": 0, "attack": 0, "attack_up": 1, "attack_left": 2, "attack_right": 3},
    }


OUT = (34, 28, 20, 255)


def draw_projectile(name):
    sheet = Image.new("RGBA", (64, 16))
    for f in range(4):
        fr = Image.new("RGBA", (16, 16))
        d = ImageDraw.Draw(fr)
        if name == "Semente":
            # semente marrom-esverdeada girando, brilho claro
            body = [(6, 6, 10, 10), (5, 7, 11, 9), (7, 5, 9, 11), (5, 7, 11, 9)][f]
            d.ellipse((body[0] - 1, body[1] - 1, body[2] + 1, body[3] + 1), fill=OUT)
            d.ellipse(body, fill=(126, 140, 52, 255))
            d.point((body[0] + 1, body[1] + 1), fill=(214, 220, 120, 255))
        elif name == "Folha":
            # folha verde girando no ar
            pts = [[(3, 8), (8, 5), (13, 8), (8, 11)], [(5, 4), (8, 3), (11, 12), (8, 13)],
                   [(3, 8), (8, 6), (13, 8), (8, 10)], [(11, 4), (8, 3), (5, 12), (8, 13)]][f]
            d.polygon(pts, fill=(70, 150, 60, 255), outline=OUT)
            d.line([pts[0], pts[2]], fill=(150, 210, 90, 255))
        elif name == "Esporo":
            # nuvenzinha de esporo pulsando, pontinhos em volta
            r = [3, 4, 3, 2][f]
            d.ellipse((8 - r - 1, 8 - r - 1, 8 + r + 1, 8 + r + 1), fill=(120, 96, 70, 255))
            d.ellipse((8 - r, 8 - r, 8 + r, 8 + r), fill=(236, 226, 186, 255))
            d.point((8 - 1, 8 - 1), fill=(255, 255, 240, 255))
            for (px_, py_) in [[(2, 3), (13, 12)], [(3, 12), (12, 2)], [(13, 4), (2, 11)], [(8, 1), (8, 14)]][f]:
                d.point((px_, py_), fill=(220, 210, 160, 255))
        elif name == "Raiz":
            # torrão de raiz girando com terra caindo
            segs = [[(4, 9), (7, 7), (10, 8), (12, 6)], [(6, 4), (8, 7), (7, 10), (9, 12)],
                    [(4, 7), (7, 9), (10, 8), (12, 10)], [(10, 4), (8, 7), (9, 10), (7, 12)]][f]
            d.line(segs, fill=OUT, width=3)
            d.line(segs, fill=(122, 82, 48, 255), width=1)
            d.point((segs[1][0], segs[1][1] + 2), fill=(90, 70, 40, 255))
        sheet.alpha_composite(fr, (f * 16, 0))
    return sheet


CONFIG = {
    "hero": "Natureza",
    "troops": {
        "plant": pack("predator-plant-mobs-pixel-art-pack/PNG/Plant{n}", "Plant{n}", 64),
        "liz": pack("lizardmen-pixel-art-character-sprite-pack/PNG/Lizardman{n}", "Lizardman{n}", 64),
        "mush": pack("mushroom-sprite-pack/PNG/Mushroom{n}", "Mushroom{n}", 64),
        "ent": pack("ent-character-sprites/PNG/Ent{n}", "Ent{n}", 128),
    },
    "pieces": {
        "toco_p": swamp((240, 470, 29, 24)),
        "toco_m": swamp((449, 275, 30, 28)),
        "toco_g": swamp((276, 379, 40, 30)),
        "cogumelo_palido": swamp((278, 306, 37, 62)),
        "cogumelo_roxo": swamp((354, 250, 45, 50)),
        "cogumelo_roxo_g": swamp((133, 312, 56, 69)),
        "toco_galho": swamp((212, 464, 24, 32)),
        "arvore_pequena": swamp((403, 240, 41, 64)),
        # 112 de largura não cabe nos 96 da especial: corta a ponta dos galhos.
        "arvore_rosto": swamp((343, 131, 112, 101), 84),
        "idolo_1": glade("Idols_grass_shadow1.png"),
        "idolo_3": glade("Idols_grass_shadow3.png"),
        "idolo_grande": glade("Big_idols_grass_shadow3.png"),
    },
    # troop_lift ausente = a tropa fica EM CIMA da primeira peça (planta no toco).
    "towers": {
        "MeleeBase": {"troop": "plant", "projectile": "Semente", "levels": [
            {"pieces": [("toco_p", 0, 0)], "troop_dx": 0},
            {"pieces": [("toco_m", 0, 0)], "troop_dx": 0},
            {"pieces": [("toco_g", 0, 0)], "troop_dx": 0},
        ]},
        "MeleeEspecial": {"troop": "liz", "projectile": "Folha", "levels": [
            {"pieces": [("idolo_1", 7, 4)], "troop_dx": -4, "troop_lift": 0},
            {"pieces": [("idolo_3", 7, 4)], "troop_dx": -4, "troop_lift": 0},
            {"pieces": [("idolo_grande", 7, 4)], "troop_dx": -4, "troop_lift": 0},
        ]},
        "Alcance": {"troop": "mush", "projectile": "Esporo", "levels": [
            {"pieces": [("cogumelo_palido", 12, 4)], "troop_dx": -14, "troop_lift": 0},
            {"pieces": [("cogumelo_roxo", 12, 4)], "troop_dx": -14, "troop_lift": 0},
            {"pieces": [("cogumelo_roxo_g", 12, 4)], "troop_dx": -14, "troop_lift": 0},
        ]},
        "Especial": {"troop": "ent", "projectile": "Raiz", "levels": [
            {"pieces": [("toco_galho", 18, 2)], "troop_dx": -26, "troop_lift": 0},
            {"pieces": [("arvore_pequena", 20, 2)], "troop_dx": -26, "troop_lift": 0},
            {"pieces": [("arvore_rosto", 6, 2)], "troop_dx": -19, "troop_lift": 0},
        ]},
    },
    "projectile_tint": {
        "Semente": "Color(0.55, 0.75, 0.3, 0.9)",
        "Folha": "Color(0.45, 0.8, 0.4, 0.9)",
        "Esporo": "Color(0.95, 0.9, 0.7, 0.9)",
        "Raiz": "Color(0.55, 0.4, 0.25, 0.9)",
    },
    "draw_projectile": draw_projectile,
}


if __name__ == "__main__":
    lib.build(CONFIG)
