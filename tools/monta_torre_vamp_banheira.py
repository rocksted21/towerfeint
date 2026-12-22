#!/usr/bin/env python3
"""Monta a cena da BANHEIRA DE SANGUE (vampire, "especial") a partir da saida
do PixelLab.

    python3 tools/monta_torre_vamp_banheira.py <pasta_idle> <pasta_attack> [nivel] [skin]

[skin] (ex.: champanhe) escreve a pasta fechada de skin
scenes/torres/skins/vampire/especial/<skin>/ — NivelN.tscn (root = no de
nivel, ate no N1, como manda o README de skins) e arte/NivelN/v3_*.png.
A cor do "sangue" da skin (bacia medida + Medidor) vem de SKINS.

[nivel] 2 ou 3 escreve Torre_Vampire_Banheira_NivelN.tscn (root = no de nivel,
mesma receita do monta_torre_v3.escreve_nivel) e a arte em
tilesets/torres_recorte/Torre_Vampire_Banheira_NivelN. Medidor/Sangue/Tiro1
nascem no no de nivel tambem: _tower_marker_node procura por nivel.

Mesma receita do tools/monta_torre_v3.py (caixa comum pras duas animacoes, pe
preservado, regiao de AtlasTexture por quadro) com tres diferencas:

  - sem projetil e sem tapete: a banheira nao atira, ela bebe (ver
    scripts/towers/vampire_blood_tub.gd);
  - nasce um no "Sangue": e' o ponto pra onde os fios de sangue voam;
  - nasce um no "Medidor" (vampire_blood_tub_meter.gd) com a BACIA ja medida
    no proprio sprite — os pixels vermelhos de dentro da banheira. E' o que
    faz o sangue subir ate a borda em vez de uma barra por cima da arte.

ver docs/notas/towers__vampire_blood_tub.md#cena
"""
import os
import sys
import glob
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR_ARTE = "Torre_Vampire_Banheira_Nivel1"
CENA = "Torre_Vampire_Banheira"
RAIZ_NO = "TorreVampireBanheira"
AUDIO = "VampireEspecial"
# Mesma âncora da especial do Slime: footprint 3x2, o nó cai no meio das 3
# células e o pé no chão da fileira de baixo (ver monta_torre_v3.py).
NIVEL = (32, -40)
PE = 40.0
SKIN_RAIZ = "scenes/torres/skins/vampire/especial"
# Por skin: o que conta como "liquido" na hora de medir a bacia, e as cores
# que o Medidor pinta por cima (corpo, crista).
SKINS = {
    "": dict(liquido=lambda r, g, b: r > 40 and r > g * 2 and r > b * 1.4 and g < 90,
             corpo=None, crista=None),
    # piscininha: sangue igual ao padrao, so muda a piscina.
    "piscininha": dict(liquido=lambda r, g, b: r > 40 and r > g * 2 and r > b * 1.4 and g < 90,
                       corpo=None, crista=None),
    # champanhe: espuma dourada — amarelo/ouro claro.
    "champanhe": dict(liquido=lambda r, g, b: r > 170 and g > 120 and b < 110 and r > b + 60,
                      corpo="Color(0.85, 0.62, 0.18, 1)", crista="Color(1, 0.94, 0.6, 1)"),
}
SKIN = ""


def carrega(pasta):
    fs = sorted(glob.glob(os.path.join(pasta, "*.png")),
                key=lambda f: int(os.path.basename(f)[:-4]))
    return [Image.open(f).convert("RGBA") for f in fs]


def encaixa(ims, caixa):
    W, H = caixa
    folha = Image.new("RGBA", (W * len(ims), H), (0, 0, 0, 0))
    for i, im in enumerate(ims):
        bb = im.getbbox()
        c = im.crop(bb)
        folha.paste(c, (i * W + (W - c.width) // 2, H - c.height))
    return folha


def bacia(quadro, caixa):
    """A SUPERFICIE de sangue DENTRO da banheira, em coordenadas do sprite
    (centro do quadro = 0,0). Acha os pixels vermelhos escuros do primeiro
    quadro e fica com a MAIOR mancha ligada — sem isso o retangulo esticava
    ate os olhos dela e ate o escorrido na borda de fora."""
    W, H = caixa
    c = quadro.crop(quadro.getbbox())
    ox, oy = (W - c.width) // 2, H - c.height
    px = c.load()
    sangue = set()
    for y in range(c.height):
        for x in range(c.width):
            r, g, b, a = px[x, y]
            if a < 200:
                continue
            # sangue: vermelho dominante e escuro (a pele dela e' clara, o
            # vestido e' preto, as velas sao amarelas).
            # (N3 tem sangue quase vinho, (52,5,32): a borda azul
            # foi afrouxada pra 1.4 e o piso de vermelho pra 40.)
            if SKINS[SKIN]["liquido"](r, g, b):
                sangue.add((x, y))
    maior = maior_mancha(sangue)
    if not maior:
        return (-W / 4.0, -H / 8.0), (W / 2.0, H / 8.0)
    # Fios que escorrem pela lateral entram na mesma mancha e esticavam o
    # retangulo pra baixo (N3): fica so com as linhas "cheias" da superficie.
    por_linha = {}
    for x, y in maior:
        por_linha[y] = por_linha.get(y, 0) + 1
    piso = max(por_linha.values()) * 0.4
    maior = [p for p in maior if por_linha[p[1]] >= piso]
    xs = [p[0] for p in maior]
    ys = [p[1] for p in maior]
    x0, x1 = min(xs) + ox, max(xs) + 1 + ox
    y0, y1 = min(ys) + oy, max(ys) + 1 + oy
    # De coordenada do quadro pra coordenada do no (sprite centrado).
    return (round(x0 - W / 2.0, 1), round(y0 - H / 2.0, 1)), (float(x1 - x0), float(y1 - y0))


def maior_mancha(pontos):
    """Maior componente ligado (4-vizinhos) do conjunto de pixels."""
    restam = set(pontos)
    maior = set()
    while restam:
        semente = restam.pop()
        fila = [semente]
        mancha = {semente}
        while fila:
            x, y = fila.pop()
            for viz in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if viz in restam:
                    restam.discard(viz)
                    mancha.add(viz)
                    fila.append(viz)
        if len(mancha) > len(maior):
            maior = mancha
    return maior


def monta(pasta_idle, pasta_attack, nivel=1, skin=""):
    global DIR_ARTE, SKIN
    SKIN = skin
    idle, atk = carrega(pasta_idle), carrega(pasta_attack)
    bbs = [im.getbbox() for im in idle + atk]
    W = max(b[2] - b[0] for b in bbs) + 2
    H = max(b[3] - b[1] for b in bbs) + 2

    if nivel > 1:
        DIR_ARTE = DIR_ARTE.replace("_Nivel1", "_Nivel%d" % nivel)
    destino = os.path.join(RAIZ, "tilesets/torres_recorte", DIR_ARTE)
    if skin:
        destino = os.path.join(RAIZ, SKIN_RAIZ, skin, "arte/Nivel%d" % nivel)
    os.makedirs(destino, exist_ok=True)
    encaixa(idle, (W, H)).save(os.path.join(destino, "v3_idle.png"))
    encaixa(atk, (W, H)).save(os.path.join(destino, "v3_attack.png"))
    print("  caixa comum %dx%d  (idle %d quadros, attack %d)" % (W, H, len(idle), len(atk)))

    tile_y = round(PE - H / 2.0, 1)
    (bx, by), (bw, bh) = bacia(idle[0], (W, H))
    print("  bacia offset (%s, %s)  tamanho (%s, %s)" % (bx, by, bw, bh))
    if nivel > 1 or skin:
        escreve_nivel(nivel, W, H, len(idle), len(atk), tile_y, (bx, by), (bw, bh))
    else:
        escreve(W, H, len(idle), len(atk), tile_y, (bx, by), (bw, bh))


def cabecalho(W, H, n_idle, n_atk):
    base = "res://tilesets/torres_recorte/%s" % DIR_ARTE
    if SKIN:
        base = "res://%s/%s/arte/%s" % (SKIN_RAIZ, SKIN, DIR_ARTE.split("_")[-1])
    L = ['[gd_scene format=3]', '',
         '[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]',
         '[ext_resource type="Script" path="res://scripts/towers/vampire_blood_tub_meter.gd" id="2_medidor"]',
         '[ext_resource type="Texture2D" path="%s/v3_idle.png" id="3_idle"]' % base,
         '[ext_resource type="Texture2D" path="%s/v3_attack.png" id="4_atk"]' % base, '']
    for anim, ext, n in (("default", "3_idle", n_idle), ("attack", "4_atk", n_atk)):
        for i in range(n):
            L += ['[sub_resource type="AtlasTexture" id="AT_%s_%d"]' % (anim, i),
                  'atlas = ExtResource("%s")' % ext,
                  'region = Rect2(%d, 0, %d, %d)' % (i * W, W, H), '']

    def bloco(anim, n, loop, speed):
        q = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%s_%d")\n}' % (anim, i)
                      for i in range(n))
        return '{\n"frames": [%s],\n"loop": %d,\n"name": &"%s",\n"speed": %s\n}' % (q, loop, anim, speed)

    L += ['[sub_resource type="SpriteFrames" id="SF"]',
          'animations = [%s, %s]' % (bloco("attack", n_atk, 0, "12.0"),
                                     bloco("default", n_idle, 1, "6.0")), '',
          '[sub_resource type="CircleShape2D" id="Shape_Tiro"]', 'radius = 1.0', '']
    return L


def nos_do_nivel(pai, ox, oy, tile_y, bacia_off, bacia_size):
    """tile_001 + Medidor + Sangue + Tiro1, filhos DIRETOS do no de nivel
    (_tower_marker_node so olha um nivel abaixo), deslocados de (ox, oy)."""
    sx = round(ox + bacia_off[0] + bacia_size[0] / 2.0, 1)
    sy = round(oy + tile_y + bacia_off[1], 1)
    ty = round(oy + tile_y, 1)
    return ['[node name="tile_001" type="AnimatedSprite2D" parent="%s"]' % pai,
            'position = Vector2(%s, %s)' % (ox, ty),
            'sprite_frames = SubResource("SF")', 'autoplay = "default"', '',
            # O nível de sangue desenhado por cima do sprite, no mesmo eixo dele.
            '[node name="Medidor" type="Node2D" parent="%s"]' % pai,
            'position = Vector2(%s, %s)' % (ox, ty), 'z_index = 1',
            'script = ExtResource("2_medidor")',
            'basin_offset = Vector2(%s, %s)' % bacia_off,
            'basin_size = Vector2(%s, %s)' % bacia_size] + cores_da_skin() + ['',
            # Onde os fios de sangue chegam: o meio da superfície da banheira.
            '[node name="Sangue" type="Node2D" parent="%s"]' % pai,
            'position = Vector2(%s, %s)' % (sx, sy), '',
            '[node name="Tiro1" type="Area2D" parent="%s"]' % pai,
            'position = Vector2(%s, %s)' % (sx, sy),
            'monitoring = false', 'monitorable = false', '',
            '[node name="CollisionShape2D" type="CollisionShape2D" parent="%s"]'
            % ("Tiro1" if pai == "." else pai + "/Tiro1"),
            'shape = SubResource("Shape_Tiro")', '']


def cores_da_skin():
    sk = SKINS[SKIN]
    if not sk["corpo"]:
        return []
    return ['blood_color = %s' % sk["corpo"], 'crest_color = %s' % sk["crista"]]


def escreve_nivel(nivel, W, H, n_idle, n_atk, tile_y, bacia_off, bacia_size):
    """Cena _NivelN: root E' o no de nivel, sem position (TowerLevelArt pendura
    direto em torre1). O pe cai no mesmo ponto do Nivel1: NIVEL + (0, PE)."""
    L = cabecalho(W, H, n_idle, n_atk)
    L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '']
    L += nos_do_nivel(".", NIVEL[0], NIVEL[1], tile_y, bacia_off, bacia_size)
    caminho = os.path.join(RAIZ, "scenes/torres/%s_Nivel%d.tscn" % (CENA, nivel))
    if SKIN:
        caminho = os.path.join(RAIZ, SKIN_RAIZ, SKIN, "Nivel%d.tscn" % nivel)
    open(caminho, "w").write("\n".join(L))
    print("  Nivel%d tile_001 em (%s, %s)  ->  %s" % (nivel, NIVEL[0], round(NIVEL[1] + tile_y, 1), caminho.replace(RAIZ + "/", "")))


def escreve(W, H, n_idle, n_atk, tile_y, bacia_off, bacia_size):
    L = cabecalho(W, H, n_idle, n_atk)
    L += ['[node name="%s" type="Node2D"]' % RAIZ_NO, 'z_index = 1',
          'script = ExtResource("1")', 'tower_audio_id = "%s"' % AUDIO, '',
          '[node name="torre1" type="Node2D" parent="."]', '',
          '[node name="Nivel1" type="Node2D" parent="torre1"]',
          'position = Vector2(%s, %s)' % NIVEL, '',
          ]
    L += nos_do_nivel("torre1/Nivel1", 0, 0, tile_y, bacia_off, bacia_size)
    caminho = os.path.join(RAIZ, "scenes/torres/%s.tscn" % CENA)
    open(caminho, "w").write("\n".join(L))
    print("  tile_001 em (0, %s)  ->  %s" % (tile_y, caminho.replace(RAIZ + "/", "")))


if __name__ == "__main__":
    monta(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1,
          sys.argv[4] if len(sys.argv) > 4 else "")
