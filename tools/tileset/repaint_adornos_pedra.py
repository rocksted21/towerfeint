#!/usr/bin/env python3
"""Troca os adornos de uma cena de terreno pela folha de PEDRA sem sombra.

    python3 tools/tileset/repaint_adornos_pedra.py scenes/terrenos/chao_orc_e_slime.tscn

Pra que serve. As camadas `Adornos_fixos`/`Adornos_sair` viajam com o HEROI e
caem no bioma do adversario (ver terrain_arena.gd). Mato e sombra assada
denunciam de onde o adorno veio; pedra nua nao denuncia. Este script mantem
CADA CELULA no lugar onde o usuario pintou e so troca QUAL peca esta ali.

O tamanho manda na escolha: um tile 3x3 vira uma pedra 3x3, um cascalho 1x1
vira outro cascalho 1x1. Assim o desenho da area nao muda — muda o material.

Qual pedra de cada tamanho e sorteada pela POSICAO da celula, com hash proprio
(nunca `hash()` do Python: ele muda de valor a cada processo e o sorteio sairia
diferente toda execucao — ja custou uma rodada, ver HANDOFF_2026-09-08). Mesma
cena, mesmo resultado, sempre.

A folha nasce em build_rocks_sheet.py; rode aquele antes deste.
"""
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rocks_sheet as S                                         # noqa: E402
import tilemap_data                                             # noqa: E402

PROJ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CAMADAS = ("Adornos_fixos", "Adornos_sair")
ID_SUB = "TileSetAtlasSource_pedras"


def _fonte_e_pecas():
    """(source_id da folha de pedra, {(w, h): [coords]}) lidos do .tres."""
    txt = open(os.path.join(PROJ, S.TILESET)).read()
    slot = int(re.search(r'^sources/(\d+) = SubResource\("%s"\)' % ID_SUB, txt, re.M).group(1))
    bloco = re.search(r'\[sub_resource type="TileSetAtlasSource" id="%s"\](.*?)(?=\n\[)' % ID_SUB, txt, re.S).group(1)
    tam = {}
    for m in re.finditer(r'^(\d+):(\d+)/size_in_atlas = Vector2i\((\d+), (\d+)\)', bloco, re.M):
        tam[(int(m.group(1)), int(m.group(2)))] = (int(m.group(3)), int(m.group(4)))
    for m in re.finditer(r'^(\d+):(\d+)/0 = 0', bloco, re.M):
        tam.setdefault((int(m.group(1)), int(m.group(2))), (1, 1))
    por_tamanho = {}
    for coord, wh in sorted(tam.items()):
        por_tamanho.setdefault(wh, []).append(coord)
    return slot, por_tamanho


def _tamanhos_de_origem():
    """{(source_id, ax, ay): (w, h)} — todas as fontes do forest.tres."""
    txt = open(os.path.join(PROJ, S.TILESET)).read()
    ids = {m.group(2): int(m.group(1))
           for m in re.finditer(r'^sources/(\d+) = SubResource\("([^"]+)"\)', txt, re.M)}
    out = {}
    for sub_id, slot in ids.items():
        m = re.search(r'\[sub_resource type="TileSetAtlasSource" id="%s"\](.*?)(?=\n\[)' % sub_id, txt, re.S)
        if not m:
            continue
        bloco = m.group(1)
        for mm in re.finditer(r'^(\d+):(\d+)/size_in_atlas = Vector2i\((\d+), (\d+)\)', bloco, re.M):
            out[(slot, int(mm.group(1)), int(mm.group(2)))] = (int(mm.group(3)), int(mm.group(4)))
        for mm in re.finditer(r'^(\d+):(\d+)/0 = 0', bloco, re.M):
            out.setdefault((slot, int(mm.group(1)), int(mm.group(2))), (1, 1))
    return out


def _sorteio(x, y):
    """Hash proprio, estavel entre processos. Ver o cabecalho."""
    h = (x * 73856093) ^ (y * 19349663)
    return (h ^ (h >> 13)) & 0x7FFFFFFF


def _mais_proximo(wh, por_tamanho):
    """A lista de pedras do tamanho pedido, ou do tamanho mais parecido.

    Nem todo tamanho do Forest existe na pedra (o tronco caido e 5x3 e a maior
    pedra e 4x4). Cair no vizinho e melhor que deixar buraco: a pedra fica um
    pouco menor que o objeto que saiu, nunca maior — objeto maior invadiria a
    celula do vizinho.
    """
    if wh in por_tamanho:
        return por_tamanho[wh]
    w, h = wh
    cabe = [k for k in por_tamanho if k[0] <= w and k[1] <= h]
    escolha = max(cabe or list(por_tamanho), key=lambda k: (k[0] * k[1], k))
    return por_tamanho[escolha]


def repinta(caminho_cena):
    slot, por_tamanho = _fonte_e_pecas()
    tamanhos = _tamanhos_de_origem()
    caminho = os.path.join(PROJ, caminho_cena)
    txt = open(caminho).read()
    total = 0
    for camada in CAMADAS:
        m = re.search(r'(\[node name="%s".*?tile_map_data = PackedByteArray\(")([^"]*)("\))' % camada, txt, re.S)
        if not m:
            print("  %s: nao existe nesta cena" % camada)
            continue
        celulas = tilemap_data.decode('[node name="x" type="TileMapLayer"]\ntile_map_data = PackedByteArray("%s")' % m.group(2))["x"]
        novas = {}
        for (x, y), (src, ax, ay, alt) in celulas.items():
            if src == slot:                       # ja e pedra, nao mexe
                novas[(x, y)] = (src, ax, ay, alt)
                continue
            wh = tamanhos.get((src, ax, ay), (1, 1))
            opcoes = _mais_proximo(wh, por_tamanho)
            cx, cy = opcoes[_sorteio(x, y) % len(opcoes)]
            novas[(x, y)] = (slot, cx, cy, 0)
            total += 1
        txt = txt[:m.start(2)] + tilemap_data.encode(novas) + txt[m.end(2):]
        print("  %s: %d celulas" % (camada, len(celulas)))
    open(caminho, "w").write(txt)
    print("%s: %d celulas viraram pedra (source %d)" % (caminho_cena, total, slot))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    for cena in sys.argv[1:]:
        repinta(cena)
