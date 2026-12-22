#!/usr/bin/env python3
"""Monta as torres nível 1 dos Religiosos (2026-09-22): CAMPANÁRIO (base),
CONFESSIONÁRIO (elite), PÚLPITO (alcance) e RELICÁRIO (especial).

    python3 tools/monta_torre_religiosos_base.py [MeleeBase|MeleeEspecial|Alcance|Especial ...]

Arte: create_image_pixen 32x56 (1 geração, contorno já suave — torre NÃO
passa pelo amacia_contorno, "as torres do jogo tão com contorno") +
animate_image idle (4 quadros) e ataque (8 quadros, o monge puxa a corda e o
sino balança). Quadros brutos em
tilesets/torres_recorte/Torre_Religiosos_MeleeBase_Nivel1/src/
(idle_0..4.png, attack_0..8.png — o quadro 0 de cada um é a peça parada).

Mesma montagem do Ferreiro (tools/monta_torre_orc_elite.py, seção 6 do
GAMEDESIGN_torres.md): recorte comum, caixa par, pé em y = -16, nó
AnimatedSprite2D "Torre" com "default" (6 fps loop) e "attack" (12 fps).
Sem nó "Arma": o sino fica desenhado e o golpe é a onda do toque (ver
scripts/towers/religiosos_tower.gd). Nível 2/3 com quadros em
..._Nivel<N>/src saem como cena SÓ do nó de nível (TowerLevelArt.ensure_level
pendura em torre1); nível sem quadros simplesmente não é escrito, e a torre
fica sem aquele nível.
"""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import monta_torre_orc_elite as ferreiro  # noqa: E402
from monta_torre_orc_elite import caixa_comum, folha, frames_tscn, bloco, sem_tempo_morto  # noqa: E402

# Peça de 32x48 muda menos pixel por quadro que o Ferreiro de 36; com o piso
# dele (120) o confessionário perdia a volta do cultista pra cabine.
ferreiro.ATK_MIN_DIFF_PX = 40

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PE = -16.0
N_IDLE, N_ATK = 5, 9
FPS_IDLE, FPS_ATK = 6.0, 12.0
SLOTS = ["MeleeBase", "MeleeEspecial", "Alcance", "Especial"]
# Slot -> cena de projétil (ver tools/monta_projeteis_religiosos.py).
PROJETEIS = {"MeleeBase": "Projectile_Religiosos_Sino", "MeleeEspecial": "Projectile_Religiosos_Vela", "Alcance": "Projectile_Religiosos_Luz"}


def pasta(slot, nivel=1):
    return os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Religiosos_%s_Nivel%d" % (slot, nivel))


def carrega(slot, prefixo, n, nivel=1):
    return [Image.open(os.path.join(pasta(slot, nivel), "src", "%s_%d.png" % (prefixo, i))).convert("RGBA") for i in range(n)]


def monta(slot, nivel=1):
    """Nível 1 escreve a cena inteira; 2 e 3 escrevem só o nó do nível, que
    TowerLevelArt.ensure_level pendura em torre1 (seção 6 do
    GAMEDESIGN_torres.md, igual ao Ferreiro do Orc)."""
    sufixo = "" if nivel == 1 else "_Nivel%d" % nivel
    cena = os.path.join(RAIZ, "scenes/torres/Torre_Religiosos_%s%s.tscn" % (slot, sufixo))
    idle = carrega(slot, "idle", N_IDLE, nivel)
    atk = sem_tempo_morto(carrega(slot, "attack", N_ATK, nivel))
    ims = idle + atk
    caixa = caixa_comum(ims)
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    folha(idle, caixa).save(os.path.join(pasta(slot, nivel), "v3_idle.png"))
    folha(atk, caixa).save(os.path.join(pasta(slot, nivel), "v3_attack.png"))
    eixo = ims[0].width / 2.0
    x = int(round(eixo - (caixa[0] + W / 2.0)))
    y = int(round(PE - H / 2.0))
    print("%s N%d: caixa comum %dx%d (recorte %s)  Torre em (%s, %s), ataque %d quadros" % (slot, nivel, W, H, caixa, x, y, len(atk)))

    # Projétil próprio do slot (tools/monta_projeteis_religiosos.py). O
    # campanário não tem: a onda do sino é área, não voa nada.
    proj = PROJETEIS.get(slot, "")
    L = ['[gd_scene format=3]', '']
    if nivel == 1:
        L += ['[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]']
        if proj:
            L += ['[ext_resource type="PackedScene" path="res://scenes/Projectiles/%s.tscn" id="4_proj"]' % proj]
    L += ['[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Religiosos_%s_Nivel%d/v3_idle.png" id="2_idle"]' % (slot, nivel),
          '[ext_resource type="Texture2D" path="res://tilesets/torres_recorte/Torre_Religiosos_%s_Nivel%d/v3_attack.png" id="3_atk"]' % (slot, nivel), '']
    L += frames_tscn("default", "2_idle", N_IDLE, W, H)
    L += frames_tscn("attack", "3_atk", len(atk), W, H)
    L += ['[sub_resource type="SpriteFrames" id="SF"]',
          'animations = [%s, %s]' % (bloco("attack", len(atk), 0, FPS_ATK), bloco("default", N_IDLE, 1, FPS_IDLE)), '']
    if nivel == 1:
        L += ['[node name="TorreReligiosos%s" type="Node2D"]' % slot,
              'z_index = 1', 'script = ExtResource("1")',
              'tower_audio_id = "Religiosos%s"' % slot]
        if proj:
            L += ['level_%d_projectile_scene = ExtResource("4_proj")' % n for n in (1, 2, 3)]
        L += ['',
              '[node name="torre1" type="Node2D" parent="."]', '',
              '[node name="Nivel1" type="Node2D" parent="torre1"]', '']
        pai = "torre1/Nivel1"
    else:
        L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '']
        pai = "."
    L += ['[node name="Torre" type="AnimatedSprite2D" parent="%s"]' % pai,
          'position = Vector2(%s, %s)' % (x, y),
          'sprite_frames = SubResource("SF")',
          'autoplay = "default"', '']
    open(cena, "w").write("\n".join(L))
    print("->", cena.replace(RAIZ + "/", ""))


def main():
    pedidos = sys.argv[1:] or SLOTS
    for slot in pedidos:
        if slot not in SLOTS:
            raise SystemExit("slot desconhecido: %s (%s)" % (slot, ", ".join(SLOTS)))
        for nivel in (1, 2, 3):
            if os.path.isdir(os.path.join(pasta(slot, nivel), "src")):
                monta(slot, nivel)


if __name__ == "__main__":
    main()
