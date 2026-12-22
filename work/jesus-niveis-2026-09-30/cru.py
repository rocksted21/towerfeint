"""Escreve os quadros crus que tools/monta_folhas_pixellab.py espera (<anim>_<dir>_<i>.png):
parado e andar desenhados aqui, ataque do PixelLab (atk/J<n>, quadro 0 = referência)."""
import os, glob, sys
sys.path.insert(0, "."); sys.path.append("../lider-andar-v2-2026-09-30")
from PIL import Image
import andar, andar_lado
from frente import FRENTE, COSTAS, LADO
for n in (1, 2, 3):
    d = "cru/N%d" % n; os.makedirs(d, exist_ok=True)
    for f in glob.glob(d + "/*.png"): os.remove(f)
    base = lambda c: Image.open(c["img"]).convert("RGBA")
    for i, f in enumerate(andar.parado(base(FRENTE[n]), FRENTE[n])):
        f.save("%s/idle_south_%d.png" % (d, i))
    for dr, cfgs, mod in (("south", FRENTE, andar), ("north", COSTAS, andar), ("west", LADO, andar_lado)):
        for i, f in enumerate(mod.quadros(base(cfgs[n]), cfgs[n])):
            f.save("%s/walk_%s_%d.png" % (d, dr, i))
        for i, p in enumerate(sorted(glob.glob("atk/J%d/Idle/animations/attack/%s/*.png" % (n, dr)))):
            Image.open(p).save("%s/attack_%s_%d.png" % (d, dr, i))
    print(n, len(os.listdir(d)))
