#!/usr/bin/env python3
"""Remonta a folha de pedra sem sombra e a pendura no forest.tres.

    python3 tools/tileset/build_rocks_sheet.py

Faz duas coisas, as duas idempotentes (pode rodar de novo a vontade):

  1. escreve `tilesets/pedras_sem_sombra.png` — os arquivos soltos do pack
     assentados numa grade de 16px, cada peca centralizada na propria caixa;
  2. injeta/atualiza no `tilesets/forest.tres` uma TileSetAtlasSource apontando
     pra essa folha, com TODOS os tiles declarados. O Godot so desenha tile
     declarado — metade do infernal saiu com buraco azul por causa disso (ver
     HANDOFF_2026-09-08).

Por que dentro do forest.tres e nao num .tres proprio: um TileMapLayer tem UM
tileset so, e as camadas `Adornos_*` das cenas de terreno ja usam o forest.
Fonte nova no mesmo tileset deixa a mesma camada misturar pedra e mato sem
mexer na arvore da cena.

O porque de tudo isso mora em rocks_sheet.py.
"""
import os
import re
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rocks_sheet as S                                         # noqa: E402

PROJ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ID_SUB = "TileSetAtlasSource_pedras"
ID_EXT = "pedras_sem_sombra"


def _caixas():
    """[(nome, imagem recortada no conteudo, largura, altura em celulas)]"""
    out = []
    for nome in S.pecas():
        caminho = os.path.join(PROJ, S.PACK, nome + ".png")
        im = Image.open(caminho).convert("RGBA")
        bb = im.getbbox()
        if bb is None:
            continue
        recorte = im.crop(bb)
        w = -(-recorte.width // S.CELL)
        h = -(-recorte.height // S.CELL)
        out.append((nome, recorte, w, h))
    # do mais alto pro mais baixo: linha fica compacta sem algoritmo de packing
    out.sort(key=lambda p: (-p[3], -p[2], p[0]))
    return out


def monta_folha():
    """Escreve o PNG e devolve {nome: (cx, cy, w, h)} em celulas."""
    caixas = _caixas()
    mapa, cx, cy, altura_linha = {}, 0, 0, 0
    for nome, _, w, h in caixas:
        if cx + w > S.LARGURA_EM_CELULAS:
            cx, cy, altura_linha = 0, cy + altura_linha + S.FOLGA, 0
        mapa[nome] = (cx, cy, w, h)
        cx += w + S.FOLGA
        altura_linha = max(altura_linha, h)
    total_h = cy + altura_linha
    folha = Image.new("RGBA", (S.LARGURA_EM_CELULAS * S.CELL, total_h * S.CELL), (0, 0, 0, 0))
    for nome, recorte, w, h in caixas:
        gx, gy, _, _ = mapa[nome]
        # centralizado na caixa, mas encostado embaixo: a base da pedra e o que
        # deve bater com a celula, senao a pedra fica flutuando sobre o chao.
        px = gx * S.CELL + (w * S.CELL - recorte.width) // 2
        py = gy * S.CELL + (h * S.CELL - recorte.height)
        folha.alpha_composite(recorte, (px, py))
    destino = os.path.join(PROJ, S.SAIDA_PNG)
    folha.save(destino)
    print("folha: %s  (%dx%d px, %d pecas)" % (S.SAIDA_PNG, folha.width, folha.height, len(mapa)))
    return mapa


def liga_no_tileset(mapa):
    caminho = os.path.join(PROJ, S.TILESET)
    txt = open(caminho).read()

    # 1. ext_resource da textura
    if 'id="%s"' % ID_EXT not in txt:
        linha = '[ext_resource type="Texture2D" path="res://%s" id="%s"]\n' % (S.SAIDA_PNG, ID_EXT)
        ultimo = list(re.finditer(r'^\[ext_resource .*\]\n', txt, re.M))[-1]
        txt = txt[:ultimo.end()] + linha + txt[ultimo.end():]

    # 2. o bloco da fonte, sempre reescrito por inteiro
    corpo = '[sub_resource type="TileSetAtlasSource" id="%s"]\ntexture = ExtResource("%s")\n' % (ID_SUB, ID_EXT)
    for nome in sorted(mapa, key=lambda n: mapa[n]):
        cx, cy, w, h = mapa[nome]
        if (w, h) != (1, 1):
            corpo += "%d:%d/size_in_atlas = Vector2i(%d, %d)\n" % (cx, cy, w, h)
        corpo += "%d:%d/0 = 0\n" % (cx, cy)

    antigo = re.search(r'\[sub_resource type="TileSetAtlasSource" id="%s"\].*?(?=\n\[)' % ID_SUB, txt, re.S)
    if antigo:
        txt = txt[:antigo.start()] + corpo.rstrip("\n") + txt[antigo.end():]
    else:
        marca = txt.index("\n[resource]")
        txt = txt[:marca] + "\n" + corpo + txt[marca:]

    # 3. entrada em sources/N
    if 'sources/%d' % _slot(txt) not in txt or ID_SUB not in txt.split("[resource]")[1]:
        n = _slot(txt)
        alvo = re.search(r'^sources/\d+ = SubResource\("[^"]+"\)\n(?!sources/)', txt[txt.index("[resource]"):], re.M)
        base = txt.index("[resource]")
        fim = base + list(re.finditer(r'^sources/\d+ = SubResource\("[^"]+"\)\n', txt[base:], re.M))[-1].end()
        txt = txt[:fim] + 'sources/%d = SubResource("%s")\n' % (n, ID_SUB) + txt[fim:]
        print("fonte nova: sources/%d" % n)
    open(caminho, "w").write(txt)
    return _slot_de(open(caminho).read())


def _slot(txt):
    usados = [int(m.group(1)) for m in re.finditer(r'^sources/(\d+) = ', txt, re.M)]
    return max(usados) + 1 if usados else 0


def _slot_de(txt):
    m = re.search(r'^sources/(\d+) = SubResource\("%s"\)' % ID_SUB, txt, re.M)
    return int(m.group(1))


if __name__ == "__main__":
    mapa = monta_folha()
    slot = liga_no_tileset(mapa)
    print("source_id = %d" % slot)
    for nome in sorted(mapa, key=lambda n: mapa[n]):
        cx, cy, w, h = mapa[nome]
        print("  %-22s atlas=(%2d,%2d) %dx%d" % (nome, cx, cy, w, h))
