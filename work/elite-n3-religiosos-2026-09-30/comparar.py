"""Grade de 32, pé no chão: elites do Vossan (N1, N2, N3 velha, N3 nova) + elite N3 dos outros heróis."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../auditoria-torres-vossan-2026-09-30"))
import medir_torres as M

def cena(hero, slot, lv):
    base = M.scene_for(hero, slot)
    _, _, nodes = M.parse_tscn(base)
    t1 = (0.0, 0.0)
    for n in nodes:
        if n["attrs"].get("name") == "torre1" and n["attrs"].get("parent") == ".":
            t1 = M.to_py(n["props"].get("position", "(0,0)"))
    sp = M.level_paths(base)[lv - 1]
    layers, _ = (M.compose(sp) if lv == 1 else M.compose(sp, parent_offset=t1, root_pos_override=(-t1[0], -t1[1])))
    img, rx, ry = M.render(layers)
    return img.crop(img.getbbox())

nova = Image.open(os.path.join(HERE, "n3_idle.png")).convert("RGBA").crop((0, 0, 52, 68))
nova = nova.crop(nova.getbbox())
pecas = [("N1", cena("religiosos", "melee_especial", 1)), ("N2", cena("religiosos", "melee_especial", 2)),
         ("N3 hoje", cena("religiosos", "melee_especial", 3)), ("N3 nova", nova),
         ("Vampiro N3", cena("vampire", "melee_especial", 3)), ("Orc N3", cena("orc", "melee_especial", 3)),
         ("Infernal N3", cena("infernal", "melee_especial", 3)), ("Slime N3", cena("slime", "melee_especial", 3))]
CELL, COLW, Z = 32, 64, 3
H = 110
W = COLW * len(pecas)
can = Image.new("RGBA", (W, H), (58, 84, 58, 255)); d = ImageDraw.Draw(can)
ground = H - 14
for i, (nome, im) in enumerate(pecas):
    x0 = i * COLW
    if nome == "N3 nova":
        d.rectangle([x0, 0, x0 + COLW - 1, H], fill=(70, 100, 70, 255))
    for gx in range(x0, x0 + COLW + 1, CELL):
        d.line([(gx, 8), (gx, ground)], fill=(76, 108, 76, 255))
    for gy in range(ground, 8, -CELL):
        d.line([(x0, gy), (x0 + COLW, gy)], fill=(76, 108, 76, 255))
    can.alpha_composite(im, (x0 + (COLW - im.width) // 2, ground - im.height))
big = can.resize((W * Z, H * Z), Image.NEAREST); dd = ImageDraw.Draw(big)
f = ImageFont.load_default(size=18)
for i, (nome, im) in enumerate(pecas):
    x0 = i * COLW * Z
    dd.text((x0 + 6, 4), nome, fill=(255, 235, 150, 255) if nome == "N3 nova" else (255, 255, 255, 255), font=f, stroke_width=2, stroke_fill=(20, 30, 20, 255))
    dd.text((x0 + 6, (ground + 1) * Z), "%dx%d" % im.size, fill=(235, 235, 235, 255), font=f, stroke_width=2, stroke_fill=(20, 30, 20, 255))
big.save(os.path.join(HERE, "comparacao_grade.png")); print(big.size)
