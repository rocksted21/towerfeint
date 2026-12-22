#!/usr/bin/env python3
"""Monta a Torre_Slime_MeleeBase (o Pote do Slime, PixelLab character v3
"Slime Pote C" de 2026-09-16) a partir de 18 quadros já reduzidos a 16 cores
(0..8 idle, 9..17 ataque) + os 9 quadros da CABEÇA voando (o projétil).

    python3 tools/monta_torre_slime_base.py <pasta_red16> <pasta_cabeca> <nivel> [skin]

Com [skin] (ex.: pote_b) tudo vai pra pasta fechada da skin,
scenes/torres/skins/slime/base/<skin>/ — Nivel<N>.tscn (root = Nivel<N>, nos
TRÊS níveis), Projetil_Nivel<N>.tscn e arte/Nivel<N>/*.png. A cena principal
(padrão) não muda; quem troca skin pendura o Nivel<N> da pasta no lugar.

Escreve:
  tilesets/torres_recorte/Torre_Slime_MeleeBase_Nivel<N>/v3_idle.png, v3_attack.png, cabeca.png
  scenes/Projectiles/Projectile_Slime_Cabeca_Nivel<N>.tscn   (a cabeça em voo)
  scenes/torres/Torre_Slime_MeleeBase[.tscn | _Nivel<N>.tscn]

Mesma receita do Ferreiro (tools/monta_torre_orc_elite.py, GAMEDESIGN_torres.md
§6): recorte COMUM, pé em y=16, caixa PAR, poda de quadro parado. A diferença
é que aqui o projétil está DESENHADO no corpo (a cabeça): o "attack" mostra o
pote erguendo a própria cabeça e, a partir do quadro de contato, o pote SEM
cabeça. Não há nó "Arma" pra esconder — o projétil (cabeça animada) nasce no
marcador "Tiro1", posto onde a cabeça senta no idle. O quadro de contato
(primeiro quadro sem verde no topo) é impresso no fim: vai em
tuning/slime_head_throw_tuning.tres, contact_frame_by_level.

Direções (GAMEDESIGN_torres.md §9): subpastas <pasta_red16>/up|left|right/0..8.png
viram attack_up/left/right, com a MESMA caixa comum do idle. O contato de cada
uma também é impresso: vai em contact_frame_by_anim ("attack_up@N").
"""
import os
import sys
from PIL import Image, ImageChops

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from monta_torre_orc_base import carrega_direcoes, iguala_tela, carrega_marcha, bloco_alias, MARCHA

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Pé em y = 0 (o Ferreiro usa 16): em campo o Pote nascia baixo demais
# (2026-09-16, dois testes dele: 'sobe 32' e depois 'desce 16'). É o mesmo
# pé da cena antiga do tonel (Nivel1 em -16 + 15.5). Move Slime + Tiro1.
PE = 0.0
N_IDLE, N_ATK = 9, 9
FPS_IDLE, FPS_ATK = 6.0, 12.0
ATK_MIN_DIFF_PX = 120
# Quadro do ataque tirado à mão, por nível: no N3 o v3 DESENHOU a cabeça
# estatelando na frente do pote no quadro 6 — briga com o projétil de verdade.
DROP_ATK = {("", 3): [6], ("tonel_b", 3): [6, 7]}   # chave (skin, nível)
# Quadros em que a cabeça sai pelo TOPO da tela e deixa um pedaço verde
# cortado (Pote B, o pulo): apaga todo verde acima do pote nesses quadros.
# Mesmo que DROP_ATK, mas pras direções: chave (skin, nível, "up"|"left"|"right").
DROP_DIR = {("tonel_b", 1, "up"): [6], ("tonel_b", 2, "up"): [6], ("tonel_b", 3, "up"): [6]}
LIMPA_TOPO = {("pote_b", 1): [8], ("pote_b", 2): [8], ("pote_b", 3): [8]}
# Mesmo pras direções (chave skin, nível, dir): o Pote B de costas/de lado
# deixa a cabeça PAIRANDO fora do pote nos últimos quadros — apaga o verde
# fora do pote (acima do topo e fora do vão horizontal dele).
LIMPA_DIR = {("pote_b", 1, "up"): [7]}
# De costas a cabeça do Pote B fica PAIRANDO em cima do pote até o fim: nesses
# quadros apaga TODO o verde (de costas os braços mal aparecem) — sobra o pote.
LIMPA_CABECA_DIR = {("pote_b", 2, "up"): [6, 7, 8]}
# Idem pro ataque sul (o topo do pote do N2 é alto: a cabeça paira NA ALTURA
# do aro, e LIMPA_TOPO não pega).
LIMPA_CABECA_ATK = {("pote_b", 2): [8]}

CENA_UID = {1: ' uid="uid://c0y1da4l1gdfv"', 2: ' uid="uid://dw0ty0agk3lgy"', 3: ' uid="uid://dd375foudfg28"'}


SKIN = ""   # vazio = padrão (cena principal); "pote_b" = pasta da skin


def pasta_skin():
    return os.path.join(RAIZ, "scenes/torres/skins/slime/base/%s" % SKIN)


def destino(nivel):
    if SKIN:
        return os.path.join(pasta_skin(), "arte/Nivel%d" % nivel)
    return os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Slime_MeleeBase_Nivel%d" % nivel)


def destino_res(nivel):
    return "res://" + os.path.relpath(destino(nivel), RAIZ)


def cena(nivel):
    if SKIN:
        return os.path.join(pasta_skin(), "Nivel%d.tscn" % nivel)
    sufixo = "" if nivel == 1 else "_Nivel%d" % nivel
    return os.path.join(RAIZ, "scenes/torres/Torre_Slime_MeleeBase%s.tscn" % sufixo)


def cena_projetil(nivel):
    if SKIN:
        return os.path.join(pasta_skin(), "Projetil_Nivel%d.tscn" % nivel)
    return os.path.join(RAIZ, "scenes/Projectiles/Projectile_Slime_Cabeca_Nivel%d.tscn" % nivel)


def carrega(pasta, n):
    return [Image.open(os.path.join(pasta, "%d.png" % i)).convert("RGBA") for i in range(n)]


def caixa_comum(ims):
    bbs = [b for b in (im.getbbox() for im in ims) if b]
    x0 = min(b[0] for b in bbs) - 1
    y0 = min(b[1] for b in bbs) - 1
    x1 = max(b[2] for b in bbs) + 1
    y1 = max(b[3] for b in bbs) + 1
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
    q = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%s_%d")\n}' % (anim, i) for i in range(n))
    return '{\n"frames": [%s],\n"loop": %d,\n"name": &"%s",\n"speed": %s\n}' % (q, loop, anim, speed)


def verde(p):
    return p[3] > 0 and p[1] > p[0] + 20


def verde_no_topo(im, ate_y):
    px = im.load()
    return sum(1 for y in range(ate_y) for x in range(im.width) if verde(px[x, y]))


def limpa_topo(im):
    """Apaga o verde acima da primeira linha que tem pixel NÃO verde (o pote)."""
    px = im.load()
    # pote = opaco, não verde e não contorno escuro (o pedaço solto também tem contorno)
    pote = lambda p: p[3] and not verde(p) and sum(p[:3]) > 90
    topo_pote = next((y for y in range(im.height) if any(pote(px[x, y]) for x in range(im.width))), 0)
    for y in range(topo_pote):
        for x in range(im.width):
            if px[x, y][3]:
                px[x, y] = (0, 0, 0, 0)
    return im


def limpa_fora_do_pote(im):
    """Apaga verde acima do pote E fora do vão horizontal dele (cabeça pairando de lado)."""
    limpa_topo(im)
    px = im.load()
    pote = lambda p: p[3] and not verde(p) and sum(p[:3]) > 90
    xs = [x for y in range(im.height) for x in range(im.width) if pote(px[x, y])]
    if not xs:
        return im
    x0, x1 = min(xs), max(xs)
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3] and (x < x0 or x > x1):
                px[x, y] = (0, 0, 0, 0)
    return im


def limpa_cabeca(im):
    """Apaga a CABEÇA: o componente conexo de VERDE que contém o pixel verde
    mais alto, mais o contorno escuro colado nele; depois refaz o contorno do
    pote onde ficou buraco. Os braços (verde separado) ficam."""
    px = im.load()
    W, H = im.size
    VIZ8 = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]
    topo = next(((x, y) for y in range(H) for x in range(W) if verde(px[x, y])), None)
    if topo is None:
        return im
    fila, comp = [topo], {topo}
    while fila:
        x, y = fila.pop()
        for dx, dy in VIZ8:
            nx, ny = x + dx, y + dy
            if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in comp and verde(px[nx, ny]):
                comp.add((nx, ny))
                fila.append((nx, ny))
    # contorno escuro colado na cabeça (pode ter 2px, então cresce 2 vezes)
    borda = set()
    frente = set(comp)
    for _ in range(2):
        nova = set()
        for x, y in frente:
            for dx, dy in VIZ8:
                nx, ny = x + dx, y + dy
                if 0 <= nx < W and 0 <= ny < H and (nx, ny) not in comp and (nx, ny) not in borda \
                        and px[nx, ny][3] and sum(px[nx, ny][:3]) <= 110:
                    nova.add((nx, ny))
        borda |= nova
        frente = nova
    for x, y in comp | borda:
        px[x, y] = (0, 0, 0, 0)
    # refaz o contorno do pote onde a cabeça encostava
    pote = lambda p: p[3] and not verde(p) and sum(p[:3]) > 90
    for y in range(H):
        for x in range(W):
            if pote(px[x, y]):
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < W and 0 <= ny < H and px[nx, ny][3] == 0 and (nx, ny) in borda:
                        px[nx, ny] = (24, 20, 20, 255)
    return im


def sem_tempo_morto(atk):
    fora = []
    for i in range(1, len(atk)):
        diff = ImageChops.difference(atk[i], atk[i - 1])
        n = sum(1 for p in diff.getdata() if p != (0, 0, 0, 0))
        if n < ATK_MIN_DIFF_PX:
            fora.append(i)
    if fora:
        print("  ataque: quadros parados removidos", fora)
    return [im for i, im in enumerate(atk) if i not in fora]


def centro_da_cabeca(idle0):
    """Centro do blob verde mais alto do idle (a cabeça), em coordenadas da tela."""
    px = idle0.load()
    linhas = [y for y in range(idle0.height) if any(verde(px[x, y]) for x in range(idle0.width))]
    topo = linhas[0]
    # a cabeça termina onde o verde afina (a gosma escorrendo pelo pote no
    # N3 é contínua — sem este corte o "centro" caía no meio do pote)
    fim, maior = topo, 0
    while fim < idle0.height:
        largura = sum(1 for x in range(idle0.width) if verde(px[x, fim]))
        if largura == 0 or (maior >= 6 and largura < maior * 0.5):
            break
        maior = max(maior, largura)
        fim += 1
    xs = [x for y in range(topo, fim) for x in range(idle0.width) if verde(px[x, y])]
    return (sum(xs) / len(xs), (topo + fim) / 2.0)


def escreve_projetil(nivel, cabeca, W, H, n):
    L = ['[gd_scene format=3]', '',
         '[ext_resource type="Script" uid="uid://5cjqrq4vg0oa" path="res://scenes/Projectiles/projectile_slime.gd" id="0_script"]',
         '[ext_resource type="Texture2D" path="%s/cabeca.png" id="1_cabeca"]' % destino_res(nivel),
         '[ext_resource type="Texture2D" uid="uid://cjvlp82q17np4" path="res://FX/kenney_particle_pack/dirt_02.png" id="2_drop"]', '',
         '[sub_resource type="Gradient" id="Gradient_pingo"]',
         'offsets = PackedFloat32Array(0.0, 1.0)',
         'colors = PackedColorArray(0.14901961, 0.38039216, 0.16862746, 1, 0.14901961, 0.38039216, 0.16862746, 0)', '']
    L += frames_tscn("voo", "1_cabeca", n, W, H)
    L += ['[sub_resource type="SpriteFrames" id="SF"]',
          'animations = [%s]' % bloco("voo", n, 1, 12.0), '',
          '[node name="ProjectileSlimeCabeca" type="Node2D"]',
          'z_index = 1', 'script = ExtResource("0_script")',
          'impact_tint = Color(0.35, 0.75, 0.36, 0.9)', 'impact_scale = 1.1', '',
          '[node name="Cabeca" type="AnimatedSprite2D" parent="."]',
          'sprite_frames = SubResource("SF")', 'autoplay = "voo"', '',
          '[node name="Pingos" type="CPUParticles2D" parent="."]',
          'amount = 6', 'texture = ExtResource("2_drop")', 'lifetime = 0.45',
          'direction = Vector2(-1, 0)', 'spread = 25.0', 'gravity = Vector2(0, 130)',
          'initial_velocity_min = 15.0', 'initial_velocity_max = 40.0',
          'scale_amount_min = 0.01', 'scale_amount_max = 0.03',
          'color = Color(0.15, 0.38, 0.17, 0.75)', 'color_ramp = SubResource("Gradient_pingo")', '']
    open(cena_projetil(nivel), "w").write("\n".join(L))
    print("->", cena_projetil(nivel).replace(RAIZ + "/", ""))


def monta(pasta, pasta_cabeca, nivel):
    ims = carrega(pasta, N_IDLE + N_ATK)
    atk = [im for i, im in enumerate(ims[N_IDLE:]) if i not in DROP_ATK.get((SKIN, nivel), [])]
    for i in LIMPA_TOPO.get((SKIN, nivel), []):
        if i < len(atk):
            limpa_topo(atk[i])
    for i in LIMPA_CABECA_ATK.get((SKIN, nivel), []):
        if i < len(atk):
            limpa_cabeca(atk[i])
    atk = sem_tempo_morto(atk)
    ims = ims[:N_IDLE] + atk
    n_atk = len(atk)
    dir_ims = {}
    for d, v in carrega_direcoes(pasta).items():
        for i in LIMPA_DIR.get((SKIN, nivel, d), []):
            if i < len(v):
                limpa_fora_do_pote(v[i])
        for i in LIMPA_CABECA_DIR.get((SKIN, nivel, d), []):
            if i < len(v):
                limpa_cabeca(v[i])
        dir_ims[d] = sem_tempo_morto([im for i, im in enumerate(v) if i not in DROP_DIR.get((SKIN, nivel, d), [])])
    iguala_tela([ims] + list(dir_ims.values()))
    atk = ims[N_IDLE:]
    # ENVIAR TORRE (GAMEDESIGN_torres §? / towers__tower_march.md): subpastas
    # transform/ walk/ death/ viram as animações da marcha; walk_attack* são
    # ALIAS de attack* (o Pote já tem pés — mesmo contato, mesmo Tiro1).
    marcha_ims = carrega_marcha(pasta)
    iguala_tela([ims] + list(dir_ims.values()) + list(marcha_ims.values()))
    caixa = caixa_comum(ims + [f for v in dir_ims.values() for f in v] + [f for v in marcha_ims.values() for f in v])
    W, H = caixa[2] - caixa[0], caixa[3] - caixa[1]
    os.makedirs(destino(nivel), exist_ok=True)
    folha(ims[:N_IDLE], caixa).save(os.path.join(destino(nivel), "v3_idle.png"))
    folha(atk, caixa).save(os.path.join(destino(nivel), "v3_attack.png"))
    for d, v in dir_ims.items():
        folha(v, caixa).save(os.path.join(destino(nivel), "v3_attack_%s.png" % d))
    for m, v in marcha_ims.items():
        folha(v, caixa).save(os.path.join(destino(nivel), "v3_%s.png" % m))
    eixo = ims[0].width / 2.0
    x = int(round(eixo - (caixa[0] + W / 2.0)))
    y = int(round(PE - H / 2.0))
    # Quadro de contato = primeiro quadro do ataque com o topo sem verde
    # (a cabeça já foi). Medido na metade de cima da tela.
    # (< 16 px de verde = só respingo/crista no aro, a cabeça já foi)
    contato = next((i for i, im in enumerate(atk) if verde_no_topo(im, ims[0].height // 2 - 4) < 16), n_atk - 1)
    for d, v in dir_ims.items():
        c = next((i for i, im in enumerate(v) if verde_no_topo(im, ims[0].height // 2 - 4) < 16), len(v) - 1)
        print("  attack_%s: %d quadros, CONTATO quadro %d (conferir na arte)" % (d, len(v), c))
    cx, cy = centro_da_cabeca(ims[0])
    tiro = (int(round(cx - eixo)), int(round(y + (cy - caixa[1]) - H / 2.0)))
    print("caixa comum %dx%d (recorte %s)  Slime em (%s, %s)  Tiro1 em %s  CONTATO quadro %d" % (W, H, caixa, x, y, tiro, contato))

    # a cabeça em voo
    cab = carrega(pasta_cabeca, 9)
    ccx = caixa_comum(cab)
    CW, CH = ccx[2] - ccx[0], ccx[3] - ccx[1]
    folha(cab, ccx).save(os.path.join(destino(nivel), "cabeca.png"))
    escreve_projetil(nivel, cab, CW, CH, len(cab))

    L = ['[gd_scene format=3%s]' % ("" if SKIN else CENA_UID[nivel]), '']
    if nivel == 1 and not SKIN:
        L += ['[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]']
        # nível ainda sem cabeça própria aponta pra do N1 (Godot não abre cena
        # com ext_resource faltando); rodar o N1 de novo depois dos outros.
        for n in (1, 2, 3):
            fonte = n if os.path.exists(cena_projetil(n)) else 1
            L += ['[ext_resource type="PackedScene" path="res://scenes/Projectiles/Projectile_Slime_Cabeca_Nivel%d.tscn" id="proj%d"]' % (fonte, n)]
    L += ['[ext_resource type="Texture2D" path="%s/v3_idle.png" id="2_idle"]' % destino_res(nivel),
          '[ext_resource type="Texture2D" path="%s/v3_attack.png" id="3_atk"]' % destino_res(nivel)]
    for d in dir_ims:
        L += ['[ext_resource type="Texture2D" path="%s/v3_attack_%s.png" id="3_atk_%s"]' % (destino_res(nivel), d, d)]
    for m in marcha_ims:
        L += ['[ext_resource type="Texture2D" path="%s/v3_%s.png" id="4_%s"]' % (destino_res(nivel), m, m)]
    L += ['']
    L += frames_tscn("default", "2_idle", N_IDLE, W, H)
    L += frames_tscn("attack", "3_atk", n_atk, W, H)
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
          'animations = [%s]' % ", ".join(blocos), '',
          '[sub_resource type="CircleShape2D" id="Shape_Tiro"]', 'radius = 2.0', '']
    if nivel == 1 and not SKIN:
        L += ['[node name="TorreSlimeMeleeBase" type="Node2D"]',
              'z_index = 1', 'script = ExtResource("1")',
              'tower_audio_id = "SlimeMeleeBase"',
              'level_1_projectile_scene = ExtResource("proj1")',
              'level_2_projectile_scene = ExtResource("proj2")',
              'level_3_projectile_scene = ExtResource("proj3")', '',
              '[node name="torre1" type="Node2D" parent="."]', '',
              '[node name="Nivel1" type="Node2D" parent="torre1"]', '']
        pai = "torre1/Nivel1"
    else:
        L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '']
        pai = "."
    L += ['[node name="Slime" type="AnimatedSprite2D" parent="%s"]' % pai,
          'position = Vector2(%s, %s)' % (x, y),
          'sprite_frames = SubResource("SF")', 'autoplay = "default"', '',
          '[node name="Tiro1" type="Area2D" parent="%s"]' % pai,
          'visible = false', 'position = Vector2(%d, %d)' % tiro,
          'monitoring = false', 'monitorable = false', '',
          '[node name="CollisionShape2D" type="CollisionShape2D" parent="%s/Tiro1"]' % pai,
          'shape = SubResource("Shape_Tiro")', '']
    open(cena(nivel), "w").write("\n".join(L))
    print("->", cena(nivel).replace(RAIZ + "/", ""))


if __name__ == "__main__":
    if len(sys.argv) not in (4, 5):
        raise SystemExit(__doc__)
    if len(sys.argv) == 5:
        SKIN = sys.argv[4]
    monta(sys.argv[1], sys.argv[2], int(sys.argv[3]))
