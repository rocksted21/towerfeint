"""O v3 não destrói o pote (2 tentativas: só a cabeça some). Então a MORTE é
montada: os N primeiros quadros do take (cabeça derretendo) + o pote DESABANDO
por código — achatado contra o chão (pé fixo) e desbotando até sumir.
uso: python3 tools/desaba_slime_base.py <pasta_death> [n_take=5]"""
import os, sys
from PIL import Image
pasta = sys.argv[1]; n = int(sys.argv[2]) if len(sys.argv) > 2 else 5
base = Image.open(os.path.join(pasta, "%d.png" % (n - 1))).convert("RGBA")
bb = base.getbbox(); W, H = base.size
corpo = base.crop(bb); cw, ch = corpo.size
# 9 quadros no total: os n do take + (9-n) desabando
passos = 9 - n
for k in range(passos):
    t = (k + 1) / passos                      # 0..1
    alt = max(2, int(round(ch * (1.0 - 0.85 * t))))
    larg = int(round(cw * (1.0 + 0.25 * t)))  # espalha um pouco ao achatar
    alpha = int(round(255 * (1.0 - t) ** 1.5))
    q = corpo.resize((larg, alt), Image.NEAREST)
    a = q.split()[3].point(lambda v: v * alpha // 255)
    q.putalpha(a)
    fr = Image.new("RGBA", (W, H))
    fr.paste(q, (bb[0] + (cw - larg) // 2, bb[3] - alt), q)   # pé no mesmo lugar
    fr.save(os.path.join(pasta, "%d.png" % (n + k)))
print("death: %d do take + %d desabando" % (n, passos))
