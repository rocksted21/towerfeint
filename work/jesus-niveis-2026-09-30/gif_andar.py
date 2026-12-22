"""GIF de conferência: 3 níveis × (frente, lado, costas) andando, escala 1.0 com zoom 3x, chão de grama."""
import sys; sys.path.insert(0, "."); sys.path.append("../lider-andar-v2-2026-09-30")
from PIL import Image
import andar, andar_lado
from frente import FRENTE, COSTAS, LADO
cols = []
for n in (1, 2, 3):
    for cfgs, mod in ((FRENTE, andar), (LADO, andar_lado), (COSTAS, andar)):
        c = cfgs[n]
        cols.append(mod.quadros(Image.open(c["img"]).convert("RGBA"), c))
W = sum(c[0].width for c in cols) + 4 * len(cols); H = 58
fr = []
for i in range(6):
    cv = Image.new("RGBA", (W, H), (74, 92, 58, 255)); x = 0
    for c in cols:
        f = c[i]; cv.alpha_composite(f, (x, H - f.height)); x += f.width + 4
    fr.append(cv.resize((W * 3, H * 3), Image.NEAREST).convert("RGB"))
fr[0].save("andar_jesus.gif", save_all=True, append_images=fr[1:], duration=100, loop=0)
print("ok", fr[0].size)
