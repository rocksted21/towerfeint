#!/usr/bin/env python3
"""Monta a arte do COVEIRO (vampire, "alcance") a partir das animacoes do
PixelLab e reescreve so o bloco de quadros da cena que ja existe.

    python3 tools/monta_torre_vamp_coveiro.py <pasta_idle> <pasta_attack> [nivel]

Receita (docs/notas/towers__vampire_tower.md, "Coveiro"): idle e attack
RENORMALIZADOS num canvas unico por nivel, ancorados pelo PE e centrados —
os jobs do PixelLab crescem o canvas conforme o movimento, e sem isso o
boneco pula ao trocar de animacao. O chao do nivel e' fixo: fundo do canvas
em y=27 do no NivelN (3 px de folga abaixo do pe), o mesmo dos tres niveis.

A cena NAO e' gerada do zero (ela tem projetil, TileMapLayer, uid...): so os
[sub_resource AtlasTexture]/[SpriteFrames SF_Coveiro] e o position do
"Coveiro"/"tiro1" sao trocados. Antes desta ferramenta isso era script
inline da sessao, nao versionado.
"""
import os
import re
import sys
import glob
from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHAO = 27.0        # fundo do canvas, em y do no de nivel
FOLGA_PE = 3       # px transparentes abaixo do pe (igual ao N1/N2 de hoje)
FOLGA = 2          # px de folga nos outros lados


def carrega(pasta):
    fs = sorted(glob.glob(os.path.join(pasta, "*.png")),
                key=lambda f: int(re.findall(r"(\d+)", os.path.basename(f))[-1]))
    return [Image.open(f).convert("RGBA") for f in fs]


def normaliza(ims, W, H):
    """Cada quadro cortado, centrado em X e com o pe em H - FOLGA_PE."""
    folha = Image.new("RGBA", (W * len(ims), H), (0, 0, 0, 0))
    for i, im in enumerate(ims):
        c = im.crop(im.getbbox())
        folha.paste(c, (i * W + (W - c.width) // 2, H - FOLGA_PE - c.height))
    return folha


def blocos(W, H, n_idle, n_atk):
    L = []
    for anim, ext, n in (("idle", "tex_idle", n_idle), ("attack", "tex_attack", n_atk)):
        for i in range(n):
            L += ['[sub_resource type="AtlasTexture" id="AT_%s_%d"]' % (anim, i),
                  'atlas = ExtResource("%s")' % ext,
                  'region = Rect2(%d, 0, %d, %d)' % (i * W, W, H), '']

    def bloco(anim, n, loop, speed):
        q = ", ".join('{\n\t\t\t"duration": 1.0,\n\t\t\t"texture": SubResource("AT_%s_%d")\n\t\t}' % (anim, i)
                      for i in range(n))
        return '{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % (q, loop, anim, speed)

    L += ['[sub_resource type="SpriteFrames" id="SF_Coveiro"]',
          'animations = [%s, %s]' % (bloco("attack", n_atk, "false", "16.0"),
                                     bloco("idle", n_idle, "true", "8.0")), '']
    return "\n".join(L)


def monta(pasta_idle, pasta_attack, nivel=1):
    idle, atk = carrega(pasta_idle), carrega(pasta_attack)
    bbs = [im.getbbox() for im in idle + atk]
    W = max(b[2] - b[0] for b in bbs) + 2 * FOLGA
    H = max(b[3] - b[1] for b in bbs) + FOLGA + FOLGA_PE

    destino = os.path.join(RAIZ, "tilesets/torres_recorte/Torre_Vampire_Alcance_Nivel%d" % nivel)
    os.makedirs(destino, exist_ok=True)
    normaliza(idle, W, H).save(os.path.join(destino, "v3_idle.png"))
    normaliza(atk, W, H).save(os.path.join(destino, "v3_attack.png"))
    print("  canvas %dx%d  (idle %d quadros, attack %d)" % (W, H, len(idle), len(atk)))

    cena = "scenes/torres/Torre_Vampire_Alcance%s.tscn" % ("" if nivel == 1 else "_Nivel%d" % nivel)
    caminho = os.path.join(RAIZ, cena)
    s = open(caminho).read()
    ini = s.index('[sub_resource type="AtlasTexture"')
    fim = s.index('[node name=')
    s = s[:ini] + blocos(W, H, len(idle), len(atk)) + "\n" + s[fim:]
    y = round(CHAO - H / 2.0, 1)
    s = re.sub(r'(\[node name="Coveiro"[^\n]*\n)position = Vector2\([^)]*\)',
               r'\1position = Vector2(0, %s)' % y, s)
    # o tiro nasce na altura do peito
    s = re.sub(r'(\[node name="tiro1"[^\n]*\n(?:visible = false\n)?)position = Vector2\([^)]*\)',
               r'\1position = Vector2(0, %d)' % round(CHAO - 0.58 * H), s)
    open(caminho, "w").write(s)
    print("  Coveiro em (0, %s)  ->  %s" % (y, cena))


if __name__ == "__main__":
    monta(sys.argv[1], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1)
