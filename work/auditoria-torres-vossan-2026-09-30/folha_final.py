import json, os, pickle
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
res = json.load(open(os.path.join(HERE, "medidas.json"))); rend = pickle.load(open(os.path.join(HERE, "renders.pkl"), "rb"))
HEROES = ["religiosos", "vampire", "orc", "infernal", "slime"]
NOMES = {"religiosos": "VOSSAN", "vampire": "VAMPIRO", "orc": "ORC", "infernal": "INFERNAL", "slime": "SLIME"}
SLOTS = ["melee_base", "melee_especial", "alcance", "especial"]
SNOME = {"melee_base": "BASE", "melee_especial": "ELITE", "alcance": "ALCANCE", "especial": "ESPECIAL"}
COLW = {"melee_base": 2, "melee_especial": 2, "alcance": 3, "especial": 4}
# veredito sobre o Vossan (o que ele disse + o que a medida confirma)
VER = {("melee_base",1):("OK",0),("melee_base",2):("OK",0),("melee_base",3):("OK",0),
       ("melee_especial",1):("OK",0),("melee_especial",2):("OK",0),("melee_especial",3):("ENCOLHEU",1),
       ("alcance",1):("PEQUENA",1),("alcance",2):("PEQUENA",1),("alcance",3):("PEQUENA",1),
       ("especial",1):("REFAZER",2),("especial",2):("REFAZER",2),("especial",3):("REFAZER",2)}
COR = {0:(120,220,120,255),1:(255,210,80,255),2:(255,90,90,255)}
CELL, ROWH, LAB, Z, GAP = 32, 128, 60, 3, 10
W1 = LAB + sum(COLW[s]*CELL*3 + GAP for s in SLOTS); H1 = 16 + ROWH*len(HEROES) + 14
can = Image.new("RGBA", (W1, H1), (58, 84, 58, 255)); d = ImageDraw.Draw(can)
labels = []
for r, h in enumerate(HEROES):
    y0 = 16 + r*ROWH + (14 if r > 0 else 0); ground = y0 + ROWH - 16
    if r == 0:
        d.rectangle([0, y0-2, W1, y0+ROWH+12], fill=(66, 96, 66, 255))
    labels.append(((4, y0 + ROWH//2 - 8), NOMES[h], (255,230,140,255) if r == 0 else (255,255,255,255), 22))
    x = LAB
    for s in SLOTS:
        for lv in (1,2,3):
            w = COLW[s]*CELL
            for gx in range(x, x+w+1, CELL): d.line([(gx, y0+4), (gx, ground)], fill=(72,104,72,255))
            for gy in range(ground, y0+4, -CELL): d.line([(x, gy), (x+w, gy)], fill=(72,104,72,255))
            k = f"{h}/{s}/{lv}"
            if k in rend:
                b, size, left, top = rend[k]; im = Image.frombytes("RGBA", size, b)
                can.alpha_composite(im, (int(round(x + w//2 + left)), ground - im.height))
                labels.append(((x+2, ground+1), "%dx%d" % (res[k]["w"], res[k]["h"]), (235,235,235,255), 16))
                if r == 0:
                    t, c = VER[(s, lv)]
                    labels.append(((x+2, y0+5), t, COR[c], 18))
            if r == 0 or True:
                pass
            x += w
        x += GAP
x = LAB
for s in SLOTS:
    for lv in (1,2,3):
        labels.append(((x+2, 2), f"{SNOME[s]} {lv}", (255,255,255,255), 18)); x += COLW[s]*CELL
    x += GAP
big = can.resize((W1*Z, H1*Z), Image.NEAREST); dd = ImageDraw.Draw(big)
for (px, py), t, c, sz in labels:
    f = ImageFont.load_default(size=sz)
    dd.text((px*Z, py*Z), t, fill=c, font=f, stroke_width=2, stroke_fill=(20,30,20,255))
big.save(os.path.join(HERE, "auditoria_torres_vossan.png")); print(big.size)
