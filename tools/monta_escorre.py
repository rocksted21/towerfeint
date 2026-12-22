"""Folha ESCORRENDO v2 — a gosma e DESENHADA pelo PixelLab, o tonel e recolado.

O PixelLab redesenha tudo que recebe: mandar o sprite inteiro faz o tonel
encolher ao longo do loop. Aqui a gente deixa ele redesenhar (pra a gosma sair
com forma de verdade, no contexto do barril) e depois RECOLA o tonel original
por cima de cada quadro. Sobra so a gosma que ele desenhou.
"""
from PIL import Image

N, W, H = 8, 32, 64
RAMPA = [(184,203,147),(140,192,82),(107,161,70),(83,138,60),(55,93,75),(41,77,42)]
VERDE = set(RAMPA)

tonel = Image.open('caixa_corpo.png').convert('RGBA')
tpx = tonel.load()

# mascara do tonel: onde ele e opaco, o quadro gerado nao manda
opaco = [[tpx[x, y][3] == 255 for x in range(W)] for y in range(H)]

quadros = []
for i in range(N):
    g = Image.open(f'g{i}.png').convert('RGBA')
    if g.size != (W, H):
        g = g.resize((W, H), Image.NEAREST)
    gpx = g.load()

    q = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    qpx = q.load()
    # 1) so os pixels de GOSMA do quadro gerado, e so FORA do corpo do tonel.
    # TETO: o PixelLab entendeu "escorrer" como JATO e mandou gosma pra cima,
    # um espeto verde saindo do topo. Tudo acima da borda do tonel e jogado
    # fora — o pedido e escorrer PELA madeira.
    TETO = min(y for y in range(H) if any(opaco[y]))
    gosma_fora = 0
    for y in range(H):
        for x in range(W):
            p = gpx[x, y]
            if p[3] > 60 and p[:3] in VERDE and not opaco[y][x] and y >= TETO:
                qpx[x, y] = p
                gosma_fora += 1
    # 2) o tonel original por cima — identico em todo quadro, por construcao
    q.alpha_composite(tonel)
    # 3) e a gosma que o gerado poe DENTRO do corpo (escorrendo na madeira)
    for y in range(H):
        for x in range(W):
            p = gpx[x, y]
            if p[3] > 60 and p[:3] in VERDE and opaco[y][x]:
                qpx[x, y] = p
    quadros.append(q)
    print(f'quadro {i}: gosma fora do corpo = {gosma_fora}px')

folha = Image.new('RGBA', (W * N, H), (0, 0, 0, 0))
for i, q in enumerate(quadros):
    folha.alpha_composite(q, (i * W, 0))
folha.save('escorre2_n1.png')
quadros[0].save('escorre2_n1.gif', save_all=True, append_images=quadros[1:],
                duration=120, loop=0, disposal=2)

# Prova 1: a SILHUETA e identica em todo quadro DENTRO do corpo do tonel —
# o contorno de time nao pode tremer.
for i, q in enumerate(quadros):
    for y in range(H):
        for x in range(W):
            if opaco[y][x]:
                assert q.getpixel((x, y))[3] == 255, f'quadro {i} furou o tonel em {x},{y}'

# Prova 2: um pixel de madeira so pode continuar madeira OU virar verde da
# rampa. Se virar qualquer outra cor, o PixelLab redesenhou o tonel e passou.
for i, q in enumerate(quadros):
    for y in range(H):
        for x in range(W):
            if opaco[y][x] and tpx[x, y][:3] not in VERDE:
                cor = q.getpixel((x, y))[:3]
                assert cor == tpx[x, y][:3] or cor in VERDE, \
                    f'quadro {i}: madeira em {x},{y} virou {cor}, que nao e madeira nem gosma'
print('folha', folha.size, '| silhueta parada e madeira so vira gosma: OK')
