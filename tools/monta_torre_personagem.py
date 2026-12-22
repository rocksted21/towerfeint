#!/usr/bin/env python3
"""Monta torre animada no PixelLab pelo CRIADOR DE PERSONAGEM (2026-09-30).

    python3 tools/monta_torre_personagem.py <config.json> [--cena]

Padrão fechado com o usuário (docs/GAMEDESIGN_torres.md §8.5): parada 9
quadros a 6 fps em laço, ataque 9 quadros a 12 fps (1 vez), golpe no quadro 4,
ataque pra cima + UM lado gerados e o outro lado espelhado aqui.

config.json:
{
  "saida": "tilesets/torres_recorte/<pasta>",        # PNGs (uma folha por animação)
  "cache": "work/<pasta>/quadros",                  # quadros baixados
  "anims": {"default": {"url": "...south/%d.png?t=..", "n": 9}, "attack": {...},
            "attack_up": {...}, "attack_left": {...}},
  "espelhos": {"attack_right": "attack_left"},
  "cena": "scenes/torres/Torre_X.tscn",             # opcional, com --cena
  "no_sprite": "torre1/Nivel1/Torre",               # AnimatedSprite2D a trocar
  "escala": 0.186                                   # opcional: arte maior que o pixel do jogo
}

Alinhamento: cada animação é ancorada no CENTRO do quadro do PixelLab (as
células vêm centradas no pivô) e na BASE do conteúdo do quadro 0 (a pose
parada), então trocar de animação não faz a torre pular. Caixa comum a tudo,
par nos dois eixos (sprite centrado não cai em meio pixel), pé na raiz da
torre (y=0 no mundo), descontando a posição de torre1/Nivel1 da cena.
"""
import io
import json
import os
import re
import sys
import urllib.request

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FPS = {"default": 6.0}
FPS_ATAQUE = 12.0


def _baixa(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})  # sem UA o backblaze dá 403
    return Image.open(io.BytesIO(urllib.request.urlopen(req, timeout=60).read())).convert("RGBA")


def carrega(cfg):
    cache = os.path.join(RAIZ, cfg["cache"])
    anims = {}
    for nome, a in cfg["anims"].items():
        os.makedirs(os.path.join(cache, nome), exist_ok=True)
        quadros = []
        for i in range(a["n"]):
            p = os.path.join(cache, nome, "%d.png" % i)
            if not os.path.exists(p):
                _baixa(a["url"] % i).save(p)
            quadros.append(Image.open(p).convert("RGBA"))
        anims[nome] = quadros
    for nome, fonte in cfg.get("espelhos", {}).items():
        anims[nome] = [q.transpose(Image.FLIP_LEFT_RIGHT) for q in anims[fonte]]
    return anims


def alinha(anims):
    """Devolve {nome: [quadros na caixa comum]}, (W, H) e a âncora (ax, ay) na caixa."""
    postos = {}
    for nome, qs in anims.items():
        bb = qs[0].getbbox()
        ax, ay = qs[0].width // 2, bb[3]  # centro do quadro, base da pose parada
        postos[nome] = [(q, -ax, -ay) for q in qs]
    x0 = y0 = 10 ** 9
    x1 = y1 = -10 ** 9
    for lista in postos.values():
        for q, dx, dy in lista:
            b = q.getbbox()
            if b is None:
                continue
            x0, y0 = min(x0, dx + b[0]), min(y0, dy + b[1])
            x1, y1 = max(x1, dx + b[2]), max(y1, dy + b[3])
    # caixa par e simétrica no eixo x (a âncora fica no meio da largura)
    meia = max(-x0, x1)
    W = 2 * meia
    H = y1 - y0
    H += H % 2
    ax, ay = meia, -y0
    saida = {}
    for nome, lista in postos.items():
        fs = []
        for q, dx, dy in lista:
            c = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            c.alpha_composite(q, (ax + dx, ay + dy))
            fs.append(c)
        saida[nome] = fs
    return saida, (W, H), (ax, ay)


def grava_folhas(cfg, quadros, W, H):
    pasta = os.path.join(RAIZ, cfg["saida"])
    os.makedirs(pasta, exist_ok=True)
    for nome, fs in quadros.items():
        folha = Image.new("RGBA", (W * len(fs), H), (0, 0, 0, 0))
        for i, f in enumerate(fs):
            folha.alpha_composite(f, (i * W, 0))
        folha.save(os.path.join(pasta, "%s.png" % nome))
    return pasta


def preview(cfg, quadros, W, H, z=5):
    ordem = ["default", "default", "attack", "default", "attack_up", "default", "attack_left", "default", "attack_right"]
    seq = []
    for nome in ordem:
        if nome not in quadros:
            continue
        d = int(1000 / (FPS.get(nome, FPS_ATAQUE)))
        seq += [(f, d) for f in quadros[nome]]
    out = []
    for f, d in seq:
        bg = Image.new("RGBA", (W + 8, H + 4), (58, 84, 58, 255))
        bg.alpha_composite(f, (4, 2))
        out.append((bg.resize((bg.width * z, bg.height * z), Image.NEAREST).convert("P", palette=Image.ADAPTIVE, colors=96), d))
    p = os.path.join(RAIZ, os.path.dirname(cfg["cache"]), "animacoes.gif")
    out[0][0].save(p, save_all=True, append_images=[o for o, _ in out[1:]], duration=[d for _, d in out], loop=0, disposal=2)
    return p


def troca_na_cena(cfg, quadros, W, H, ax, ay):
    """Troca SÓ o SpriteFrames e a posição do nó; o resto da cena fica intacto."""
    cena = os.path.join(RAIZ, cfg["cena"])
    texto = open(cena, encoding="utf-8").read()
    blocos = re.split(r"\n(?=\[)", texto)
    no_pai, no_nome = cfg["no_sprite"].rsplit("/", 1) if "/" in cfg["no_sprite"] else (".", cfg["no_sprite"])
    # texturas usadas só pelos AtlasTexture do SpriteFrames antigo
    usadas = set()
    for b in blocos:
        if b.startswith('[sub_resource type="AtlasTexture"'):
            usadas |= set(re.findall(r'atlas = ExtResource\("([^"]+)"\)', b))
    ext, sub, nos, cab = [], [], [], blocos[0]
    for b in blocos[1:]:
        if b.startswith("[ext_resource"):
            m = re.search(r' id="([^"]+)"', b.split("\n", 1)[0])  # o espaço evita casar com uid="
            if m and m.group(1) in usadas:
                continue
            ext.append(b)
        elif b.startswith("[sub_resource"):
            if b.startswith('[sub_resource type="AtlasTexture"') or b.startswith('[sub_resource type="SpriteFrames" id="SF"]'):
                continue
            sub.append(b)
        else:
            nos.append(b)
    novos_ext, novos_sub, blocos_anim = [], [], []
    pasta_res = "res://" + cfg["saida"].rstrip("/")
    for nome, fs in quadros.items():
        eid = "folha_%s" % nome
        novos_ext.append('[ext_resource type="Texture2D" path="%s/%s.png" id="%s"]\n' % (pasta_res, nome, eid))
        frames = []
        for i in range(len(fs)):
            aid = "AT_%s_%d" % (nome, i)
            novos_sub.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("%s")\nregion = Rect2(%d, 0, %d, %d)\n' % (aid, eid, i * W, W, H))
            frames.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % aid)
        laco = "true" if nome == "default" else "false"
        blocos_anim.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % (", ".join(frames), laco, nome, FPS.get(nome, FPS_ATAQUE)))
    sf = '[sub_resource type="SpriteFrames" id="SF"]\nanimations = [%s]\n' % ", ".join(blocos_anim)
    # pé no mundo em y=0 (raiz da torre), igual às cenas atuais: desconta a
    # posição dos nós-pai (torre1 fica em (0,16) numa cena e em (0,0) noutra)
    px = py = 0
    caminho = ""
    for parte in ([] if no_pai == "." else no_pai.split("/")):
        pai_ant = caminho or "."
        caminho = parte if not caminho else caminho + "/" + parte
        for b in nos:
            c0 = b.split("\n", 1)[0]
            if 'name="%s"' % parte in c0 and 'parent="%s"' % pai_ant in c0:
                m = re.search(r"\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)", b)
                if m:
                    px += float(m.group(1))
                    py += float(m.group(2))
    # "escala" (opcional): arte em resolução maior que o pixel do jogo, desenhada
    # encolhida (ex.: púlpito do Vossan, 2026-10-04) -- o deslocamento escala junto
    esc = float(cfg.get("escala", 1.0))
    pos = (round(-px - (ax - W // 2) * esc, 2), round(-py - (ay - H // 2) * esc, 2))
    achou = False
    for k, b in enumerate(nos):
        cab_no = b.split("\n", 1)[0]
        if 'name="%s"' % no_nome in cab_no and 'parent="%s"' % no_pai in cab_no:
            b = re.sub(r"\nposition = Vector2\([^)]*\)", "\nposition = Vector2(%g, %g)" % pos, b)
            if "escala" in cfg:
                b = re.sub(r"\nscale = Vector2\([^)]*\)", "\nscale = Vector2(%g, %g)" % (esc, esc), b)
            nos[k] = b
            achou = True
    if not achou:
        raise SystemExit("nó %s não achado em %s" % (cfg["no_sprite"], cfg["cena"]))
    # textura que o SpriteFrames antigo usava direto (sem AtlasTexture) e que
    # mais ninguém usa: sai também, pra cena não carregar PNG à toa
    resto = "\n".join(sub + novos_sub + [sf] + nos)
    ext = [b for b in ext if not (b.startswith('[ext_resource type="Texture2D"') and
           'ExtResource("%s")' % re.search(r' id="([^"]+)"', b).group(1) not in resto)]
    partes = [cab] + ext + novos_ext + sub + novos_sub + [sf] + nos
    open(cena, "w", encoding="utf-8").write("\n".join(p.rstrip("\n") + "\n" for p in partes))
    return pos


def main():
    cfg = json.load(open(sys.argv[1]))
    anims = carrega(cfg)
    quadros, (W, H), (ax, ay) = alinha(anims)
    pasta = grava_folhas(cfg, quadros, W, H)
    gif = preview(cfg, quadros, W, H)
    print("caixa %dx%d, âncora (%d,%d); folhas em %s; preview %s" % (W, H, ax, ay, pasta, gif))
    print("quadros: " + ", ".join("%s=%d" % (n, len(q)) for n, q in quadros.items()))
    if "--cena" in sys.argv:
        pos = troca_na_cena(cfg, quadros, W, H, ax, ay)
        print("cena %s: %s em %s" % (cfg["cena"], cfg["no_sprite"], pos))


if __name__ == "__main__":
    main()
