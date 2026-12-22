# Remapeia cada quadro pra paleta EXATA da arte parada: tira o branco estourado
# e segura o tom igual ao sprite aprovado. uso: paleta.py <base.png> <prefixo>
import sys
from PIL import Image
base, pref = sys.argv[1], sys.argv[2]
pal = sorted({p[:3] for p in Image.open(base).convert('RGBA').getdata() if p[3] > 0})
def near(c):
    return min(pal, key=lambda q: (q[0]-c[0])**2*0.3 + (q[1]-c[1])**2*0.59 + (q[2]-c[2])**2*0.11)
cache = {}
for i in range(9):
    im = Image.open(f'anim/{pref}_{i}.png').convert('RGBA'); px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if a < 128: px[x, y] = (0, 0, 0, 0); continue
            k = (r, g, b)
            if k not in cache: cache[k] = near(k)
            px[x, y] = cache[k] + (255,)
    im.save(f'anim/{pref}_p_{i}.png')
print(pref, len(pal), 'cores')
