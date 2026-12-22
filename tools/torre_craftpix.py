#!/usr/bin/env python3
"""torre_craftpix.py — montador GENÉRICO de torre = tropa CraftPix + peças de pack (2026-10-02).

Nasceu das torres da Natureza (sem PixelLab). Cada herói tem um arquivo de configuração
(tools/monta_torres_<herói>.py) que chama `build(CONFIG)`; esta lib:
  - recorta as peças (folha + retângulo → maior pedaço conectado, ou PNG solto);
  - escreve tilesets/torres_recorte/Torre_<Herói>_<Slot>_Nivel<N>/estrutura*.png;
  - desenha os projéteis (4 quadros 16x16) e escreve scenes/Projectiles/Projectile_<Herói>_<Nome>.tscn;
  - escreve scenes/torres/Torre_<Herói>_<Slot>.tscn (Nivel1/2/3 embutidos, sem split):
    peças em Sprite2D + a tropa num AnimatedSprite2D "Torre" com default/attack/attack_up/
    attack_left/attack_right, por AtlasTexture direto na folha do pack (não duplica PNG);
  - `--previa <png>` desenha N1/N2/N3 com as MESMAS posições da cena, na grade de 32,
    ao lado do campanário do Vossan (régua). `--so-previa` não escreve nada no projeto.
Rodar de new-game-project/. ver docs/notas/towers__troop_tower.md
"""
import os
import sys
from collections import deque

from PIL import Image, ImageDraw

RECORTE = "tilesets/torres_recorte"
# Pé da arte no centro da célula de baixo, como as outras torres (y = 0).
FEET_Y = 0
IDLE_FPS = 8.0
ATTACK_FPS = 12.0
FOOTPRINT_W = {"MeleeBase": 1, "MeleeEspecial": 1, "Alcance": 2, "Especial": 3}
ANIMS = ("attack", "attack_up", "attack_left", "attack_right")


# ──────────────────────────────── peças ───────────────────────────────────
def largest_component(img):
    px = img.load()
    w, h = img.size
    seen = [[False] * w for _ in range(h)]
    best = []
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0 or seen[y][x]:
                continue
            comp = []
            q = deque([(x, y)])
            seen[y][x] = True
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        nx, ny = cx + dx, cy + dy
                        if 0 <= nx < w and 0 <= ny < h and not seen[ny][nx] and px[nx, ny][3] > 0:
                            seen[ny][nx] = True
                            q.append((nx, ny))
            if len(comp) > len(best):
                best = comp
    out = Image.new("RGBA", img.size)
    opx = out.load()
    for x, y in best:
        opx[x, y] = px[x, y]
    return out.crop(out.getbbox())


def cut(sheet, rect, width_cap=None):
    """Peça = maior pedaço conectado dentro de `rect` (x, y, w, h); `width_cap` corta as bordas."""
    x, y, w, h = rect
    img = largest_component(sheet.crop((x, y, x + w, y + h)))
    if width_cap and img.width > width_cap:
        left = (img.width - width_cap) // 2
        img = img.crop((left, 0, left + width_cap, img.height))
        img = img.crop(img.getbbox())
    return img


def loose(path):
    img = Image.open(path).convert("RGBA")
    return img.crop(img.getbbox())


# ──────────────────────────────── tropa ───────────────────────────────────
def troop_feet(troop, n):
    """(centro x, pé y, largura, altura) do corpo no idle sul, quadro 0."""
    size = troop["size"]
    frame = Image.open(troop["idle"](n)).convert("RGBA").crop((0, 0, size, size))
    x0, y0, x1, y1 = frame.getbbox()
    return (x0 + x1) / 2.0, y1, (x1 - x0), (y1 - y0)


# ─────────────────────────────── projéteis ────────────────────────────────
def projectile_scene(hero, name, tint):
    tex = f"res://{RECORTE}/projeteis_{hero.lower()}/{name.lower()}.png"
    subs = "".join(
        f'[sub_resource type="AtlasTexture" id="AT_{i}"]\natlas = ExtResource("1_tex")\nregion = Rect2({i * 16}, 0, 16, 16)\n\n'
        for i in range(4))
    frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("AT_%d")\n}' % i for i in range(4))
    return (
        '[gd_scene format=3]\n\n'
        '[ext_resource type="Script" uid="uid://5cjqrq4vg0oa" path="res://scenes/Projectiles/projectile_slime.gd" id="0_script"]\n'
        f'[ext_resource type="Texture2D" path="{tex}" id="1_tex"]\n\n'
        f'{subs}'
        '[sub_resource type="SpriteFrames" id="SF"]\nanimations = [{\n"frames": [' + frames + '],\n'
        '"loop": true,\n"name": &"voo",\n"speed": 12.0\n}]\n\n'
        f'[node name="Projectile_{hero}_{name}" type="Node2D"]\nz_index = 1\nscript = ExtResource("0_script")\n'
        f'impact_tint = {tint}\nimpact_scale = 0.8\n\n'
        f'[node name="{name}" type="AnimatedSprite2D" parent="."]\nsprite_frames = SubResource("SF")\nautoplay = "voo"\n'
    )


# ───────────────────────────────── cenas ──────────────────────────────────
def animation_block(name, sub_ids, fps, loop):
    frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % s for s in sub_ids)
    return '{\n"frames": [' + frames + '],\n"loop": ' + ("true" if loop else "false") + \
        ',\n"name": &"' + name + '",\n"speed": ' + str(fps) + '\n}'


def _piece_name(i):
    return ("Estrutura", "estrutura") if i == 0 else (f"Estrutura{i + 1}", f"estrutura{i + 1}")


def tower_scene(config, slot, layout, write):
    hero = config["hero"]
    tower = config["towers"][slot]
    troop = config["troops"][tower["troop"]]
    size = troop["size"]
    rows = troop["rows"]
    ext = [
        '[ext_resource type="Script" uid="uid://xc10s07u5651" path="res://scenes/torres/tower.gd" id="1"]',
        '[ext_resource type="Script" path="res://scripts/towers/tower_bar_guide.gd" id="bar_guide"]',
        f'[ext_resource type="PackedScene" path="res://scenes/Projectiles/Projectile_{hero}_{tower["projectile"]}.tscn" id="proj"]',
    ]
    subs, nodes, measures = [], [], []
    for n, level in enumerate(tower["levels"], start=1):
        troop_n = level.get("troop_n", n)
        folder = f"{RECORTE}/Torre_{hero}_{slot}_Nivel{n}"
        pieces = []
        for i, (spec, dx, lift) in enumerate(level["pieces"]):
            img = config["pieces"][spec]()
            node_name, file_name = _piece_name(i)
            if write:
                os.makedirs(folder, exist_ok=True)
                img.save(f"{folder}/{file_name}.png")
            res_id = f"est{n}" if i == 0 else f"est{n}_{i + 1}"
            ext.append(f'[ext_resource type="Texture2D" path="res://{folder}/{file_name}.png" id="{res_id}"]')
            left = round(dx - img.width / 2.0)
            top = FEET_Y - lift - img.height
            pieces.append((img, node_name, res_id, left, top))

        idle_rel, attack_rel = troop["idle"](troop_n), troop["attack"](troop_n)
        ext.append(f'[ext_resource type="Texture2D" path="res://{idle_rel}" id="idle{n}"]')
        ext.append(f'[ext_resource type="Texture2D" path="res://{attack_rel}" id="atk{n}"]')
        idle_count = Image.open(idle_rel).width // size
        attack_count = Image.open(attack_rel).width // size
        anims, ids = [], []
        for i in range(idle_count):
            sid = f"n{n}_idle_{i}"
            subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("idle{n}")\n'
                        f'region = Rect2({i * size}, {rows["default"] * size}, {size}, {size})\n')
            ids.append(sid)
        anims.append(animation_block("default", ids, IDLE_FPS, True))
        for anim in ANIMS:
            ids = []
            for i in range(attack_count):
                sid = f"n{n}_{anim}_{i}"
                subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("atk{n}")\n'
                            f'region = Rect2({i * size}, {rows[anim] * size}, {size}, {size})\n')
                ids.append(sid)
            anims.append(animation_block(anim, ids, ATTACK_FPS, False))
        subs.append(f'[sub_resource type="SpriteFrames" id="SF{n}"]\nanimations = [' + ", ".join(anims) + ']\n')

        # Tropa: centro do corpo em troop_dx; pé em FEET_Y - lift (ou em cima da 1ª peça).
        cx, feet, tw, th = troop_feet(troop, troop_n)
        lift = level.get("troop_lift")
        if lift is None:
            lift = pieces[0][0].height - 8
        frame_left = round(level.get("troop_dx", 0) - cx)
        frame_top = FEET_Y - lift - feet
        body_left = frame_left + cx - tw / 2.0
        left = min([p[3] for p in pieces] + [body_left])
        right = max([p[3] + p[0].width for p in pieces] + [body_left + tw])
        top = min([p[4] for p in pieces] + [FEET_Y - lift - th])
        measures.append((n, round(right - left), round(FEET_Y - top)))
        layout[(slot, n)] = ([(p[0], p[3], p[4]) for p in pieces], (idle_rel, size, rows["default"]), (frame_left, frame_top))

        parent = f"torre1/Nivel{n}"
        nodes.append(f'[node name="Nivel{n}" type="Node2D" parent="torre1"]' + ("" if n == 1 else "\nvisible = false") + "\n")
        for img, node_name, res_id, pl, pt in pieces:
            nodes.append(f'[node name="{node_name}" type="Sprite2D" parent="{parent}"]\n'
                         f'position = Vector2({pl + img.width / 2.0:g}, {pt + img.height / 2.0:g})\ntexture = ExtResource("{res_id}")\n')
        nodes.append(f'[node name="Torre" type="AnimatedSprite2D" parent="{parent}"]\n'
                     f'position = Vector2({frame_left + size / 2.0:g}, {frame_top + size / 2.0:g})\nsprite_frames = SubResource("SF{n}")\n'
                     'autoplay = "default"\n')

    header = (
        '[gd_scene format=3]\n\n' + "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n"
        f'[node name="Torre{hero}{slot}" type="Node2D"]\nz_index = 1\nscript = ExtResource("1")\n'
        f'tower_audio_id = "{hero}{slot}"\n'
        'level_1_projectile_scene = ExtResource("proj")\n'
        'level_2_projectile_scene = ExtResource("proj")\n'
        'level_3_projectile_scene = ExtResource("proj")\n\n'
        '[node name="torre1" type="Node2D" parent="."]\n\n'
    )
    footer = '\n[node name="BarraGuia" type="Node2D" parent="."]\nscript = ExtResource("bar_guide")\n'
    return header + "\n".join(nodes) + footer, measures


def preview(config, layout, path):
    zoom, pad, cell = 3, 12, 32
    slots = list(config["towers"])
    col_w = [FOOTPRINT_W[s] * cell + 48 for s in slots]
    row_h = 2 * cell + 64
    sheet = Image.new("RGBA", (sum(col_w) + pad * (len(slots) + 1), (row_h + 14) * 4 + pad), (74, 96, 52, 255))
    d = ImageDraw.Draw(sheet)

    def footprint(x0, y0, w_cells):
        # nó da torre = centro da célula de baixo; zona = 2 células de altura
        for cxi in range(w_cells):
            for cyi in range(2):
                gx = x0 - w_cells * cell // 2 + cxi * cell
                gy = y0 - cell - cell // 2 + cyi * cell
                d.rectangle([gx, gy, gx + cell - 1, gy + cell - 1], outline=(120, 150, 90, 255))

    for n in (1, 2, 3):
        x = pad
        y0 = pad + (n - 1) * (row_h + 14) + row_h - cell // 2 - 2
        for slot, cw in zip(slots, col_w):
            ox = x + cw // 2
            footprint(ox, y0, FOOTPRINT_W[slot])
            pieces, (idle_rel, size, row), (fl, ft) = layout[(slot, n)]
            for img, pl, pt in pieces:
                sheet.alpha_composite(img, (ox + pl, y0 + pt))
            frame = Image.open(idle_rel).convert("RGBA").crop((0, row * size, size, row * size + size))
            layer = Image.new("RGBA", sheet.size)
            layer.paste(frame, (ox + fl, y0 + ft))
            sheet.alpha_composite(layer)
            d.text((x + 4, y0 + cell // 2 + 2), f"{slot} N{n}", fill=(255, 255, 255, 255))
            x += cw + pad
    y0 = pad + 3 * (row_h + 14) + row_h - cell // 2 - 2
    ox = pad + col_w[0] // 2
    footprint(ox, y0, 1)
    ref = Image.open(f"{RECORTE}/Torre_Religiosos_MeleeBase_Nivel1/personagem/default.png").convert("RGBA").crop((0, 0, 28, 46))
    sheet.alpha_composite(ref, (ox - 14, y0 - 46))
    d.text((pad + 4, y0 + cell // 2 + 2), "REGUA campanario", fill=(255, 230, 120, 255))
    sheet.resize((sheet.width * zoom, sheet.height * zoom), Image.NEAREST).save(path)


def build(config):
    write = "--so-previa" not in sys.argv
    hero = config["hero"]
    if write:
        os.makedirs(f"{RECORTE}/projeteis_{hero.lower()}", exist_ok=True)
        for name, tint in config["projectile_tint"].items():
            config["draw_projectile"](name).save(f"{RECORTE}/projeteis_{hero.lower()}/{name.lower()}.png")
            with open(f"scenes/Projectiles/Projectile_{hero}_{name}.tscn", "w") as fh:
                fh.write(projectile_scene(hero, name, tint))
    layout = {}
    for slot in config["towers"]:
        text, measures = tower_scene(config, slot, layout, write)
        if write:
            with open(f"scenes/torres/Torre_{hero}_{slot}.tscn", "w") as fh:
                fh.write(text)
        print(slot, " ".join(f"N{n}={w}x{h}" for n, w, h in measures))
    if "--previa" in sys.argv:
        preview(config, layout, sys.argv[sys.argv.index("--previa") + 1])
