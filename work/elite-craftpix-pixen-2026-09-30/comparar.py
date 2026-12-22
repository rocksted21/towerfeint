"""Candidatos do confessionário N1 (pixen) ao lado do campanário N1 e da elite N1 atual, grade de 32, pé no chão."""
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
T = os.path.join(HERE, "../../tilesets/torres_recorte")
def crop(im):
    im = im.convert("RGBA"); return im.crop(im.getbbox())
pecas = [("BASE N1", crop(Image.open(os.path.join(T, "Torre_Religiosos_MeleeBase_Nivel1/campanario_nativo_32x48.png")))),
         ("ELITE hoje", crop(Image.open(os.path.join(T, "Torre_Religiosos_MeleeEspecial_Nivel1/v3_idle.png")).crop((0, 0, 32, 48))))]
for n in (sys.argv[1] if len(sys.argv) > 1 else "ABC"):
    p = os.path.join(HERE, "conf_n1_%s.png" % n)
    if os.path.exists(p):
        pecas.append(("NOVA " + n, crop(Image.open(p))))
CELL, COLW, Z = 32, 48, 5
H = 72; W = COLW * len(pecas)
can = Image.new("RGBA", (W, H), (58, 84, 58, 255)); d = ImageDraw.Draw(can)
ground = H - 8
for i, (nome, im) in enumerate(pecas):
    x0 = i * COLW
    cx = x0 + COLW // 2
    for gx in (cx - 16, cx + 16):
        d.line([(gx, 6), (gx, ground)], fill=(76, 108, 76, 255))
    for gy in range(ground, 6, -CELL):
        d.line([(cx - 16, gy), (cx + 16, gy)], fill=(76, 108, 76, 255))
    can.alpha_composite(im, (cx - im.width // 2, ground - im.height))
big = can.resize((W * Z, H * Z), Image.NEAREST); dd = ImageDraw.Draw(big)
f = ImageFont.load_default(size=20)
for i, (nome, im) in enumerate(pecas):
    dd.text((i * COLW * Z + 8, 4), nome, fill=(255, 235, 150, 255) if nome.startswith("NOVA") else (255, 255, 255, 255), font=f, stroke_width=2, stroke_fill=(20, 30, 20, 255))
    dd.text((i * COLW * Z + 8, (ground + 1) * Z), "%dx%d" % im.size, fill=(235, 235, 235, 255), font=f, stroke_width=2, stroke_fill=(20, 30, 20, 255))
big.save(os.path.join(HERE, "comparacao_n1_%s.png" % (sys.argv[1] if len(sys.argv) > 1 else "ABC"))); print(big.size)
