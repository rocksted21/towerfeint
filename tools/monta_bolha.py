"""Folha SO DA BOLHA — 8 quadros de 32x64, sem o tonel.

Ela vira Sprite2D (hframes=8) justamente pra NAO receber o contorno de time:
TowerOutline so aplica o shader em TileMapLayer e AnimatedSprite2D.
Cada quadro e reancorado pelo pe na boca do tonel; o PixelLab deixa a bolha
afundar sozinha e sem isso metade dos quadros some atras da madeira.
"""
from PIL import Image

N, W, H = 8, 32, 64
BOCA_Y = 30

folha = Image.new('RGBA', (W * N, H), (0, 0, 0, 0))
for i in range(N):
    b = Image.open(f'b{i}.png').convert('RGBA')
    if b.size != (W, H):
        b = b.resize((W, H), Image.NEAREST)
    bb = b.getbbox()
    corte = b.crop(bb)
    x = (W - corte.width) // 2
    y = BOCA_Y - corte.height
    folha.alpha_composite(corte, (i * W + x, y))
    print(f'quadro {i}: bolha {corte.width}x{corte.height} em x={x} y={y}')

folha.save('bolha_n1.png')
print('folha da bolha', folha.size)
