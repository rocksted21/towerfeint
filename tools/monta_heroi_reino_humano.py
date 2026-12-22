#!/usr/bin/env python3
"""monta_heroi_reino_humano.py — folhas do herói do Reino Humano (2026-10-02) no padrão dos heróis.

APOSENTADO 2026-10-04: o herói virou o ALDRAN do PixelLab (folhas por
tools/pixellab_seq_to_hero_sheet.py). Rodar isto APAGA o Aldran com o Espadachim velho.

O herói provisório é o Espadachim nv1 do pack (tilesets/enemys/swordsman-1-3-...). A folha do
pack tem 4 linhas (0 sul, 1 esquerda, 2 direita, 3 norte); a dos heróis tem 3 (0 sul, 1 norte,
2 lado olhando pra ESQUERDA). Este script só recorta e reordena, sem mexer em pixel, e grava em
scenes/herois/ReinoHumano/sprites/reino_humano_<anim>.png. Depois:
    python3 tools/build_hero_anim_scenes.py reino_humano
gera o SpriteFrames e a cena reino_humano_hero.tscn (o corpo dele na lane, HeroLaneBody).
O tabuleiro continua desenhando direto da folha do pack (HERO_AVATAR_ART + SWORDSMAN_ART_TYPES).
Rodar de new-game-project/.
"""
import os

from PIL import Image

SRC = "tilesets/enemys/swordsman-1-3-level-pixel-top-down-sprite-character/PNG/Swordsman_lvl1/With_shadow"
OUT = "scenes/herois/ReinoHumano/sprites"
FS = 64
ANIMS = {
    "idle": "Swordsman_lvl1_Idle_with_shadow.png",
    "walk": "Swordsman_lvl1_Walk_with_shadow.png",
    "attack": "Swordsman_lvl1_attack_with_shadow.png",
    "death": "Swordsman_lvl1_Death_with_shadow.png",
}
# linha do herói -> linha do pack (sul, norte, lado-esquerdo)
ROW_FROM = [0, 3, 1]


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for anim, name in ANIMS.items():
        src = Image.open(os.path.join(SRC, name)).convert("RGBA")
        sheet = Image.new("RGBA", (src.width, FS * len(ROW_FROM)))
        for row, from_row in enumerate(ROW_FROM):
            sheet.paste(src.crop((0, from_row * FS, src.width, (from_row + 1) * FS)), (0, row * FS))
        path = os.path.join(OUT, f"reino_humano_{anim}.png")
        sheet.save(path)
        print(f"{path}: {src.width // FS} quadros x {len(ROW_FROM)} linhas")


if __name__ == "__main__":
    main()
