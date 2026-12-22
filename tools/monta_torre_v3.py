#!/usr/bin/env python3
"""Monta a cena .tscn de uma torre a partir da saida do `create_character` v3.

    python3 tools/monta_torre_v3.py <tipo> <pasta_idle> <pasta_attack> [nivel]

[nivel] 2 ou 3 escreve <cena>_NivelN.tscn (root = nó de nível, secao 14.6).

<tipo>: base | elite | alcance | especial

Diferencas pro caminho antigo (secao 15 de docs/notas/torres__gamedesign_historico_2026-09-11.md):

  - o v3 entrega cada animacao numa TELA PROPRIA, que ele estica sozinho quando
    o movimento precisa (o jato da alcance saiu em 84x84 a partir de uma peca
    de 64). Entao idle e attack chegam em tamanhos diferentes e precisam ser
    reencaixados numa caixa COMUM, senao as regioes do AtlasTexture nao batem;
  - a arte do v3 e' maior que a caixa de grid da torre (a base tem 41 de largura
    numa celula de 32). A caixa de grid e' logica de jogo (TOWER_FOOTPRINTS) e
    nao corta o sprite, entao o quadro cresce e o que se preserva e' o PE: a
    posicao do no e' calculada pra o pe cair exatamente onde caia antes.

O tapete continua sendo no separado (Sprite2D, sem contorno de time) nas tres
torres que escorrem; a Rainha nao tem tapete, que e' o que causava a "segunda
rainha" atras dela.
"""
import os
import sys
import glob
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TAPETE_ORIGEM = os.path.join(
    RAIZ, "tilesets/torres_recorte/Torre_Slime_MeleeBase_Nivel1/tapete.png")

# `pe`: onde o fundo do quadro caia nas cenas antigas, em coordenadas do Nivel1.
TIPOS = {
    "base": dict(dir="Torre_Slime_MeleeBase_Nivel1", cena="Torre_Slime_MeleeBase",
                 raiz="TorreSlimeMeleeBase", audio="SlimeMeleeBase",
                 nivel=(0, -16), pe=15.5, tapete=True,
                 projetil="Projectile_Slime_Poca", tiros=1),
    "elite": dict(dir="Torre_Slime_MeleeEspecial_Nivel1", cena="Torre_Slime_MeleeEspecial",
                  raiz="TorreSlimeMeleeEspecial", audio="SlimeMeleeEspecial",
                  nivel=(0, -16), pe=15.5, tapete=True,
                  projetil="Projectile_Slime_EliteBolha", tiros=1),
    "alcance": dict(dir="Torre_Slime_Alcance_Nivel1", cena="Torre_Slime_Alcance",
                    raiz="TorreSlimeAlcance", audio="SlimeAlcance",
                    nivel=(16, -40), pe=40.0, tapete=True,
                    projetil="Projectile_Slime_AlcanceBola", tiros=2),
    "especial": dict(dir="Torre_Slime_Especial_Nivel1", cena="Torre_Slime_Especial",
                     raiz="TorreSlimeEspecial", audio="SlimeEspecial",
                     nivel=(32, -40), pe=40.0, tapete=False,
                     projetil=None, tiros=0),
}


def carrega(pasta):
    fs = sorted(glob.glob(os.path.join(pasta, "*.png")),
                key=lambda f: int(os.path.basename(f)[:-4]))
    return [Image.open(f).convert("RGBA") for f in fs]


def encaixa(ims, caixa):
    """Recorta cada quadro no conteudo e encaixa na caixa, centrado e com o pe no fundo."""
    W, H = caixa
    folha = Image.new("RGBA", (W * len(ims), H), (0, 0, 0, 0))
    for i, im in enumerate(ims):
        bb = im.getbbox()
        c = im.crop(bb)
        folha.paste(c, (i * W + (W - c.width) // 2, H - c.height))
    return folha


def monta(tipo, pasta_idle, pasta_attack, nivel=1):
    t = TIPOS[tipo]
    idle, atk = carrega(pasta_idle), carrega(pasta_attack)
    bbs = [im.getbbox() for im in idle + atk]
    W = max(b[2] - b[0] for b in bbs) + 2
    H = max(b[3] - b[1] for b in bbs) + 2

    if nivel > 1:
        # nível 2/3: mesma pasta com o número trocado e cena _NivelN (secao 14.6)
        t = dict(t, dir=t["dir"].replace("_Nivel1", "_Nivel%d" % nivel))
    destino = os.path.join(RAIZ, "tilesets/torres_recorte", t["dir"])
    os.makedirs(destino, exist_ok=True)
    encaixa(idle, (W, H)).save(os.path.join(destino, "v3_idle.png"))
    encaixa(atk, (W, H)).save(os.path.join(destino, "v3_attack.png"))
    print("  caixa comum %dx%d  (idle %d quadros, attack %d)" % (W, H, len(idle), len(atk)))

    # o PE manda: fundo do quadro = t["pe"]  ->  y do no = pe - H/2
    tile_y = round(t["pe"] - H / 2.0, 1)

    if t["tapete"]:
        tap = Image.open(TAPETE_ORIGEM).convert("RGBA")
        tp = tap.crop(tap.getbbox())
        novo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        novo.paste(tp, ((W - tp.width) // 2, H - tp.height - 1))
        novo.save(os.path.join(destino, "v3_tapete.png"))

    if nivel > 1:
        escreve_nivel(t, nivel, W, H, len(idle), len(atk))
    else:
        escreve(t, W, H, len(idle), len(atk), tile_y)


def escreve_nivel(t, nivel, W, H, n_idle, n_atk):
    """Cena _NivelN: root É o nó de nível, sem position (TowerLevelArt pendura
    direto em torre1). O pé cai no mesmo ponto do Nivel1: nivel + (0, pe)."""
    L = cabecalho_e_frames(t, W, H, n_idle, n_atk)
    px, py = t["nivel"][0], round(t["nivel"][1] + t["pe"] - H / 2.0, 1)
    L += ['[node name="Nivel%d" type="Node2D"]' % nivel, '',
          '[node name="tile_001" type="AnimatedSprite2D" parent="."]',
          'position = Vector2(%s, %s)' % (px, py),
          'sprite_frames = SubResource("SF")', 'autoplay = "default"', '']
    if t["tapete"]:
        L += ['[node name="tapete" type="Sprite2D" parent="."]',
              'position = Vector2(%s, %s)' % (px, py),
              'texture = ExtResource("4_tapete")', '']
    topo = round(py - H / 2.0 + 6, 1)
    for nome, x, y in tiros_de(t, px, topo):
        L += ['[node name="%s" type="Area2D" parent="."]' % nome,
              'position = Vector2(%s, %s)' % (x, y), 'monitoring = false',
              'monitorable = false', '',
              '[node name="CollisionShape2D" type="CollisionShape2D" parent="%s"]' % nome,
              'shape = SubResource("Shape_Tiro")', '']
    caminho = os.path.join(RAIZ, "scenes/torres/%s_Nivel%d.tscn" % (t["cena"], nivel))
    open(caminho, "w").write("\n".join(L))
    print("  Nivel%d tile_001 em (%s, %s)  ->  %s" % (nivel, px, py, caminho.replace(RAIZ + "/", "")))


def tiros_de(t, x0, y):
    if t["tiros"] == 1:
        return [("Tiro1", x0, y)]
    if t["tiros"] == 2:
        return [("Tiro1", x0 - 1, y), ("Tiro2", x0 + 1, y)]
    return []


def cabecalho_e_frames(t, W, H, n_idle, n_atk):
    """ext_resources + AtlasTextures + SpriteFrames, igual pra qualquer nível."""
    base = "res://tilesets/torres_recorte/%s" % t["dir"]
    L = ['[gd_scene format=3]', '',
         '[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]',
         '[ext_resource type="Texture2D" path="%s/v3_idle.png" id="2_idle"]' % base,
         '[ext_resource type="Texture2D" path="%s/v3_attack.png" id="3_atk"]' % base]
    if t["tapete"]:
        L += ['[ext_resource type="Texture2D" path="%s/v3_tapete.png" id="4_tapete"]' % base]
    if t["projetil"]:
        L += ['[ext_resource type="PackedScene" path="res://scenes/Projectiles/%s.tscn" id="5_proj"]'
              % t["projetil"]]
    L += ['']

    for anim, ext, n in (("default", "2_idle", n_idle), ("attack", "3_atk", n_atk)):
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
                                     bloco("default", n_idle, 1, "6.0")), '']
    if t["tiros"]:
        L += ['[sub_resource type="CircleShape2D" id="Shape_Tiro"]', 'radius = 1.0', '']
    return L


def escreve(t, W, H, n_idle, n_atk, tile_y):
    L = cabecalho_e_frames(t, W, H, n_idle, n_atk)
    L += ['[node name="%s" type="Node2D"]' % t["raiz"], 'z_index = 1',
          'script = ExtResource("1")', 'tower_audio_id = "%s"' % t["audio"]]
    if t["projetil"]:
        L += ['level_%d_projectile_scene = ExtResource("5_proj")' % n for n in (1, 2, 3)]
    L += ['', '[node name="torre1" type="Node2D" parent="."]', '',
          '[node name="Nivel1" type="Node2D" parent="torre1"]',
          'position = Vector2(%s, %s)' % t["nivel"], '',
          '[node name="tile_001" type="AnimatedSprite2D" parent="torre1/Nivel1"]',
          'position = Vector2(0, %s)' % tile_y,
          'sprite_frames = SubResource("SF")', 'autoplay = "default"', '']
    if t["tapete"]:
        L += ['[node name="tapete" type="Sprite2D" parent="torre1/Nivel1"]',
              'position = Vector2(0, %s)' % tile_y,
              'texture = ExtResource("4_tapete")', '']
    # o tiro sai do alto da peça, no eixo do corpo
    topo = round(tile_y - H / 2.0 + 6, 1)
    for nome, x, y in tiros_de(t, 0, topo):
        L += ['[node name="%s" type="Area2D" parent="torre1/Nivel1"]' % nome,
              'position = Vector2(%s, %s)' % (x, y), 'monitoring = false',
              'monitorable = false', '',
              '[node name="CollisionShape2D" type="CollisionShape2D" parent="torre1/Nivel1/%s"]' % nome,
              'shape = SubResource("Shape_Tiro")', '']

    caminho = os.path.join(RAIZ, "scenes/torres/%s.tscn" % t["cena"])
    open(caminho, "w").write("\n".join(L))
    print("  tile_001 em (0, %s)  ->  %s" % (tile_y, caminho.replace(RAIZ + "/", "")))


if __name__ == "__main__":
    if len(sys.argv) not in (4, 5) or sys.argv[1] not in TIPOS:
        raise SystemExit(__doc__)
    nivel = int(sys.argv[4]) if len(sys.argv) == 5 else 1
    print("%s nivel %d" % (sys.argv[1].upper(), nivel))
    monta(sys.argv[1], sys.argv[2], sys.argv[3], nivel)
