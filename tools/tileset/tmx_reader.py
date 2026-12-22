"""Le um mapa do Tiled (.tmx) e os tilesets (.tsx) que ele aponta.

O pack Forest guarda no proprio .tmx a verdade que a arte sozinha nao conta:

  * QUAIS tiles animam, com quantos quadros e em que passo de linhas
  * QUANTO dura cada quadro em ms — no Cursed isso foi chutado, aqui vem lido
  * COMO o artista usou cada folha, que e o que separa chao de penhasco

Ler daqui e melhor que deduzir da imagem: no Water_coasts as linhas 9..48 sao
copia dos quadros das linhas 1..8, e so o .tmx diz isso sem ambiguidade.

Aceita as duas codificacoes que o Tiled escreve (csv e base64, com zlib/gzip ou
cru) e mapas infinitos, que vem partidos em chunks.
"""
import base64
import gzip
import os
import struct
import xml.etree.ElementTree as ET
import zlib

# Os 3 bits do topo do gid sao os flags de espelhamento, nao fazem parte do id.
GID_MASK = 0x1FFFFFFF


class Tileset:
    """Uma folha do pack, do jeito que o Tiled a descreve."""

    def __init__(self, firstgid, node, directory):
        self.firstgid = firstgid
        self.name = node.get("name")
        self.columns = int(node.get("columns"))
        self.tilecount = int(node.get("tilecount"))
        image = node.find("image")
        self.image = os.path.basename(image.get("source")) if image is not None else None
        self.animations = {}
        for tile in node.findall("tile"):
            anim = tile.find("animation")
            if anim is None:
                continue
            self.animations[int(tile.get("id"))] = [
                (int(f.get("tileid")), int(f.get("duration")))
                for f in anim.findall("frame")]

    def coords(self, local_id):
        return local_id % self.columns, local_id // self.columns

    def __repr__(self):
        return f"<Tileset {self.name} +{self.firstgid} {self.columns}col>"


class TiledMap:
    def __init__(self, tilesets, layers):
        self.tilesets = tilesets            # ordenados por firstgid
        self.layers = layers                # {nome: {(x, y): gid}}

    def owner(self, gid):
        """(tileset, id_local) do gid, ou (None, 0) se cair fora de tudo.

        O `local` tem que caber no tilecount: no Forest a camada elevated_space
        mistura Ground_grass com spots_rock, e sem esse limite o tile do rock
        vira uma coordenada inventada dentro do grass.
        """
        for tileset in reversed(self.tilesets):
            if gid >= tileset.firstgid:
                local = gid - tileset.firstgid
                return (tileset, local) if local < tileset.tilecount else (None, 0)
        return None, 0


def _decode_data(node, layer_width=0):
    """{(x, y): gid} de um <data>, em qualquer codificacao do Tiled."""
    encoding = node.get("encoding")
    compression = node.get("compression")
    cells = {}
    chunks = node.findall("chunk") or [node]
    for chunk in chunks:
        # mapa finito: o proprio <data> nao tem x/y/width
        x0 = int(chunk.get("x", 0))
        y0 = int(chunk.get("y", 0))
        # mapa infinito: a largura vem do chunk. Finito (Glowing Cave): do
        # <layer>, porque o <data> nao carrega width nenhum.
        width = int(chunk.get("width", 0)) or int(node.get("width", 0)) or layer_width
        text = (chunk.text or "").strip()
        if encoding == "csv":
            gids = [int(v) for v in text.replace("\n", "").split(",") if v.strip()]
        elif encoding == "base64":
            raw = base64.b64decode(text)
            if compression == "zlib":
                raw = zlib.decompress(raw)
            elif compression == "gzip":
                raw = gzip.decompress(raw)
            gids = struct.unpack("<%dI" % (len(raw) // 4), raw)
        else:
            raise ValueError(f"codificacao {encoding!r} nao suportada")
        for i, gid in enumerate(gids):
            gid &= GID_MASK
            if gid:
                cells[(x0 + i % width, y0 + i // width)] = gid
    return cells


def _resolve(directory, source):
    """Caminho do .tsx externo, com queda pro arquivo de mesmo nome ao lado.

    O Glowing Cave aponta pra ../../Flying_islands/Tiled_files/, que e outro
    pack da CraftPix que nao veio junto — o artista exportou o .tmx sem soltar
    a referencia. O mesmo arquivo esta na propria pasta, entao vale usar.
    """
    direct = os.path.join(directory, source)
    if os.path.exists(direct):
        return direct
    beside = os.path.join(directory, os.path.basename(source))
    if os.path.exists(beside):
        return beside
    raise FileNotFoundError(f"{source} nao existe nem em {directory}")


def load(tmx_path):
    directory = os.path.dirname(os.path.abspath(tmx_path))
    root = ET.parse(tmx_path).getroot()

    tilesets = []
    for node in root.findall("tileset"):
        source = node.get("source")
        if source:
            external = ET.parse(_resolve(directory, source)).getroot()
            tilesets.append(Tileset(int(node.get("firstgid")), external, directory))
        else:
            tilesets.append(Tileset(int(node.get("firstgid")), node, directory))
    tilesets.sort(key=lambda t: t.firstgid)

    layers = {}
    for layer in root.findall("layer"):
        data = layer.find("data")
        if data is not None:
            layers[layer.get("name")] = _decode_data(
                data, int(layer.get("width", 0) or root.get("width", 0)))
    return TiledMap(tilesets, layers)


def animation_plan(tileset, image_rows):
    """O que da pra levar pro Godot da animacao dessa folha.

    Devolve (planos, linhas_de_quadro):
      planos          {(col, row): (n_quadros, passo_em_linhas, [duracoes_ms])}
      linhas_de_quadro  linhas que so existem como quadro de outro tile

    O Godot so sabe animar em coluna reta com passo fixo (animation_columns=1
    + animation_separation). Animacao torta — e o pack tem umas 4 — fica de
    fora: vira tile parado, que e melhor que quadro trocado.
    """
    plans, frame_rows = {}, set()
    for base_id, frames in tileset.animations.items():
        ids = [tid for tid, _ in frames]
        if ids[0] != base_id or len(ids) < 2:
            continue
        steps = {ids[i + 1] - ids[i] for i in range(len(ids) - 1)}
        if len(steps) != 1:
            continue
        step = steps.pop()
        if step <= 0 or step % tileset.columns:
            continue                      # muda de coluna: o Godot nao expressa
        stride = step // tileset.columns
        col, row = tileset.coords(base_id)
        last_row = row + (len(ids) - 1) * stride
        if last_row >= image_rows:
            continue                      # quadro cairia fora da textura
        plans[(col, row)] = (len(ids), stride, [d for _, d in frames])
        for tid in ids[1:]:
            frame_rows.add(tileset.coords(tid)[1])
    return plans, frame_rows
