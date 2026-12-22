#!/usr/bin/env python3
"""Monta a Torre_Orc_MeleeBase (o Totem do Orc, PixelLab character v3
"Orc Base A" de 2026-09-16) a partir de 18 quadros já reduzidos a 16 cores:
9 de idle + 9 de ataque (arremesso com as duas mãos).

    python3 tools/monta_torre_orc_base.py <pasta_com_0..17.png> [nivel]

Mesmo desenho do Ferreiro (tools/monta_torre_orc_elite.py, de onde vêm as
funções de recorte/folha/tscn): recorte comum, pé em y = 16, "Orc" com
default/attack. O escudo está DESENHADO na arte (v3 por reference_image do
nosso totem + tile do escudo, 2026-09-16 — nó solto ficava "parado igual uma
pedra" enquanto o corpo respira). Sem nó "Arma": os marcadores
"Shield"/"Armor" (Area2D) que _orc_bastion_node_origin lê ficam nas mãos, e o
projétil nasce dali no quadro em que o escudo sai da mão.
ver docs/GAMEDESIGN_torres.md §6
"""
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from monta_torre_orc_elite import (RAIZ, N_IDLE, FPS_IDLE, FPS_ATK, carrega, caixa_comum,
                                   folha, frames_tscn, bloco, sem_tempo_morto)

# Pé do totem: meio grid ACIMA do pé do Ferreiro (2026-09-16: subiu 1 grid,
# "falei errado, desce 16 pixel").
PE = 16.0 - 16.0
# `maos` = centro do escudo na mão, em px a partir do eixo do nó "Orc"
# (ele mediu no Inspector: N1 escudo em (0, 4) com o Orc em (0, -4)).
NIVEIS = {
    1: dict(maos=(0, 8)),
    2: dict(maos=(0, 9)),
    3: dict(maos=(0, 10)),
}
UIDS = {1: ' uid="uid://dg2dpatxgq3l8"', 2: '', 3: ''}


def destino(nivel):
    return os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Orc_MeleeBase_Nivel%d" % nivel)


def cena(nivel):
    sufixo = "" if nivel == 1 else "_Nivel%d" % nivel
    return os.path.join(RAIZ, "scenes/torres/Torre_Orc_MeleeBase%s.tscn" % sufixo)


# Ataques por direção (2026-09-16, pedido dele: "torre com direção"): subpasta
# <pasta>/<dir>/0..8.png vira a animação attack_<dir>. Sem a pasta, só "attack".
DIRECOES = ("up", "left", "right")


def carrega_direcoes(pasta):
    out = {}
    for d in DIRECOES:
        sub = os.path.join(pasta, d)
        if os.path.isdir(sub):
            out[d] = [Image.open(os.path.join(sub, "%d.png" % i)).convert("RGBA") for i in range(N_IDLE)]
    return out


def bloco_alias(nome, origem, n, loop, speed):
    """Animação `nome` apontando pras AtlasTextures de `origem` (mesmos quadros)."""
    q = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%s_%d")\n}' % (origem, i) for i in range(n))
    return '{\n"frames": [%s],\n"loop": %d,\n"name": &"%s",\n"speed": %s\n}' % (q, loop, nome, speed)


def iguala_tela(grupos):
    """Telas diferentes (o v3 anima west/south-west em 64 e south em 60):
    encosta tudo na maior, centrado — o eixo continua no meio."""
    W = max(im.width for g in grupos for im in g)
    H = max(im.height for g in grupos for im in g)
    for g in grupos:
        for i, im in enumerate(g):
            if im.size != (W, H):
                novo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                novo.paste(im, ((W - im.width) // 2, (H - im.height) // 2))
                g[i] = novo


# ENVIAR TORRE (2026-09-17): subpastas opcionais transform/ walk/ death/
# (0..8.png). walk é loop; as outras não. O Totem JÁ tem perna, então
# walk_attack* = os MESMOS quadros de attack* (alias, mesmo contato).
MARCHA = {"transform": 0, "walk": 1, "death": 0}


def carrega_marcha(pasta):
    out = {}
    for nome in MARCHA:
        sub = os.path.join(pasta, nome)
        if os.path.isdir(sub):
            out[nome] = [Image.open(os.path.join(sub, "%d.png" % i)).convert("RGBA")
                         for i in range(N_IDLE) if os.path.exists(os.path.join(sub, "%d.png" % i))]
    return out


def cabecalho(nivel, dirs=(), marcha=()):
    L = ['[gd_scene format=3%s]' % UIDS[nivel], '']
    if nivel == 1:
        L += ['[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]',
              '[ext_resource type="PackedScene" uid="uid://dyqa3pe6e6ldn" path="res://scenes/Projectiles/Projectile_Torre_Orc_Armor.tscn" id="10_armorskin"]']
    L += ['[ext_resource type="PackedScene" uid="uid://5t4j2rw2j14" path="res://scenes/Projectiles/Projectile_Torre_Orc_Base1_shield.tscn" id="2_lh68j"]',
          '[ext_resource type="PackedScene" uid="uid://cmht473clfeb" path="res://scenes/Projectiles/Projectile_Torre_Orc_Base2_shield.tscn" id="14_base2shield"]',
          '[ext_resource type="PackedScene" uid="uid://c6ljv336vcijx" path="res://scenes/Projectiles/Projectile_Torre_Orc_Base3_shield.tscn" id="15_base3shield"]',
          '[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Orc_MeleeBase_Nivel%d/v3_idle.png" id="2_idle"]' % nivel,
          '[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Orc_MeleeBase_Nivel%d/v3_attack.png" id="3_atk"]' % nivel]
    for d in dirs:
        L += ['[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Orc_MeleeBase_Nivel%d/v3_attack_%s.png" id="3_atk_%s"]' % (nivel, d, d)]
    for m in marcha:
        L += ['[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Orc_MeleeBase_Nivel%d/v3_%s.png" id="4_%s"]' % (nivel, m, m)]
    L += ['',
          '[sub_resource type="CircleShape2D" id="CircleShape2D_q1ivv"]', '']
    return L


def monta(pasta, nivel=1):
    t = NIVEIS[nivel]
    ims = carrega(pasta)
    ims = ims[:N_IDLE] + sem_tempo_morto(ims[N_IDLE:])
    n_atk = len(ims) - N_IDLE
    dir_ims = {d: sem_tempo_morto(v) for d, v in carrega_direcoes(pasta).items()}
    marcha_ims = carrega_marcha(pasta)
    iguala_tela([ims] + list(dir_ims.values()) + list(marcha_ims.values()))
    # caixa comum de TUDO (idle + ataque + direções): o corpo não pode pular
    # de lado quando troca de animação.
    caixa = caixa_comum(ims + [f for v in dir_ims.values() for f in v] + [f for v in marcha_ims.values() for f in v])
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    os.makedirs(destino(nivel), exist_ok=True)
    folha(ims[:N_IDLE], caixa).save(os.path.join(destino(nivel), "v3_idle.png"))
    folha(ims[N_IDLE:], caixa).save(os.path.join(destino(nivel), "v3_attack.png"))
    for d, v in dir_ims.items():
        folha(v, caixa).save(os.path.join(destino(nivel), "v3_attack_%s.png" % d))
    for m, v in marcha_ims.items():
        folha(v, caixa).save(os.path.join(destino(nivel), "v3_%s.png" % m))
    eixo = ims[0].width / 2.0
    x = int(round(eixo - (caixa[0] + W / 2.0)))
    y = int(round(PE - H / 2.0))
    print("caixa comum %dx%d (recorte %s)  Orc em (%s, %s)" % (W, H, caixa, x, y))
    # centro das mãos em coordenadas do nível
    mx, my = x + t["maos"][0], y + t["maos"][1]

    L = cabecalho(nivel, dir_ims.keys(), marcha_ims.keys())
    L += frames_tscn("default", "2_idle", N_IDLE, W, H)
    L += frames_tscn("attack", "3_atk", n_atk, W, H)
    # walk_attack* reusa as MESMAS AtlasTextures do attack* (a perna já está lá).
    blocos = [bloco("attack", n_atk, 0, FPS_ATK), bloco_alias("walk_attack", "attack", n_atk, 0, FPS_ATK)]
    for d, v in dir_ims.items():
        L += frames_tscn("attack_" + d, "3_atk_" + d, len(v), W, H)
        blocos.append(bloco("attack_" + d, len(v), 0, FPS_ATK))
        blocos.append(bloco_alias("walk_attack_" + d, "attack_" + d, len(v), 0, FPS_ATK))
    for m, v in marcha_ims.items():
        L += frames_tscn(m, "4_" + m, len(v), W, H)
        blocos.append(bloco(m, len(v), MARCHA[m], FPS_ATK if m != "walk" else FPS_IDLE * 1.5))
    blocos.append(bloco("default", N_IDLE, 1, FPS_IDLE))
    L += ['[sub_resource type="SpriteFrames" id="SF"]',
          'animations = [%s]' % ", ".join(blocos), '']
    if nivel == 1:
        L += ['[node name="TorreOrcMeleeBase" type="Node2D"]',
              'z_index = 1', 'script = ExtResource("1")',
              'tower_audio_id = "OrcMeleeBase"',
              'level_1_projectile_scene = ExtResource("2_lh68j")',
              'level_2_projectile_scene = ExtResource("14_base2shield")',
              'level_3_projectile_scene = ExtResource("15_base3shield")',
              'level_3_projectile_scene_2 = ExtResource("15_base3shield")',
              'support_projectile_scene = ExtResource("10_armorskin")',
              'support_projectile_scene_level_1 = ExtResource("10_armorskin")',
              'support_projectile_scene_level_2 = ExtResource("10_armorskin")',
              'support_projectile_scene_level_3 = ExtResource("10_armorskin")', '',
              '[node name="torre1" type="Node2D" parent="."]', '',
              '[node name="Nivel1" type="Node2D" parent="torre1"]', '']
        pai = "torre1/Nivel1"
    else:
        L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '']
        pai = "."
    L += ['[node name="Orc" type="AnimatedSprite2D" parent="%s"]' % pai,
          'position = Vector2(%s, %s)' % (x, y),
          'sprite_frames = SubResource("SF")',
          'autoplay = "default"', '']
    for marcador in ("Shield", "Armor"):
        L += ['[node name="%s" type="Area2D" parent="%s"]' % (marcador, pai),
              'position = Vector2(%d, %d)' % (mx, my),
              'scale = Vector2(0.64, 0.64)', '',
              '[node name="CollisionShape2D" type="CollisionShape2D" parent="%s/%s"]' % (pai, marcador),
              'shape = SubResource("CircleShape2D_q1ivv")', '']
    open(cena(nivel), "w").write("\n".join(L))
    print("->", cena(nivel).replace(RAIZ + "/", ""))


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        raise SystemExit(__doc__)
    monta(sys.argv[1], int(sys.argv[2]) if len(sys.argv) == 3 else 1)
