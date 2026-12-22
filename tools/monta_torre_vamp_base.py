#!/usr/bin/env python3
"""Monta a Torre_Vampire_MeleeBase (o Caixão do Vampiro, PixelLab character v3
"Vamp Base C" de 2026-09-16) a partir dos quadros já reduzidos a 16 cores:
9 de idle + 9 de ataque (tampa abre, morcegos saem) e, no nível 3, mais 9 de
um SEGUNDO ataque (mãos "VAI!") — os dois se intercalam a cada tiro.

    python3 tools/monta_torre_vamp_base.py <pasta_com_00..NN.png> [nivel] [skin]

Com [skin] (ex.: caixao_b) tudo vai pra pasta fechada da skin,
scenes/torres/skins/vampire/base/<skin>/ — Nivel<N>.tscn (root = Nivel<N> nos
TRÊS níveis), Projetil_Nivel<N>.tscn (cópia do morcego apontando pra arte da
skin) e arte/Nivel<N>/*.png. Ver scenes/torres/skins/README.md.

Mesmo desenho do Totem do Orc (tools/monta_torre_orc_base.py): recorte comum,
pé em y = 16, nó "Caixao" com default/attack[/attack_b]. Sem nó "Arma" — o
morcego é projétil puro e nasce no marcador "Tiro1" (a boca do caixão) no
quadro de contato (tuning/vampire_coffin_tuning.tres).
ver docs/GAMEDESIGN_torres.md §6
"""
import os
import sys
import glob
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from monta_torre_orc_elite import (RAIZ, N_IDLE, FPS_IDLE, FPS_ATK, caixa_comum,
                                   folha, frames_tscn, bloco, sem_tempo_morto)

# Pé do caixão em torre1/NivelN: 16 px ABAIXO do totem do Orc (PE -16) —
# pedido dele em 2026-09-16, "ficaram muito lá pra cima".
PE = 0.0

# `boca` = de onde o morcego sai, em px a partir do eixo do nó "Caixao"
# (o meio da tampa aberta, um pouco acima do centro). Ajuste fino no Inspector.
NIVEIS = {
    1: dict(boca=(0, -4)),
    2: dict(boca=(0, -5)),
    3: dict(boca=(0, -6)),
}
UIDS = {1: ' uid="uid://cj8ko6ivwhh3"', 2: '', 3: ''}
MORCEGO = "res://scenes/Projectiles/Projectile_Torre_Vampire_Morcego.tscn"
MORCEGO_PNG = os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Vampire_MeleeBase_Morcego/morcego.png")
SKIN = ""   # vazio = padrão (cena principal); "caixao_b" = pasta da skin


def pasta_skin():
    return os.path.join(RAIZ, "scenes/torres/skins/vampire/base/%s" % SKIN)


def destino(nivel):
    if SKIN:
        return os.path.join(pasta_skin(), "arte/Nivel%d" % nivel)
    return os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Vampire_MeleeBase_Nivel%d" % nivel)


def destino_res(nivel):
    return "res://" + os.path.relpath(destino(nivel), RAIZ)


def cena(nivel):
    if SKIN:
        return os.path.join(pasta_skin(), "Nivel%d.tscn" % nivel)
    sufixo = "" if nivel == 1 else "_Nivel%d" % nivel
    return os.path.join(RAIZ, "scenes/torres/Torre_Vampire_MeleeBase%s.tscn" % sufixo)


def projetil_skin(nivel):
    """Projetil_NivelN.tscn da skin: o mesmo morcego, com a folha copiada pra arte/."""
    import shutil
    os.makedirs(destino(nivel), exist_ok=True)
    shutil.copy(MORCEGO_PNG, os.path.join(destino(nivel), "morcego.png"))
    src = open(os.path.join(RAIZ, MORCEGO[len("res://"):])).read()
    src = src.replace("res://tilesets/torres_recorte/Torre_Vampire_MeleeBase_Morcego/morcego.png",
                      destino_res(nivel) + "/morcego.png")
    open(os.path.join(pasta_skin(), "Projetil_Nivel%d.tscn" % nivel), "w").write(src)


def carrega(pasta):
    fs = sorted(glob.glob(os.path.join(pasta, "*.png")),
                key=lambda f: int(os.path.basename(f)[:-4]))
    return [Image.open(f).convert("RGBA") for f in fs]


# SENTIDO (docs/GAMEDESIGN_torres.md §9): subpastas up/ left/ right/ com os
# quadros do ataque virado (0..8.png, 16 cores). right/ pode faltar — sai do
# left/ espelhado (o v3 gera south + north + west; a 4ª é espelho).
DIRECOES = ("up", "left", "right")


def carrega_direcoes(pasta):
    out = {}
    for d in DIRECOES:
        sub = os.path.join(pasta, d)
        if os.path.isdir(sub):
            out[d] = carrega(sub)
    if "left" in out and "right" not in out:
        out["right"] = [im.transpose(Image.FLIP_LEFT_RIGHT) for im in out["left"]]
    return out


def iguala_tela(grupos):
    """Telas diferentes entre animações: encosta tudo na maior. Largura
    centrada; altura ANCORADA NO TOPO — as telas da marcha (ENVIAR TORRE) são
    as mesmas do idle com espaço extra EMBAIXO pras pernas, então o corpo
    fica no mesmo pixel."""
    W = max(im.width for g in grupos for im in g)
    H = max(im.height for g in grupos for im in g)
    for g in grupos:
        for i, im in enumerate(g):
            if im.size != (W, H):
                novo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                novo.paste(im, ((W - im.width) // 2, 0))
                g[i] = novo


# ENVIAR TORRE (2026-09-17): subpastas de marcha ao lado do idle/ataque.
# walk_attack_right sai do walk_attack_left espelhado, como attack_right.
MARCHA = {"transform": (0, 8.0), "walk": (1, 10.0), "death": (0, 8.0)}   # nome: (loop, fps)


def carrega_marcha(pasta):
    out = {}
    for nome in list(MARCHA) + ["walk_attack", "walk_attack_b", "walk_attack_up", "walk_attack_left", "walk_attack_right"]:
        sub = os.path.join(pasta, nome)
        if os.path.isdir(sub):
            out[nome] = carrega(sub)
    if "walk_attack_left" in out and "walk_attack_right" not in out:
        out["walk_attack_right"] = [im.transpose(Image.FLIP_LEFT_RIGHT) for im in out["walk_attack_left"]]
    return out


def cabecalho(nivel, anims):
    L = ['[gd_scene format=3%s]' % (UIDS[nivel] if not SKIN else ''), '']
    if nivel == 1 and not SKIN:
        L += ['[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]',
              '[ext_resource type="PackedScene" path="%s" id="2_morcego"]' % MORCEGO]
    for a in anims:
        L.append('[ext_resource type="Texture2D" path="%s/v3_%s.png" id="tex_%s"]' % (destino_res(nivel), a, a))
    L += ['', '[sub_resource type="CircleShape2D" id="CircleShape2D_q1ivv"]', '']
    return L


def monta(pasta, nivel=1):
    t = NIVEIS[nivel]
    ims = carrega(pasta)
    dirs = carrega_direcoes(pasta)
    marcha = carrega_marcha(pasta)
    iguala_tela([ims] + list(dirs.values()) + list(marcha.values()))
    grupos = {"idle": ims[:N_IDLE]}
    resto = ims[N_IDLE:]
    grupos["attack"] = sem_tempo_morto(resto[:N_IDLE])
    if len(resto) > N_IDLE:
        grupos["attack_b"] = sem_tempo_morto(resto[N_IDLE:2 * N_IDLE])
    for d in DIRECOES:
        if d in dirs:
            print("  attack_%s:" % d, end="")
            grupos["attack_" + d] = sem_tempo_morto(dirs[d])
    for nome, q in marcha.items():
        grupos[nome] = sem_tempo_morto(q) if nome.startswith("walk_attack") else q
    # caixa comum de TUDO (idle + direções + marcha): o corpo não pula de lado
    # ao trocar de animação.
    todos = ims + sum(dirs.values(), []) + sum(marcha.values(), [])
    caixa = caixa_comum(todos)
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    os.makedirs(destino(nivel), exist_ok=True)
    for a, q in grupos.items():
        folha(q, caixa).save(os.path.join(destino(nivel), "v3_%s.png" % a))
    eixo = ims[0].width / 2.0
    x = int(round(eixo - (caixa[0] + W / 2.0)))
    # O PÉ é o chão do IDLE (a torre parada), não o fundo da caixa: com a
    # marcha, a caixa cresce pra baixo (pernas) e o corpo tem que continuar
    # no mesmo pixel — a perna desce ABAIXO do chão da torre.
    pe_row = max(im.getbbox()[3] for im in ims[:N_IDLE]) + 1 - caixa[1]   # +1 = a margem da caixa, igual antes
    y = int(round(PE + H / 2.0 - pe_row))
    print("caixa comum %dx%d (recorte %s)  Caixao em (%s, %s)" % (W, H, caixa, x, y))
    bx, by = x + t["boca"][0], y + t["boca"][1]

    anims = list(grupos.keys())
    L = cabecalho(nivel, anims)
    blocos = []
    for a, q in grupos.items():
        nome = "default" if a == "idle" else a
        L += frames_tscn(nome, "tex_" + a, len(q), W, H)
        loop, fps = MARCHA.get(a, (1 if a == "idle" else 0, FPS_IDLE if a == "idle" else FPS_ATK))
        blocos.append(bloco(nome, len(q), loop, fps))
    L += ['[sub_resource type="SpriteFrames" id="SF"]',
          'animations = [%s]' % ", ".join(blocos), '']
    if nivel == 1 and not SKIN:
        L += ['[node name="TorreVampireMeleeBase" type="Node2D"]',
              'z_index = 1', 'script = ExtResource("1")',
              'tower_audio_id = "VampireMeleeBase"',
              'level_1_projectile_scene = ExtResource("2_morcego")',
              'level_2_projectile_scene = ExtResource("2_morcego")',
              'level_3_projectile_scene = ExtResource("2_morcego")', '',
              '[node name="torre1" type="Node2D" parent="."]', '',
              '[node name="Nivel1" type="Node2D" parent="torre1"]', '']
        pai = "torre1/Nivel1"
    else:
        L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '']
        pai = "."
    L += ['[node name="Caixao" type="AnimatedSprite2D" parent="%s"]' % pai,
          'position = Vector2(%s, %s)' % (x, y),
          'sprite_frames = SubResource("SF")',
          'autoplay = "default"', '',
          '[node name="Tiro1" type="Area2D" parent="%s"]' % pai,
          'position = Vector2(%d, %d)' % (bx, by),
          'scale = Vector2(0.64, 0.64)', '',
          '[node name="CollisionShape2D" type="CollisionShape2D" parent="%s/Tiro1"]' % pai,
          'shape = SubResource("CircleShape2D_q1ivv")', '']
    open(cena(nivel), "w").write("\n".join(L))
    print("->", cena(nivel).replace(RAIZ + "/", ""))
    if SKIN:
        projetil_skin(nivel)


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3, 4):
        raise SystemExit(__doc__)
    if len(sys.argv) == 4:
        SKIN = sys.argv[3]
    monta(sys.argv[1], int(sys.argv[2]) if len(sys.argv) >= 3 else 1)
