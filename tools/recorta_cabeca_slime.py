"""Recorta a CABEÇA erguida de um quadro do ataque do Pote/Tonel do Slime e
salva centrada numa tela quadrada — vira o primeiro quadro do projétil.

uso: python3 tools/recorta_cabeca_slime.py <quadro.png> <saida.png> [tela] [x0,y0,x1,y1]

Sem caixa: pega o blob verde mais alto, de cima até a linha em que o verde
AFINA (mãos segurando a cabeça e o corpo por baixo ficam de fora). Com caixa
manual, recorta ali. Em qualquer caso: apaga o que não é verde nem contorno
escuro (pedaço do pote/barril), tira contorno órfão e fecha o contorno.
"""
import sys
from PIL import Image

src, out = sys.argv[1:3]
tela = int(sys.argv[3]) if len(sys.argv) > 3 else 20
caixa = tuple(int(v) for v in sys.argv[4].split(",")) if len(sys.argv) > 4 else None
im = Image.open(src).convert("RGBA")
px = im.load()
W, H = im.size
verde = lambda p: p[3] > 0 and p[1] > p[0] + 20
VIZ8 = ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1))

if caixa is None:
    topo = next(y for y in range(H) if any(verde(px[x, y]) for x in range(W)))
    fim, maior = topo, 0
    while fim < H:
        largura = sum(1 for x in range(W) if verde(px[x, fim]))
        if largura == 0 or (maior >= 6 and largura < maior * 0.6):
            break
        maior = max(maior, largura)
        fim += 1
    xs = [x for y in range(topo, fim) for x in range(W) if verde(px[x, y])]
    caixa = (min(xs) - 1, topo - 1, max(xs) + 2, fim + 1)
h = im.crop(caixa)
hp = h.load()
hw, hh = h.size
# 0. mãos segurando a cabeça: abaixo da linha mais larga da cabeça, nada
#    fora do vão dela (as mãos ficam nas pontas, pra fora)
spans = {}
for y in range(hh):
    xs = [x for x in range(hw) if verde(hp[x, y])]
    if xs:
        spans[y] = (min(xs), max(xs))
if spans:
    # só a metade de cima conta: com as mãos a linha mais larga seria a delas
    cima = [y for y in spans if y < hh * 0.55] or list(spans)
    y_larga = max(cima, key=lambda y: spans[y][1] - spans[y][0])
    x0, x1 = spans[y_larga]
    for y in range(y_larga + 1, hh):
        for x in range(hw):
            if hp[x, y][3] and (x < x0 - 1 or x > x1 + 1):
                hp[x, y] = (0, 0, 0, 0)
# 1. só fica verde + contorno escuro
for y in range(hh):
    for x in range(hw):
        p = hp[x, y]
        if p[3] and not verde(p) and sum(p[:3]) > 90:
            hp[x, y] = (0, 0, 0, 0)
# 2. contorno sem verde do lado some
ref = h.copy().load()
for y in range(hh):
    for x in range(hw):
        p = ref[x, y]
        if p[3] and not verde(p) and not any(0 <= x + dx < hw and 0 <= y + dy < hh and verde(ref[x + dx, y + dy]) for dx, dy in VIZ8):
            hp[x, y] = (0, 0, 0, 0)
# 3. fecha o contorno onde o verde encosta em transparente
ref = h.copy().load()
for y in range(hh):
    for x in range(hw):
        if verde(ref[x, y]):
            for dx, dy in VIZ8[:4]:
                nx, ny = x + dx, y + dy
                if 0 <= nx < hw and 0 <= ny < hh and ref[nx, ny][3] == 0:
                    hp[nx, ny] = (24, 32, 20, 255)
bb = h.getbbox()
h = h.crop(bb)
tela = max(tela, h.width, h.height)
if tela % 2:
    tela += 1
canvas = Image.new("RGBA", (tela, tela))
canvas.paste(h, ((tela - h.width) // 2, (tela - h.height) // 2))
canvas.save(out)
print(out, "caixa", caixa, "cabeça", h.size, "tela", canvas.size)
