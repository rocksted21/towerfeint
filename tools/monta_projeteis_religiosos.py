#!/usr/bin/env python3
"""CLI: desenha os projéteis dos Religiosos e escreve as cenas (0 crédito).

    python3 tools/monta_projeteis_religiosos.py

POR QUE (2026-09-22): as torres dos Religiosos atiravam com o projétil PADRÃO
(ArcoIniciante). Cada uma precisa do seu, e a regra do projeto é que o
projétil SAI da arte da torre (ver docs/GAMEDESIGN_torres.md §1 e
[[feedback_projetil_desenhado_na_arte]]).

Aqui os sprites são DESENHADOS em PIL com as cores tiradas da própria arte
(nada de gerador, nada de crédito):

- VELA (confessionário/elite): a vela acesa que o cultista arremessa. Cores
  lidas do quadro 2 do v3_attack: cera 250/219/178, chama 253/250/126 e
  255/210/93.
- LUZ (púlpito/alcance): a fagulha do livro. Cores do quadro 3 do v3_attack:
  miolo 253/240/254, halo 253/252/129 e 255/204/42.

Os dois giram/piscam em 4 quadros e usam o mesmo `projectile_slime.gd` das
outras torres (ele só precisa de um AnimatedSprite2D filho e dos @export
impact_tint/impact_scale).

- SINO (campanário/porrada): a badalada que voa em cada inimigo do alcance.
  Nasceu em 2026-09-22 porque ele cobrou ("cadê o projétil da torre de base
  porrada?") — a onda sozinha não lia como ataque. O dano continua em área: o
  sino é UM por alvo, e o anel (ReligiososBellWave) continua saindo da torre.
"""
from __future__ import annotations

import os

from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEST = os.path.join(RAIZ, "tilesets/torres_recorte/projeteis_religiosos")

CERA = (250, 219, 178, 255)
CERA_ESCURA = (206, 176, 139, 255)
CHAMA = (253, 250, 126, 255)
CHAMA_QUENTE = (255, 210, 93, 255)
LUZ_MIOLO = (253, 240, 254, 255)
LUZ_HALO = (253, 252, 129, 255)
LUZ_BORDA = (255, 204, 42, 255)


def vela(frame: int) -> Image.Image:
    """Vela deitada voando pra ESQUERDA, chama tremendo em 4 quadros."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # corpo deitado (a torre arremessa de lado)
    d.rectangle([6, 7, 13, 9], fill=CERA)
    d.rectangle([6, 10, 13, 10], fill=CERA_ESCURA)
    d.rectangle([5, 8, 5, 9], fill=CERA_ESCURA)  # base
    # pavio + chama na ponta da frente
    tremor = (0, -1, 0, 1)[frame % 4]
    d.point((4, 8 + tremor), fill=(90, 70, 50, 255))
    d.rectangle([2, 7 + tremor, 3, 9 + tremor], fill=CHAMA_QUENTE)
    d.rectangle([2, 8 + tremor, 2, 8 + tremor], fill=CHAMA)
    d.point((1, 8 + tremor), fill=CHAMA)
    return im


def luz(frame: int) -> Image.Image:
    """Fagulha do livro: miolo branco, halo dourado que pulsa."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = (5, 6, 5, 4)[frame % 4]
    c = 8
    d.ellipse([c - r, c - r, c + r - 1, c + r - 1], fill=LUZ_BORDA)
    d.ellipse([c - r + 1, c - r + 1, c + r - 2, c + r - 2], fill=LUZ_HALO)
    d.ellipse([c - 2, c - 2, c + 1, c + 1], fill=LUZ_MIOLO)
    # riscos cruzados (a "cruz" de luz), alternando o braço longo
    if frame % 2 == 0:
        d.rectangle([c - r - 2, c, c + r + 1, c], fill=LUZ_HALO)
    else:
        d.rectangle([c, c - r - 2, c, c + r + 1], fill=LUZ_HALO)
    return im


def sino(frame: int) -> Image.Image:
    """Badalada: o sino de bronze voando com as ondas do toque atrás."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bal = (0, 1, 0, -1)[frame % 4]
    # corpo do sino (boca virada pra frente, esquerda)
    d.polygon([(4, 4 + bal), (10, 4 + bal), (12, 11 + bal), (2, 11 + bal)], fill=LUZ_BORDA)
    d.polygon([(5, 5 + bal), (9, 5 + bal), (10, 10 + bal), (4, 10 + bal)], fill=CHAMA_QUENTE)
    d.rectangle([6, 2 + bal, 8, 3 + bal], fill=CERA_ESCURA)   # alça
    d.rectangle([6, 12 + bal, 8, 12 + bal], fill=CERA_ESCURA)  # badalo
    # ondas do toque, atrás (direita), abrindo e fechando
    for k, x in enumerate((13, 15)):
        if (frame + k) % 2 == 0:
            d.line([(x, 5 + bal), (x, 10 + bal)], fill=LUZ_HALO)
    return im


def folha(func, nome: str) -> str:
    os.makedirs(DEST, exist_ok=True)
    sheet = Image.new("RGBA", (16 * 4, 16), (0, 0, 0, 0))
    for i in range(4):
        sheet.paste(func(i), (i * 16, 0))
    caminho = os.path.join(DEST, "%s.png" % nome)
    sheet.save(caminho)
    return "res://" + os.path.relpath(caminho, RAIZ)


def cena(nome_cena: str, textura: str, no: str, tint: str, escala: float) -> None:
    atlas = "".join(
        '[sub_resource type="AtlasTexture" id="AT_%d"]\natlas = ExtResource("1_tex")\nregion = Rect2(%d, 0, 16, 16)\n\n' % (i, i * 16)
        for i in range(4)
    )
    q = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % i for i in range(4))
    texto = (
        '[gd_scene format=3]\n\n'
        '[ext_resource type="Script" uid="uid://5cjqrq4vg0oa" path="res://scenes/Projectiles/projectile_slime.gd" id="0_script"]\n'
        '[ext_resource type="Texture2D" path="%s" id="1_tex"]\n\n' % textura
        + atlas
        + '[sub_resource type="SpriteFrames" id="SF"]\nanimations = [{\n"frames": [%s],\n"loop": true,\n"name": &"voo",\n"speed": 12.0\n}]\n\n' % q
        + '[node name="%s" type="Node2D"]\nz_index = 1\nscript = ExtResource("0_script")\nimpact_tint = %s\nimpact_scale = %s\n\n' % (nome_cena, tint, escala)
        + '[node name="%s" type="AnimatedSprite2D" parent="."]\nsprite_frames = SubResource("SF")\nautoplay = "voo"\n' % no
    )
    destino = os.path.join(RAIZ, "scenes/Projectiles/%s.tscn" % nome_cena)
    open(destino, "w").write(texto)
    print("->", os.path.relpath(destino, RAIZ))


def main() -> None:
    cena("Projectile_Religiosos_Vela", folha(vela, "vela"), "Vela", "Color(1, 0.72, 0.36, 0.9)", 1.0)
    cena("Projectile_Religiosos_Luz", folha(luz, "luz"), "Luz", "Color(1, 0.95, 0.6, 0.9)", 1.1)
    cena("Projectile_Religiosos_Sino", folha(sino, "sino"), "Sino", "Color(1, 0.85, 0.45, 0.9)", 1.0)


if __name__ == "__main__":
    main()
