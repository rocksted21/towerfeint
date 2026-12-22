#!/usr/bin/env python3
"""monta_torres_reino_humano.py — as 4 torres do Reino Humano (2026-10-02) sem PixelLab.

Configuração em cima de tools/torre_craftpix.py. A tropa da torre é a MESMA que ela solta
(MatchConfig.HERO_ROSTERS.reino_humano), com os níveis do pack, + peças da ARENA DE TREINO
(tilesets/mapas/training-arena-tileset-for-rpg-games/Tiled_files/Objects.png):

  BASE      Espadachim I/II/III   + boneco de treino / flâmula / armeiro de escudos
  ELITE     Espadachim IV/V/VI    + flâmula / armaduras / estandarte
  ALCANCE   Rato I/II/III         + sacos / caixotes / pilha de suprimentos
  ESPECIAL  Espadachim VII/VIII/IX + armeiro de machados / tenda de tiro / tenda do torneio

Folha do espadachim: linha 0 = sul, 1 = esquerda, 2 = direita, 3 = norte.
Folha do rato: 0 = sul, 1 = norte, 2 = esquerda, 3 = direita.
Rodar de new-game-project/ (`--previa <png>`, `--so-previa`).
ver docs/notas/towers__troop_tower.md#reino-humano
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
import torre_craftpix as lib  # noqa: E402

ENEMYS = "tilesets/enemys"
ARENA = "tilesets/mapas/training-arena-tileset-for-rpg-games/Tiled_files/Objects.png"
_arena = []


def arena(rect):
    def load():
        if not _arena:
            _arena.append(Image.open(ARENA).convert("RGBA"))
        return lib.cut(_arena[0], rect)
    return load


SWORD_ROWS = {"default": 0, "attack": 0, "attack_left": 1, "attack_right": 2, "attack_up": 3}
SW13 = f"{ENEMYS}/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl{{n}}/With_shadow/Swordsman_lvl{{n}}_{{a}}_with_shadow.png"
SW46 = f"{ENEMYS}/swordsman-level-4-6-pixel-character-top-down-sprite-pack/PNG/Swordsman_lvl{{n}}/With_shadow/lvl{{n}}_{{a}}_with_shadow.png"
SW79 = f"{ENEMYS}/swordsman-7-9-level-pixel-top-down-sprite-character-pack/PNG/Swordsman_lvl{{n}}/With_shadow/lvl{{n}}_{{a}}_with_shadow.png"
RAT = f"{ENEMYS}/giant-rat-4-direction-pixel-character-sprite-pack/PNG/Rat{{n}}/{{a}}/Rat{{n}}_{{a}}_full.png"


def sword(pattern, first, attack="attack"):
    """`first` = nível do pack que vira o N1 da torre (1, 4 ou 7). No VII-IX a folha
    `attack_with_shadow` do pack é VAZIA; o golpe de verdade é a `attack_normal`."""
    return {
        "size": 64,
        "idle": lambda n: pattern.format(n=n + first - 1, a="Idle"),
        "attack": lambda n: pattern.format(n=n + first - 1, a=attack),
        "rows": SWORD_ROWS,
    }


OUT = (30, 26, 34, 255)


def draw_projectile(name):
    sheet = Image.new("RGBA", (64, 16))
    for f in range(4):
        fr = Image.new("RGBA", (16, 16))
        d = ImageDraw.Draw(fr)
        if name == "Adaga":
            # adaguinha de aço girando
            tip, hilt = [((13, 8), (4, 8)), ((12, 4), (4, 12)), ((8, 2), (8, 13)), ((4, 4), (12, 12))][f]
            d.line([hilt, tip], fill=OUT, width=3)
            d.line([hilt, tip], fill=(196, 206, 222, 255), width=1)
            d.point(hilt, fill=(150, 96, 52, 255))
        elif name in ("Corte", "CorteReal"):
            # meia-lua do golpe (branca na elite, dourada no campeão), pulsando
            r = [5, 6, 6, 5][f]
            color = (236, 242, 255, 255) if name == "Corte" else (255, 214, 96, 255)
            d.arc((8 - r - 1, 8 - r - 1, 8 + r + 1, 8 + r + 1), 200, 340, fill=OUT, width=3)
            d.arc((8 - r, 8 - r, 8 + r, 8 + r), 205, 335, fill=color, width=2)
        elif name == "Pedra":
            # pedrinha cinza que o rato arremessa, girando
            body = [(6, 6, 10, 10), (5, 6, 10, 10), (6, 5, 10, 10), (6, 6, 11, 10)][f]
            d.ellipse((body[0] - 1, body[1] - 1, body[2] + 1, body[3] + 1), fill=OUT)
            d.ellipse(body, fill=(132, 128, 120, 255))
            d.point((body[0] + 1, body[1] + 1), fill=(200, 196, 186, 255))
        sheet.alpha_composite(fr, (f * 16, 0))
    return sheet


CONFIG = {
    "hero": "ReinoHumano",
    "troops": {
        "sw13": sword(SW13, 1),
        "sw46": sword(SW46, 4),
        "sw79": sword(SW79, 7, "attack_normal"),
        "rat": {
            "size": 128,
            "idle": lambda n: RAT.format(n=n, a="Idle"),
            "attack": lambda n: RAT.format(n=n, a="Attack"),
            "rows": {"default": 0, "attack": 0, "attack_up": 1, "attack_left": 2, "attack_right": 3},
        },
    },
    "pieces": {
        "boneco": arena((171, 196, 17, 26)),
        "flamula_a": arena((1, 97, 9, 42)),
        "flamula_b": arena((22, 97, 9, 42)),
        "estandarte": arena((10, 8, 30, 76)),
        "armeiro_escudos": arena((5, 195, 39, 28)),
        "armaduras": arena((104, 87, 40, 52)),
        "alvo_a": arena((194, 50, 24, 25)),
        "armeiro_machados": arena((64, 151, 48, 34)),
        "sacos": arena((32, 276, 31, 23)),
        "caixotes": arena((59, 88, 35, 51)),
        "suprimentos": arena((144, 94, 59, 45)),
        "tenda_alvos": arena((172, 9, 89, 68)),
        "tenda_tronos": arena((60, 9, 89, 71)),
    },
    "towers": {
        "MeleeBase": {"troop": "sw13", "projectile": "Adaga", "levels": [
            {"pieces": [("boneco", 8, 2)], "troop_dx": -5, "troop_lift": 0},
            {"pieces": [("flamula_a", 11, 4), ("boneco", 7, 2)], "troop_dx": -6, "troop_lift": 0},
            {"pieces": [("armeiro_escudos", 4, 4)], "troop_dx": -4, "troop_lift": 0},
        ]},
        "MeleeEspecial": {"troop": "sw46", "projectile": "Corte", "levels": [
            {"pieces": [("flamula_b", 10, 4)], "troop_dx": -3, "troop_lift": 0},
            {"pieces": [("armaduras", 7, 4)], "troop_dx": -5, "troop_lift": 0},
            {"pieces": [("estandarte", 6, 6)], "troop_dx": -4, "troop_lift": 0},
        ]},
        "Alcance": {"troop": "rat", "projectile": "Pedra", "levels": [
            {"pieces": [("sacos", 12, 2)], "troop_dx": -12, "troop_lift": 0},
            {"pieces": [("caixotes", 12, 2)], "troop_dx": -14, "troop_lift": 0},
            {"pieces": [("suprimentos", 10, 2)], "troop_dx": -16, "troop_lift": 0},
        ]},
        "Especial": {"troop": "sw79", "projectile": "CorteReal", "levels": [
            {"pieces": [("armeiro_machados", 18, 4)], "troop_dx": -20, "troop_lift": 0},
            {"pieces": [("tenda_alvos", 4, 4), ("alvo_a", 26, 6)], "troop_dx": -22, "troop_lift": 0},
            {"pieces": [("tenda_tronos", 4, 4)], "troop_dx": -18, "troop_lift": 0},
        ]},
    },
    "projectile_tint": {
        "Adaga": "Color(0.8, 0.85, 0.95, 0.9)",
        "Corte": "Color(0.92, 0.95, 1.0, 0.9)",
        "Pedra": "Color(0.6, 0.58, 0.55, 0.9)",
        "CorteReal": "Color(1.0, 0.85, 0.4, 0.9)",
    },
    "draw_projectile": draw_projectile,
}


if __name__ == "__main__":
    lib.build(CONFIG)
