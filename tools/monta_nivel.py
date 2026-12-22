#!/usr/bin/env python3
"""Monta a folha de animacao de um nivel do tonel do Slime.

Mesmo pipeline do n1 (ver docs/notas/torres__slime_base_n1.md):
  1. o PixelLab anima o sprite INTEIRO — ele desenha a gosma no contexto certo
  2. a gente RECOLA o corpo original por cima de cada quadro
  3. aproveita so os pixels da rampa de verde que ele desenhou
  4. corta tudo acima da borda (ele entende "escorrer" como jato)
  5. vai-e-volta, pra a emenda do loop ser a menor possivel

Uso: python3 monta_nivel.py <prefixo_dos_quadros> <corpo.png> <saida.png>
"""
import sys
from PIL import Image

W, H, N = 32, 64, 8
RAMPA = [(184,203,147),(140,192,82),(107,161,70),(83,138,60),(55,93,75),(41,77,42)]
VERDE = set(RAMPA)

prefixo, caminho_corpo, saida = sys.argv[1], sys.argv[2], sys.argv[3]
corpo = Image.open(caminho_corpo).convert('RGBA')
cpx = corpo.load()
opaco = [[cpx[x, y][3] == 255 for x in range(W)] for y in range(H)]
TETO = min(y for y in range(H) if any(opaco[y]))

quadros = []
for i in range(N):
    g = Image.open(f'{prefixo}{i}.png').convert('RGBA')
    if g.size != (W, H):
        g = g.resize((W, H), Image.NEAREST)
    gpx = g.load()
    q = Image.new('RGBA', (W, H), (0, 0, 0, 0)); qpx = q.load()
    for y in range(H):
        for x in range(W):
            p = gpx[x, y]
            if p[3] > 60 and p[:3] in VERDE and not opaco[y][x] and y >= TETO:
                qpx[x, y] = p
    q.alpha_composite(corpo)
    for y in range(H):
        for x in range(W):
            p = gpx[x, y]
            if p[3] > 60 and p[:3] in VERDE and opaco[y][x]:
                qpx[x, y] = p
    quadros.append(q)

# silhueta parada (contorno de time nao treme) e madeira so vira gosma
for i, q in enumerate(quadros):
    for y in range(H):
        for x in range(W):
            if opaco[y][x]:
                assert q.getpixel((x, y))[3] == 255, f'quadro {i} furou o corpo'
                if cpx[x, y][:3] not in VERDE:
                    cor = q.getpixel((x, y))[:3]
                    assert cor == cpx[x, y][:3] or cor in VERDE, \
                        f'quadro {i}: madeira em {x},{y} virou {cor}'

ordem = list(range(N)) + list(range(N - 2, 0, -1))   # vai-e-volta
seq = [quadros[i] for i in ordem]
folha = Image.new('RGBA', (W * len(seq), H), (0, 0, 0, 0))
for i, q in enumerate(seq):
    folha.alpha_composite(q, (i * W, 0))
folha.save(saida)

def dif(a, b): return sum(1 for x, y in zip(a.getdata(), b.getdata()) if x != y)
print(f'{saida}: {len(seq)} quadros, emenda {dif(seq[-1], seq[0])}px, asserts OK')
