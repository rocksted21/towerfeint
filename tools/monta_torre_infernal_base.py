#!/usr/bin/env python3
"""Monta uma SKIN da Torre_Infernal_MeleeBase (torre-personagem com braços e
chicote, PixelLab character v3 de 2026-09-16) a partir dos quadros já em 16
cores: 0..17.png (9 idle + 9 ataque sul) + subpastas up/ left/ right/.

    python3 tools/monta_torre_infernal_base.py <pasta_red16> <nivel> <skin>

Sai em scenes/torres/skins/infernal/base/<skin>/: Nivel<N>.tscn (root =
Nivel<N>) + arte/Nivel<N>/v3_*.png. Sem Projetil_NivelN: o chicote da base
Infernal é desenhado em código (scripts/effects/demon_tail_leash.gd), que toca
`attack` no corpo e volta pro `idle` — por isso os nomes aqui são idle/attack
(e não default/attack como no Caixão). Ver scenes/torres/skins/README.md.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from monta_torre_orc_elite import RAIZ, N_IDLE, FPS_IDLE, FPS_ATK, caixa_comum, folha, frames_tscn, bloco, sem_tempo_morto
from monta_torre_vamp_base import DIRECOES, carrega, carrega_direcoes, iguala_tela

# Pé em y = 0 do NivelN, eixo em x = 0 — o mesmo das skins do Caixão/Pote.
PE = 0.0
# Tiro1 (origem do chicote) em fração da altura da caixa, a partir do pé.
# Ajuste fino no Inspector.
TIRO_ALTURA = 0.45


def monta(pasta, nivel, skin):
    base = os.path.join(RAIZ, "scenes/torres/skins/infernal/base", skin)
    arte = os.path.join(base, "arte/Nivel%d" % nivel)
    arte_res = "res://" + os.path.relpath(arte, RAIZ)
    ims = carrega(pasta)
    dirs = carrega_direcoes(pasta)
    iguala_tela([ims] + list(dirs.values()))
    grupos = {"idle": ims[:N_IDLE], "attack": sem_tempo_morto(ims[N_IDLE:2 * N_IDLE])}
    for d in DIRECOES:
        if d in dirs:
            grupos["attack_" + d] = sem_tempo_morto(dirs[d])
    caixa = caixa_comum(ims + sum(dirs.values(), []))
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    os.makedirs(arte, exist_ok=True)
    for a, q in grupos.items():
        folha(q, caixa).save(os.path.join(arte, "v3_%s.png" % a))
    x = int(round(ims[0].width / 2.0 - (caixa[0] + W / 2.0)))
    # pé = fundo do idle (não da caixa comum: o chicote do ataque desce abaixo do pé)
    pe_idle = max(im.getbbox()[3] for im in grupos["idle"]) - caixa[1]
    y = int(round(PE - pe_idle + H / 2.0))
    print("%s N%d: caixa %dx%d, Sprite em (%d, %d), anims %s" % (skin, nivel, W, H, x, y,
          {a: len(q) for a, q in grupos.items()}))

    L = ['[gd_scene format=3]', '',
         '[ext_resource type="Script" uid="uid://ds65xq2scdka4" path="res://scripts/effects/demon_tail_leash.gd" id="rabo"]',
         '[ext_resource type="Resource" path="res://tuning/demon_tail_leash.tres" id="rabo_tuning"]']
    for a in grupos:
        L.append('[ext_resource type="Texture2D" path="%s/v3_%s.png" id="tex_%s"]' % (arte_res, a, a))
    L += ['', '[sub_resource type="CircleShape2D" id="CircleShape2D_tiro"]', '']
    blocos = []
    for a, q in grupos.items():
        L += frames_tscn(a, "tex_" + a, len(q), W, H)
        blocos.append(bloco(a, len(q), 1 if a == "idle" else 0, FPS_IDLE if a == "idle" else FPS_ATK))
    L += ['[sub_resource type="SpriteFrames" id="SF"]', 'animations = [%s]' % ", ".join(blocos), '',
          '[node name="Nivel%d" type="Node2D"]' % nivel, '',
          '[node name="torre" type="Node2D" parent="."]', '',
          '[node name="Sprite" type="AnimatedSprite2D" parent="torre"]',
          'position = Vector2(%d, %d)' % (x, y),
          'sprite_frames = SubResource("SF")',
          'animation = &"idle"', 'autoplay = "idle"', '',
          '[node name="Tiro1" type="Area2D" parent="."]',
          'position = Vector2(0, %d)' % -int(round(pe_idle * TIRO_ALTURA)), '',
          '[node name="CollisionShape2D" type="CollisionShape2D" parent="Tiro1"]',
          'shape = SubResource("CircleShape2D_tiro")', '',
          '[node name="AtaqueProprio" type="Node2D" parent="Tiro1"]',
          'script = ExtResource("rabo")', 'tuning = ExtResource("rabo_tuning")',
          'visual_sprite_path = NodePath("../../torre/Sprite")', '']
    destino = os.path.join(base, "Nivel%d.tscn" % nivel)
    open(destino, "w").write("\n".join(L))
    print("->", destino.replace(RAIZ + "/", ""))


if __name__ == "__main__":
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    monta(sys.argv[1], int(sys.argv[2]), sys.argv[3])
