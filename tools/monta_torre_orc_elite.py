#!/usr/bin/env python3
"""Monta a Torre_Orc_MeleeEspecial nível 1 (o Ferreiro do Orc, PixelLab
character v3 "Ferreiro C" de 2026-09-16) a partir de 18 quadros já reduzidos a 16 cores:
os 9 primeiros são o idle, os 9 seguintes o ataque (varrida do cutelo).

    python3 tools/monta_torre_orc_elite.py <pasta_com_0..17.png> [nivel]

[nivel] 2 ou 3 escreve <cena>_NivelN.tscn com root = nó de nível (secao 6
do GAMEDESIGN_torres.md), a arma do nível na bigorna (WeaponBuffEffect2/3).

Diferença pro monta_torre_v3.py (Slime): aqui o corte NÃO é por quadro. O
cutelo sai pros dois lados na varrida, então recortar cada quadro no próprio
conteúdo e centralizar faria o corpo pular de lado. O recorte é UM retângulo
comum (união das caixas de todos os quadros) aplicado igual em todos — o pé
e o eixo do corpo ficam parados, e o cutelo é que sai da caixa.

O pé preserva o lugar da caixa antiga da elite do Orc: y = 16 em coordenadas
de torre1/Nivel1 (tile_001 em -24 + linha 40 do conteúdo).
"""
import os
import sys
from PIL import Image, ImageChops

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PE = -16.0          # fundo do quadro, em torre1/NivelN (igual nos 3 níveis).
                    # 2026-09-16: era 16 (o pé da caixa antiga) e nascia 1 grid
                    # ABAIXO do lugar — pedido dele: subir 32px.
# A ARMA deitada na bigorna (2026-09-16, pedido dele: o projétil fica na torre e
# SAI dela no ataque). `bigorna` = onde a arma senta, medido na tela do PixelLab
# a partir do centro (N1, Ferreiro C: tampo em x 14..40, y 30..33 -> +3,+7, a
# arma um pouco acima pra parecer deitada). Ajuste fino no Inspector, nó "Arma".
NIVEIS = {
    # chibi 2026-09-16 (N1c tela 36 / N2c tela 44 / N3c tela 52), tampo medido
    # na grade: N1 x20..28 y25..27; N2 x12..30 y27..30; N3 x20..44 y34..38.
    1: dict(arma="3_se2m2", bigorna=(6, 6)),
    2: dict(arma="4_itf2e", bigorna=(-1, 4)),
    3: dict(arma="7_wbe3", bigorna=(6, 8)),
}


def destino(nivel):
    return os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Orc_MeleeEspecial_Nivel%d" % nivel)


def cena(nivel):
    sufixo = "" if nivel == 1 else "_Nivel%d" % nivel
    return os.path.join(RAIZ, "scenes/torres/Torre_Orc_MeleeEspecial%s.tscn" % sufixo)
# O tile de 16px do WeaponBuffEffect1 fica centrado em (-1, 5) do root dele
# (Arma1 em (7,13) com a célula (-1,-1)).
ARMA_VISUAL_OFFSET = (-1, 5)
N_IDLE, N_ATK = 9, 9
FPS_IDLE, FPS_ATK = 6.0, 12.0
# Quadro de ataque quase igual ao anterior é tempo morto (o v3 segurou o
# martelo na bigorna por 3 quadros e a martelada de 12 fps "parecia 6" —
# queixa dele, 2026-09-16). Abaixo disto de pixels mudados, o quadro cai.
ATK_MIN_DIFF_PX = 120

UIDS = {1: ' uid="uid://b2uq5aicojmyj"', 2: ' uid="uid://mhuyrp57pxo0"', 3: ' uid="uid://djsynvq2niga4"'}


def cabecalho(nivel):
    L = ['[gd_scene format=3%s]' % UIDS.get(nivel, ""), '']
    if nivel == 1:
        L += ['[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]',
              '[ext_resource type="PackedScene" uid="uid://0kpafnanyqyw" path="res://scenes/Projectiles/Projectile_BestaPesada.tscn" id="3_itf2e"]']
    L += ['[ext_resource type="PackedScene" uid="uid://bgemu1kjnsp6v" path="res://scenes/Projectiles/WeaponBuffEffect1.tscn" id="3_se2m2"]',
          '[ext_resource type="PackedScene" uid="uid://d4hgyrg3j7elo" path="res://scenes/Projectiles/WeaponBuffEffect2.tscn" id="4_itf2e"]',
          '[ext_resource type="PackedScene" uid="uid://doysy0x2gg6y1" path="res://scenes/Projectiles/WeaponBuffEffect3.tscn" id="7_wbe3"]',
          '[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Orc_MeleeEspecial_Nivel%d/v3_idle.png" id="2_idle"]' % nivel,
          '[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Orc_MeleeEspecial_Nivel%d/v3_attack.png" id="3_atk"]' % nivel, '']
    return L


def carrega(pasta):
    return [Image.open(os.path.join(pasta, "%d.png" % i)).convert("RGBA")
            for i in range(N_IDLE + N_ATK)]


def caixa_comum(ims):
    bbs = [im.getbbox() for im in ims]
    x0 = min(b[0] for b in bbs) - 1
    y0 = min(b[1] for b in bbs) - 1
    x1 = max(b[2] for b in bbs) + 1
    y1 = max(b[3] for b in bbs) + 1
    # Caixa PAR: o AnimatedSprite2D é centrado, e caixa ímpar põe o nó em
    # meio pixel — com o filtro Linear do projeto o sprite sai BORRADO em
    # campo (queixa dele, 2026-09-16 17:26). Par + posição inteira = nítido.
    if (x1 - x0) % 2:
        x1 += 1
    if (y1 - y0) % 2:
        y1 += 1
    return (x0, y0, x1, y1)


def folha(ims, caixa):
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    f = Image.new("RGBA", (W * len(ims), H), (0, 0, 0, 0))
    for i, im in enumerate(ims):
        f.paste(im.crop(caixa), (i * W, 0))
    return f


def frames_tscn(anim, ext, n, W, H):
    L = []
    for i in range(n):
        L += ['[sub_resource type="AtlasTexture" id="AT_%s_%d"]' % (anim, i),
              'atlas = ExtResource("%s")' % ext,
              'region = Rect2(%d, 0, %d, %d)' % (i * W, W, H), '']
    return L


def bloco(anim, n, loop, speed):
    q = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%s_%d")\n}' % (anim, i)
                  for i in range(n))
    return '{\n"frames": [%s],\n"loop": %d,\n"name": &"%s",\n"speed": %s\n}' % (q, loop, anim, speed)


def sem_tempo_morto(atk):
    """Tira do ataque os quadros que quase não mudam em relação ao anterior."""
    fora = []
    for i in range(1, len(atk)):
        diff = ImageChops.difference(atk[i], atk[i - 1])
        n = sum(1 for p in diff.getdata() if p != (0, 0, 0, 0))
        if n < ATK_MIN_DIFF_PX:
            fora.append(i)
    if fora:
        print("  ataque: quadros parados removidos", fora)
    return [im for i, im in enumerate(atk) if i not in fora]


def monta(pasta, nivel=1):
    t = NIVEIS[nivel]
    ims = carrega(pasta)
    ims = ims[:N_IDLE] + sem_tempo_morto(ims[N_IDLE:])
    n_atk = len(ims) - N_IDLE
    caixa = caixa_comum(ims)
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    os.makedirs(destino(nivel), exist_ok=True)
    # SEM despixellab (2026-09-16: passou uma vez a pedido dele e "perdeu a
    # definição" — em aço escuro o recolor do contorno vira lama). Só as 16
    # cores do reduce_colors, como manda a seção 15.0.
    folha(ims[:N_IDLE], caixa).save(os.path.join(destino(nivel), "v3_idle.png"))
    folha(ims[N_IDLE:], caixa).save(os.path.join(destino(nivel), "v3_attack.png"))
    # eixo do corpo = centro da tela do PixelLab; o quadro comum pode não estar
    # centrado nele (o cutelo sai mais pra um lado), então o nó compensa.
    eixo = ims[0].width / 2.0
    x = int(round(eixo - (caixa[0] + W / 2.0)))
    y = int(round(PE - H / 2.0))
    print("caixa comum %dx%d (recorte %s)  Orc em (%s, %s)" % (W, H, caixa, x, y))

    L = cabecalho(nivel)
    L += frames_tscn("default", "2_idle", N_IDLE, W, H)
    L += frames_tscn("attack", "3_atk", n_atk, W, H)
    L += ['[sub_resource type="SpriteFrames" id="SF"]',
          'animations = [%s, %s]' % (bloco("attack", n_atk, 0, FPS_ATK),
                                     bloco("default", N_IDLE, 1, FPS_IDLE)), '']
    if nivel == 1:
        L += ['[node name="TorreOrcMeleeEspecial" type="Node2D"]',
              'z_index = 1', 'script = ExtResource("1")',
              'tower_audio_id = "OrcMeleeEspecial"',
              'level_1_projectile_scene = ExtResource("3_se2m2")',
              'level_2_projectile_scene = ExtResource("4_itf2e")',
              'level_3_projectile_scene = ExtResource("7_wbe3")',
              'level_3_projectile_scene_2 = ExtResource("3_itf2e")',
              'support_projectile_scene = ExtResource("3_itf2e")', '',
              '[node name="torre1" type="Node2D" parent="."]', '',
              '[node name="Nivel1" type="Node2D" parent="torre1"]', '']
        pai = "torre1/Nivel1"
    else:
        # root É o nó de nível: TowerLevelArt.ensure_level pendura direto em torre1
        L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '']
        pai = "."
    L += ['[node name="Orc" type="AnimatedSprite2D" parent="%s"]' % pai,
          'position = Vector2(%s, %s)' % (x, y),
          'sprite_frames = SubResource("SF")',
          'autoplay = "default"', '',
          '[node name="Arma" parent="%s" instance=ExtResource("%s")]' % (pai, t["arma"]),
          'position = Vector2(%d, %d)' % (x + t["bigorna"][0] - ARMA_VISUAL_OFFSET[0],
                                          y + t["bigorna"][1] - ARMA_VISUAL_OFFSET[1]), '']
    open(cena(nivel), "w").write("\n".join(L))
    print("->", cena(nivel).replace(RAIZ + "/", ""))


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    monta(sys.argv[1], int(sys.argv[2]) if len(sys.argv) == 3 else 1)
