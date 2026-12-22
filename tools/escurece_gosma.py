#!/usr/bin/env python3
"""Baixa o BRILHO da gosma sem mexer no desenho.

Problema medido (2026-09-12): a paleta da torre do Slime JA e a do jogo — 79%
dos pixels sao cor exata das torres em campo e os 5 verdes existem na arte do
Slime. O que destoa e CONTRASTE: a gosma e 20% da peca e e a coisa mais clara
da tela (luz 164 no verde principal, 191 no brilho) contra media 73 das torres
em campo.

A correcao nao inventa cor: desce cada pixel de gosma um degrau na propria
rampa, e guarda o tom mais claro so pra uma LINHA FINA de brilho — a borda de
cima de cada fio. Assim o desenho fica igual e a mancha clara encolhe.

Uso: python3 tools/escurece_gosma.py <png> [<png> ...]
"""
import sys
from PIL import Image

# rampa da gosma do Slime, do claro pro escuro (todas ja em campo)
RAMPA = [(184,203,147), (140,192,82), (107,161,70), (83,138,60), (55,93,75), (41,77,42)]
VERDE = {c: i for i, c in enumerate(RAMPA)}
BRILHO = 0        # indice do tom que fica reservado pro fio de luz
DEGRAUS = 1       # quantos degraus a massa desce

def luz(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]

def media(im):
    ps = [p for p in im.getdata() if p[3] > 60]
    return sum(luz(p[:3]) for p in ps) / len(ps)

def escurece(caminho):
    im = Image.open(caminho).convert('RGBA')
    px = im.load()
    W, H = im.size
    antes = media(im)

    gosma = [(x, y) for y in range(H) for x in range(W)
             if px[x, y][3] > 60 and px[x, y][:3] in VERDE]

    # borda de cima de cada fio: o pixel de gosma que nao tem gosma em cima.
    # so ela fica com o tom mais claro; o resto desce.
    topo = {(x, y) for x, y in gosma
            if y == 0 or px[x, y - 1][3] <= 60 or px[x, y - 1][:3] not in VERDE}

    for x, y in gosma:
        i = VERDE[px[x, y][:3]]
        if (x, y) in topo:
            i = min(i, BRILHO + 1)          # fio de luz, mas nunca o mais claro puro
        else:
            i = min(len(RAMPA) - 1, i + DEGRAUS)
        px[x, y] = RAMPA[i] + (px[x, y][3],)

    im.save(caminho)
    print(f'{caminho.split("/")[-1]}: luz media {antes:.1f} -> {media(im):.1f} '
          f'({len(gosma)}px de gosma, {len(topo)} no fio de luz)')

for p in sys.argv[1:]:
    escurece(p)
